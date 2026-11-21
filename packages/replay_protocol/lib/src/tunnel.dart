import 'dart:convert';
import 'dart:typed_data';

/// Frame types of the relay tunnel: one pipe per Viewer, carrying many HTTP-like requests and
/// WebSocket sessions to the Camera's own API server, so the whole API v1 works unchanged over the
/// internet. The relay in between sees only opaque binary frames.
///
/// Frame = `type(1) | stream(4, big endian) | body`. Streams are numbered by the Viewer (odd,
/// increasing); stream 0 is the pipe itself (ping/pong).
abstract final class TunnelFrameType {
  /// body: JSON `{"m": method, "p": path+query, "h": {header: value}}`.
  static const request = 1;
  static const requestBody = 2;
  static const requestEnd = 3;

  /// body: JSON `{"s": status, "r": reason, "h": {header: value}}`.
  static const response = 4;
  static const responseBody = 5;
  static const responseEnd = 6;

  /// body: JSON `{"p": path+query}`; answered by [wsOpened] or [error].
  static const wsOpen = 7;
  static const wsOpened = 8;

  /// body: UTF-8 text of one WebSocket message (either direction).
  static const wsText = 9;

  /// body: JSON `{"c": code, "r": reason}` (either direction).
  static const wsClose = 10;

  /// Abort a stream (either direction). Empty body.
  static const cancel = 11;

  /// Viewer → Camera: body is a big-endian uint32 of response bytes the Camera may send on the
  /// stream. Flow control, so a slow mobile link never makes the Camera buffer a whole clip.
  static const credit = 12;

  static const ping = 13;
  static const pong = 14;

  /// Camera → Viewer: body JSON `{"m": message}`; ends the stream.
  static const error = 15;
}

/// Response bytes a Camera may send before the Viewer grants more credit.
const tunnelInitialCredit = 1024 * 1024;

/// Largest body chunk in one frame.
const tunnelChunkSize = 32 * 1024;

/// Relay endpoints (paths on the relay's host).
abstract final class RelayApi {
  static const camera = '/v1/camera';
  static const cameraData = '/v1/camera-data';
  static const viewer = '/v1/viewer';
  static const resolve = '/v1/resolve';
  static const ice = '/v1/ice';

  /// Host suffix of the placeholder address a remote Camera gets in the Viewer: `r<roomId>.remote`.
  /// It never resolves; the Viewer's tunnel client routes any request to it through the relay.
  static const remoteHostSuffix = '.remote';

  static String hostForRoom(String roomId) => 'r$roomId$remoteHostSuffix';

  /// Room id behind a placeholder host, or null if [host] is a normal address.
  static String? roomFromHost(String host) {
    if (!host.endsWith(remoteHostSuffix)) return null;
    final id = host.substring(1, host.length - remoteHostSuffix.length);
    return RegExp(r'^[0-9a-f]{32}$').hasMatch(id) && host.startsWith('r') ? id : null;
  }
}

class TunnelFrame {
  const TunnelFrame(this.type, this.stream, [this.body]);

  /// A frame whose body is [value] as JSON.
  factory TunnelFrame.json(int type, int stream, Map<String, Object?> value) =>
      TunnelFrame(type, stream, Uint8List.fromList(utf8.encode(jsonEncode(value))));

  factory TunnelFrame.text(int type, int stream, String text) =>
      TunnelFrame(type, stream, Uint8List.fromList(utf8.encode(text)));

  factory TunnelFrame.credit(int stream, int bytes) {
    final body = ByteData(4)..setUint32(0, bytes);
    return TunnelFrame(TunnelFrameType.credit, stream, body.buffer.asUint8List());
  }

  final int type;
  final int stream;
  final Uint8List? body;

  Uint8List encode() {
    final payload = body;
    final out = Uint8List(5 + (payload?.length ?? 0));
    out[0] = type;
    ByteData.sublistView(out).setUint32(1, stream);
    if (payload != null) out.setRange(5, out.length, payload);
    return out;
  }

  /// Null when [bytes] is too short to be a frame.
  static TunnelFrame? decode(List<int> bytes) {
    if (bytes.length < 5) return null;
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    final stream = ByteData.sublistView(data).getUint32(1);
    return TunnelFrame(data[0], stream, Uint8List.sublistView(data, 5));
  }

  /// The body parsed as a JSON object; empty when absent or malformed.
  Map<String, Object?> get jsonBody {
    final b = body;
    if (b == null || b.isEmpty) return const {};
    try {
      final decoded = jsonDecode(utf8.decode(b));
      return decoded is Map<String, Object?> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  String get textBody => body == null ? '' : utf8.decode(body!, allowMalformed: true);

  int get creditBytes => body == null || body!.length < 4 ? 0 : ByteData.sublistView(body!).getUint32(0);
}
