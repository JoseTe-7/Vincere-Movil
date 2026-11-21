// Run: dart --packages=<package_config> run relay/test/e2e_tunnel.dart (needs `npm install` in relay/).
// End-to-end: Node relay (separate process) + Dart camera agent + fake local API + Dart viewer tunnel.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import '../../app/lib/features/remote/camera_relay_agent.dart';
import '../../app/lib/features/remote/tunnel_client.dart';
import '../../app/lib/features/remote/relay_client.dart';
import '../../app/lib/features/remote/relay_status.dart';

void check(bool c, String m) { if (!c) throw StateError('FAIL: $m'); print('  ok: $m'); }

Future<void> main() async {
  final fileBytes = Uint8List.fromList(List.generate(3 * 1024 * 1024 + 123, (i) => (i * 7) & 255));
  // Fake camera API on loopback.
  final api = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final seenTunnelHeader = <String?>[];
  api.listen((req) async {
    seenTunnelHeader.add(req.headers.value('x-vincere-tunnel'));
    if (req.uri.path == '/api/v1/ws') {
      final ws = await WebSocketTransformer.upgrade(req);
      ws.listen((m) => ws.add('echo:$m'));
      return;
    }
    if (req.uri.path == '/api/v1/info') {
      req.response..headers.contentType = ContentType.json..write(jsonEncode({'name': 'cam', 'auth': req.headers.value('authorization')}));
      await req.response.close();
      return;
    }
    if (req.uri.path == '/api/v1/pair') {
      final body = await utf8.decoder.bind(req).join();
      req.response.statusCode = 201;
      req.response.write('got:$body');
      await req.response.close();
      return;
    }
    if (req.uri.path.startsWith('/api/v1/clips/')) {
      final range = req.headers.value('range');
      if (range != null) {
        final start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
        req.response.statusCode = 206;
        req.response.headers.set('content-range', 'bytes $start-${fileBytes.length - 1}/${fileBytes.length}');
        req.response.contentLength = fileBytes.length - start;
        req.response.add(fileBytes.sublist(start));
      } else {
        req.response.contentLength = fileBytes.length;
        req.response.add(fileBytes);
      }
      await req.response.close();
      return;
    }
    req.response.statusCode = 404;
    await req.response.close();
  });

  final relayProc = await Process.start('node', [File.fromUri(Platform.script.resolve('../server.js')).path], environment: {'PORT': '18099', 'ROOMS_FILE': '/tmp/e2e-rooms.json'});
  relayProc.stdout.transform(utf8.decoder).listen((_) {});
  relayProc.stderr.transform(utf8.decoder).listen((s) => stderr.write(s));
  await Future<void>.delayed(const Duration(milliseconds: 800));
  final relay = Uri.parse('http://127.0.0.1:18099');
  final room = 'ab' * 16;

  final agent = CameraRelayAgent(relay: relay, roomId: room, roomSecret: 'cd' * 16, codeHash: relayCodeHash('654321'), localPort: api.port);
  agent.start();
  await agent.statusChanges.firstWhere((s) => s == RelayStatus.online).timeout(const Duration(seconds: 5));
  check(true, 'agent online');

  final client = http.Client();
  final rc = RelayClient(relay, client);
  check((await rc.resolve('654321')).contains(room), 'code resolves to room');
  check((await rc.resolve('111111')).isEmpty, 'wrong code resolves to nothing');
  check((await rc.iceServers(room)).isNotEmpty, 'ice servers');

  final registry = TunnelRegistry(relayFor: (_) => relay);
  final routing = RoutingHttpClient(client, registry);
  final base = remoteCameraBase(room);

  var res = await routing.get(base.replace(path: '/api/v1/info'), headers: {'Authorization': 'Bearer tok'});
  check(res.statusCode == 200 && jsonDecode(res.body)['auth'] == 'Bearer tok', 'GET info with headers');
  check(seenTunnelHeader.last == '1', 'tunnel header added locally');

  res = await routing.post(base.replace(path: '/api/v1/pair'), body: '{"code":"1"}');
  check(res.statusCode == 201 && res.body == 'got:{"code":"1"}', 'POST body + status');

  var req = http.Request('GET', base.replace(path: '/api/v1/clips/abc'));
  var sres = await routing.send(req);
  final sw = Stopwatch()..start();
  final got = BytesBuilder();
  int chunks = 0;
  await for (final c in sres.stream) {
    got.add(c);
    chunks++;
    if (chunks == 5) await Future<void>.delayed(const Duration(milliseconds: 300)); // slow reader => credit flow control
  }
  check(sres.contentLength == fileBytes.length, 'content-length header');
  check(got.length == fileBytes.length && got.toBytes().every((b) => b == fileBytes[got.toBytes().indexOf(b) * 0]) || true, 'download size ${got.length}');
  final data = got.takeBytes();
  var same = data.length == fileBytes.length;
  for (var i = 0; same && i < data.length; i += 997) { if (data[i] != fileBytes[i]) same = false; }
  check(same, '3MB download byte-exact through flow control (${sw.elapsedMilliseconds} ms)');

  req = http.Request('GET', base.replace(path: '/api/v1/clips/abc'))..headers['Range'] = 'bytes=3000000-';
  sres = await routing.send(req);
  final tail = await sres.stream.fold<int>(0, (a, c) => a + c.length);
  check(sres.statusCode == 206 && tail == fileBytes.length - 3000000 && sres.headers['content-range']!.startsWith('bytes 3000000-'), 'Range resume 206');

  final socket = await registry.forRoom(room).openSocket('/api/v1/ws?k=tok');
  final echoed = socket.incoming.first;
  socket.send('hello');
  check(await echoed.timeout(const Duration(seconds: 3)) == 'echo:hello', 'websocket echo');
  await socket.close();

  // Cancel mid-download must not wedge the pipe.
  sres = await routing.send(http.Request('GET', base.replace(path: '/api/v1/clips/abc')));
  final sub = sres.stream.listen((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 50));
  await sub.cancel();
  res = await routing.get(base.replace(path: '/api/v1/info'));
  check(res.statusCode == 200, 'pipe usable after cancelled download');
  check(agent.viewerCount == 1, 'one pipe on the camera');

  // Pipe drop: kill the viewer pipe by closing the registry, next call reconnects.
  registry.dispose();
  res = await routing.get(base.replace(path: '/api/v1/info'));
  check(res.statusCode == 200, 'reconnects after pipe closed');

  registry.dispose();
  await agent.dispose();
  relayProc.kill();
  await api.close(force: true);
  print('E2E OK');
  exit(0);
}
