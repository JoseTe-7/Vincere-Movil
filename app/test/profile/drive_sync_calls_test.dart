import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vincere_handball/features/profile/cloud_auth.dart';
import 'package:vincere_handball/features/profile/google_drive_service.dart';

/// A [CloudAuth] that records which level each call asked for.
class _RecordingAuth extends DisabledCloudAuth {
  _RecordingAuth();

  final asked = <(DriveAccess, bool)>[];
  final authorized = <DriveAccess>[];
  var fullGranted = true;

  @override
  Future<String> accessToken(DriveAccess access, {bool forceRefresh = false}) async {
    asked.add((access, forceRefresh));
    if (access == DriveAccess.fullDrive && !fullGranted) {
      throw const CloudAuthException(CloudAuthError.needsAuthorization, 'nope');
    }
    return 'tok${asked.length}';
  }

  @override
  Future<void> authorize(DriveAccess access) async {
    authorized.add(access);
    fullGranted = true;
  }
}

void main() {
  final refreshes = <bool>[];
  GoogleDriveService service(MockClientStreamingHandlerAdapter handler, {int chunk = 4}) => GoogleDriveService(
    tokenProvider: ({bool forceRefresh = false}) async {
      refreshes.add(forceRefresh);
      return 'tok${refreshes.length}';
    },
    clientFactory: () => MockClient(handler),
    uploadChunkBytes: chunk,
    delay: (_) async {},
  );
  setUp(refreshes.clear);

  Stream<List<int>> bytes(int length) => Stream.fromIterable([
    for (var i = 0; i < length; i += 3) [for (var j = i; j < i + 3 && j < length; j++) j],
  ]);

  test('fileMeta reads the revision and dates', () async {
    final meta = await service((_) async => http.Response(
      jsonEncode({'id': 'f', 'headRevisionId': 'r1', 'createdTime': '2026-01-02T03:04:05Z'}),
      200,
    )).fileMeta('f');
    expect(meta.headRevisionId, 'r1');
    expect(meta.createdTime, DateTime.utc(2026, 1, 2, 3, 4, 5));
    expect(meta.modifiedTime, isNull);
  });

  test("the server's Date header gives the device's clock offset", () async {
    final drive = service((_) async => http.Response(
      jsonEncode({'id': 'f'}),
      200,
      headers: {'date': 'Thu, 01 Jan 2099 00:00:00 GMT'},
    ));
    expect(drive.clockOffsetMs, isNull);
    await drive.fileMeta('f');
    final server = DateTime.now().millisecondsSinceEpoch + drive.clockOffsetMs!;
    expect(server, closeTo(DateTime.utc(2099).millisecondsSinceEpoch, 5000));
  });

  test('writeText creates with multipart and overwrites with a media PATCH, in UTF-8', () async {
    final seen = <http.Request>[];
    final drive = service((request) async {
      seen.add(request);
      return http.Response(jsonEncode({'id': 'new'}), 200);
    });
    expect(await drive.writeText(name: 'a.json', parentId: 'p', content: '{"n":"Iñaki"}'), 'new');
    await drive.writeText(fileId: 'new', name: 'a.json', parentId: 'p', content: 'ñ');

    expect(seen[0].method, 'POST');
    expect(seen[0].url.queryParameters['uploadType'], 'multipart');
    expect(utf8.decode(seen[0].bodyBytes), allOf(contains('"parents":["p"]'), contains('"Iñaki"')));
    expect(seen[1].method, 'PATCH');
    expect(seen[1].url.path, '/upload/drive/v3/files/new');
    expect(utf8.decode(seen[1].bodyBytes), 'ñ');
  });

  test('a 401 is retried once with a refreshed token', () async {
    var calls = 0;
    await service((_) async => ++calls == 1 ? http.Response('', 401) : http.Response(jsonEncode({'id': 'f'}), 200))
        .fileMeta('f');
    expect(refreshes, [false, true]);
  });

  test('HTTP failures are typed', () async {
    Future<DriveErrorKind> kind(int status, [String reason = '']) async {
      final body = jsonEncode({'error': {'errors': [{'reason': reason}]}});
      try {
        await service((_) async => http.Response(body, status)).fileMeta('f');
      } on GoogleDriveException catch (error) {
        expect(error.statusCode, status);
        return error.kind;
      }
      fail('no error');
    }

    expect(await kind(401), DriveErrorKind.unauthorized);
    expect(await kind(403, 'insufficientPermissions'), DriveErrorKind.forbidden);
    expect(await kind(403, 'userRateLimitExceeded'), DriveErrorKind.rateLimited);
    expect(await kind(403, 'storageQuotaExceeded'), DriveErrorKind.storageFull);
    expect(await kind(429), DriveErrorKind.rateLimited);
    expect(await kind(503), DriveErrorKind.server);
  });

  test('uploadStream sends resumable chunks and reports progress', () async {
    final ranges = <String>[];
    final received = <int>[];
    final sent = <int>[];
    final drive = service((request) async {
      if (request.method == 'POST') return http.Response('', 200, headers: {'location': 'https://up.test/s'});
      ranges.add(request.headers['Content-Range']!);
      received.addAll(request.bodyBytes);
      return received.length < 10
          ? http.Response('', 308, headers: {'range': 'bytes=0-${received.length - 1}'})
          : http.Response(jsonEncode({'id': 'v'}), 200);
    });
    final id = await drive.uploadStream(
      bytes: bytes(10), length: 10, name: 'v.mp4', mimeType: 'video/mp4', parentId: 'p', onProgress: sent.add,
    );
    expect(id, 'v');
    expect(ranges, ['bytes 0-3/10', 'bytes 4-7/10', 'bytes 8-9/10']);
    expect(received, List.generate(10, (i) => i));
    expect(sent, [4, 8, 10]);
  });

  test('uploadStream resumes where Drive says after a 5xx', () async {
    final ranges = <String>[];
    var puts = 0;
    final drive = service(chunk: 8, (request) async {
      if (request.method == 'POST') return http.Response('', 200, headers: {'location': 'https://up.test/s'});
      ranges.add(request.headers['Content-Range']!);
      return switch (++puts) {
        1 => http.Response('', 503),
        2 => http.Response('', 308, headers: {'range': 'bytes=0-1'}),
        _ => http.Response(jsonEncode({'id': 'v'}), 201),
      };
    });
    expect(await drive.uploadStream(bytes: bytes(6), length: 6, name: 'v', mimeType: 'video/mp4', parentId: 'p'), 'v');
    expect(ranges, ['bytes 0-5/6', 'bytes */6', 'bytes 2-5/6']);
  });

  test('uploadStream gives up with a typed error', () async {
    final drive = service((request) async => request.method == 'POST'
        ? http.Response('', 200, headers: {'location': 'https://up.test/s'})
        : http.Response('', 500));
    await expectLater(
      drive.uploadStream(bytes: bytes(2), length: 2, name: 'v', mimeType: 'video/mp4', parentId: 'p'),
      throwsA(isA<GoogleDriveException>().having((e) => e.kind, 'kind', DriveErrorKind.server)),
    );
  });

  test('sync calls use what is granted; browsing asks for full Drive', () async {
    final auth = _RecordingAuth()..fullGranted = false;
    final drive = GoogleDriveService(
      auth: auth,
      clientFactory: () => MockClient((_) async => http.Response(jsonEncode({'id': 'f', 'files': <Object>[]}), 200)),
    );
    await drive.fileMeta('f');
    expect(auth.asked, [(DriveAccess.appFiles, false)]);
    expect(auth.authorized, isEmpty);

    await http.runWithClient(
      () => drive.listFolders(null),
      () => MockClient((_) async => http.Response(jsonEncode({'files': <Object>[]}), 200)),
    );
    expect(auth.authorized, [DriveAccess.fullDrive]);
  });
}

typedef MockClientStreamingHandlerAdapter = Future<http.Response> Function(http.Request request);
