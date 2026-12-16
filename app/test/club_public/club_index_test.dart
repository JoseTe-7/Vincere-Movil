import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/profile/google_drive_service.dart';

import 'fake_public_storage.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late FakePublicStorage storage;
  late LibraryDatabase db;

  DriveClubPublishRepository repo({int maxDepth = 6, int maxCalls = 200}) => DriveClubPublishRepository(
        db: db,
        storage: storage,
        clubId: 'club-1',
        rootFolderId: storage.rootId,
        retries: 0,
        retryDelay: Duration.zero,
        maxDepth: maxDepth,
        maxCalls: maxCalls,
        now: () => DateTime.utc(2026, 11, 3, 10),
      );

  setUp(() {
    storage = FakePublicStorage();
    db = LibraryDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  test('loose video in the root becomes a synthetic row without downloading it', () async {
    final id = storage.addFile(storage.rootId, 'Partido final.mp4', mime: 'video/mp4', modified: DateTime.utc(2026, 5, 1));
    storage.addFile(storage.rootId, 'notas.txt', mime: 'text/plain');
    final result = await repo().refresh();
    expect((result.count, result.indexed, result.truncated), (1, 1, false));
    final clips = await repo().list();
    expect(clips.single.id, 'drive:$id');
    expect(clips.single.title, 'Partido final');
    expect(clips.single.authorName, isNull);
    expect(clips.single.publishedAt.toUtc(), DateTime.utc(2026, 5, 1));
    expect(storage.downloadCalls, 0);
    expect(storage.readBytesCalls, 0);
  });

  test('videos in subfolders take the folder name as collection; no published/ keeps the cache', () async {
    final sub = storage.addFolder(storage.rootId, 'Jornada 3');
    final deep = storage.addFolder(sub, 'Ataque');
    storage.addFile(sub, 'a.mp4', mime: 'video/mp4');
    storage.addFile(deep, 'b.mov', mime: 'video/quicktime');
    final result = await repo().refresh();
    expect(result.indexed, 2);
    expect(result.folders, 3);
    final byTitle = {for (final c in await repo().list()) c.title: c};
    expect(byTitle['a']!.collectionName, 'Jornada 3');
    expect(byTitle['b']!.collectionName, 'Ataque');
    expect(byTitle['a']!.collectionKind, 'session');
  });

  test('video with a paired .meta.json uses the meta', () async {
    final sub = storage.addFolder(storage.rootId, 'Sesion');
    storage.addFile(sub, 'clip.mp4', mime: 'video/mp4');
    storage.addFile(
      sub,
      'clip.meta.json',
      mime: 'application/json',
      bytes: utf8.encode(jsonEncode({
        'format': 'vincerehandball.published-clip',
        'schema': 1,
        'clipId': 'c1',
        'title': 'Gol de Ana',
        'publishedAt': '2026-10-01T10:00:00.000Z',
        'author': {'name': 'Ana Ruiz', 'role': 'headCoach'},
      })),
    );
    final result = await repo().refresh();
    expect(result.indexed, 1);
    final clip = (await repo().list()).single;
    expect(clip.title, 'Gol de Ana');
    expect(clip.authorName, 'Ana Ruiz');
  });

  test('a shortcut back to an ancestor does not loop', () async {
    final sub = storage.addFolder(storage.rootId, 'A');
    storage.addFolderShortcut(sub, 'atajo', storage.rootId);
    storage.addFile(sub, 'v.mp4', mime: 'video/mp4');
    final result = await repo().refresh();
    expect(result.indexed, 1);
    expect(result.folders, 2);
    expect(result.truncated, isFalse);
    expect(storage.childrenCalls, 2);
  });

  test('exceeding the depth stops cleanly and flags truncated', () async {
    var parent = storage.rootId;
    for (var i = 0; i < 5; i++) {
      parent = storage.addFolder(parent, 'n$i');
      storage.addFile(parent, 'v$i.mp4', mime: 'video/mp4');
    }
    final result = await repo(maxDepth: 2).refresh();
    expect(result.truncated, isTrue);
    expect(result.indexed, 2);
  });

  test('maxCalls cuts the walk, flags truncated and keeps cached rows', () async {
    final first = storage.addFile(storage.rootId, 'old.mp4', mime: 'video/mp4');
    await repo().refresh();
    for (var i = 0; i < 5; i++) {
      storage.addFolder(storage.rootId, 'f$i');
    }
    final result = await repo(maxCalls: 2).refresh();
    expect(result.truncated, isTrue);
    expect(storage.childrenCalls, lessThanOrEqualTo(1 + 2));
    expect((await repo().list()).map((c) => c.id), contains('drive:$first'));
  });

  test('listChildren follows nextPageToken across two pages', () async {
    final calls = <Uri>[];
    final client = _FakeClient((req) {
      calls.add(req.url);
      final second = req.url.queryParameters['pageToken'] == 'p2';
      final body = second
          ? {
              'files': [
                {'id': 'c', 'name': 'c.mp4', 'mimeType': 'video/mp4', 'size': '10'},
              ],
            }
          : {
              'files': [
                {'id': 'a', 'name': 'a.mp4', 'mimeType': 'video/mp4'},
                {'id': 'b', 'name': 'b', 'mimeType': 'application/vnd.google-apps.folder'},
              ],
              'nextPageToken': 'p2',
            };
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
    });
    final service = GoogleDriveService(tokenProvider: ({bool forceRefresh = false}) async => 'tok');
    final res = await http.runWithClient(() => service.listChildren('root1'), () => client);
    expect(res.files.map((f) => f.id), ['a', 'b', 'c']);
    expect(res.truncated, isFalse);
    expect(calls, hasLength(2));
    expect(calls.first.queryParameters['fields'], contains('mimeType'));
    expect(calls.first.queryParameters['fields'], contains('thumbnailLink'));
  });

  test('listChildren stops at the page cap and reports truncation', () async {
    final client = _FakeClient((req) => http.Response(
          jsonEncode({'files': <Object>[], 'nextPageToken': 'more'}),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final service = GoogleDriveService(tokenProvider: ({bool forceRefresh = false}) async => 'tok');
    final res = await http.runWithClient(() => service.listChildren('r', maxPages: 3), () => client);
    expect(client.calls, 3);
    expect(res.truncated, isTrue);
  });
}

class _FakeClient extends http.BaseClient {
  _FakeClient(this.respond);
  final http.Response Function(http.BaseRequest) respond;
  int calls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls++;
    final r = respond(request);
    return http.StreamedResponse(Stream.value(r.bodyBytes), r.statusCode, headers: r.headers, request: request);
  }
}
