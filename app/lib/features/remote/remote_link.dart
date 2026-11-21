import 'package:flutter/foundation.dart';

/// Query keys the Camera's QR carries besides the token (`k`) for remote access:
/// `r` = relay room id, `s` = relay server URL.
const remoteRoomParam = 'r';
const remoteRelayParam = 's';

/// The relay coordinates of a Camera, read from its QR.
@immutable
class RemoteLinkInfo {
  const RemoteLinkInfo({required this.room, required this.relay});

  final String room;

  /// `https://relay.example.com`
  final Uri relay;

  @override
  bool operator ==(Object other) => other is RemoteLinkInfo && other.room == room && other.relay == relay;

  @override
  int get hashCode => Object.hash(room, relay);
}

/// Remote part of a scanned Camera QR (`…/?k=<token>&r=<room>&s=<relay>`); null when the QR has none
/// (a Camera with remote access off, or an older version).
RemoteLinkInfo? parseRemoteInfo(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return null;
  final room = uri.queryParameters[remoteRoomParam];
  final relay = normalizeRelayUrl(uri.queryParameters[remoteRelayParam] ?? '');
  if (room == null || !RegExp(r'^[0-9a-f]{32}$').hasMatch(room) || relay == null) return null;
  return RemoteLinkInfo(room: room, relay: relay);
}

/// A relay address typed by the user or compiled in: `https://host[:port]`, no path. Plain `http`
/// is accepted only for local test relays, because Android blocks cleartext traffic to the internet.
Uri? normalizeRelayUrl(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  if (!text.contains('://')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  final local = uri.host == 'localhost' ||
      RegExp(r'^(10\.|127\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)').hasMatch(uri.host);
  if (uri.scheme != 'https' && !(uri.scheme == 'http' && local)) return null;
  return Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null);
}

/// `?k=…&r=…&s=…` for the Camera's QR.
String remoteQueryParameters({required String token, required String room, required Uri relay}) =>
    'k=$token&$remoteRoomParam=$room&$remoteRelayParam=${Uri.encodeQueryComponent(relay.toString())}';
