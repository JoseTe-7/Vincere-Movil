import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:replay_protocol/replay_protocol.dart';

/// The relay stores only this hash of the pairing code, never the code.
String relayCodeHash(String code) => sha256.convert(utf8.encode('vincere:${code.trim()}')).toString();

/// ICE servers (STUN/TURN) as the maps `RTCConfiguration` and libwebrtc take.
typedef IceServers = List<Map<String, Object?>>;

class RelayException implements Exception {
  const RelayException(this.code);

  /// `rate_limited`, `camera_offline`, `unreachable`, …
  final String code;

  @override
  String toString() => 'RelayException($code)';
}

/// Plain HTTP calls to the relay (resolve a pairing code, get ICE servers).
class RelayClient {
  RelayClient(this.base, this.client);

  final Uri base;
  final http.Client client;

  /// Rooms whose Camera currently shows [code]. Normally one; empty when the code is wrong or the
  /// Camera is offline (the relay does not say which).
  Future<List<String>> resolve(String code) async {
    final res = await _go(() => client.post(
          base.replace(path: RelayApi.resolve),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'codeHash': relayCodeHash(code)}),
        ));
    if (res.statusCode == 429) throw const RelayException('rate_limited');
    if (res.statusCode != 200) throw RelayException('http_${res.statusCode}');
    final rooms = (jsonDecode(res.body) as Map<String, Object?>)['rooms'];
    return [for (final r in (rooms as List<Object?>? ?? const [])) '$r'];
  }

  /// STUN/TURN servers for [roomId]'s live video. Only given while that Camera is online.
  Future<IceServers> iceServers(String roomId) async {
    final res = await _go(() => client.get(base.replace(path: RelayApi.ice, queryParameters: {'room': roomId})));
    if (res.statusCode == 404) throw const RelayException('camera_offline');
    if (res.statusCode == 429) throw const RelayException('rate_limited');
    if (res.statusCode != 200) throw RelayException('http_${res.statusCode}');
    final servers = (jsonDecode(res.body) as Map<String, Object?>)['iceServers'];
    return [
      for (final s in (servers as List<Object?>? ?? const []))
        if (s is Map<String, Object?>) Map<String, Object?>.of(s),
    ];
  }

  Future<http.Response> _go(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const RelayException('unreachable');
    }
  }
}
