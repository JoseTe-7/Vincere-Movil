import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:vincere_handball/features/profile/google_drive_service.dart';

class _StreamClient extends http.BaseClient {
  _StreamClient(this.respond);

  final http.StreamedResponse Function(http.BaseRequest request, int call) respond;
  var calls = 0;
  var closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async => respond(request, ++calls);

  @override
  void close() => closed = true;
}

void main() {
  GoogleDriveService service(_StreamClient client, List<bool> refreshes) => GoogleDriveService(
        tokenProvider: ({bool forceRefresh = false}) async {
          refreshes.add(forceRefresh);
          return 'tok${refreshes.length}';
        },
        clientFactory: () => client,
      );

  http.StreamedResponse ok(Stream<List<int>> body, {int? length, int status = 200}) =>
      http.StreamedResponse(body, status, contentLength: length);

  test('reads a small body in chunks', () async {
    final client = _StreamClient((_, _) => ok(Stream.fromIterable([[1, 2], [3]]), length: 3));
    final bytes = await service(client, []).downloadBytes('f1', maxBytes: 10);
    expect(bytes, [1, 2, 3]);
    expect(client.closed, isTrue);
  });

  test('refuses on the declared Content-Length without reading the body', () async {
    var pulled = false;
    final client = _StreamClient((_, _) => ok(() async* {
          pulled = true;
          yield [1];
        }(), length: 5000));
    await expectLater(service(client, []).downloadBytes('f1', maxBytes: 100), throwsFormatException);
    expect(pulled, isFalse);
  });

  test('cuts the stream as soon as it exceeds the cap (no Content-Length)', () async {
    var emitted = 0;
    final client = _StreamClient((_, _) => ok(() async* {
          for (var i = 0; i < 1000; i++) {
            emitted++;
            yield List<int>.filled(10, 1);
          }
        }()));
    await expectLater(service(client, []).downloadBytes('f1', maxBytes: 35), throwsFormatException);
    expect(emitted, lessThan(10));
    expect(client.closed, isTrue);
  });

  test('retries once with a fresh token on 401', () async {
    final refreshes = <bool>[];
    final client = _StreamClient((req, call) =>
        call == 1 ? ok(Stream.value(const <int>[]), status: 401) : ok(Stream.value([9]), length: 1));
    final bytes = await service(client, refreshes).downloadBytes('f1');
    expect(bytes, [9]);
    expect(refreshes, [false, true]);
  });

  test('HTTP errors become a GoogleDriveException', () async {
    final client = _StreamClient((_, _) => ok(Stream.value(const <int>[]), status: 404));
    await expectLater(service(client, []).downloadBytes('f1'), throwsA(isA<GoogleDriveException>()));
  });
}
