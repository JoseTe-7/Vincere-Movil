import 'package:replay_protocol/replay_protocol.dart';

/// Ports of the multi-tagger module. The core ([TaggerClient], [TaggerHost]) only knows these
/// interfaces; `multitag_adapters.dart` is the single file that binds them to the app's library,
/// club profile and tag state, so the module can move into a larger app unchanged.

/// Who is tagging on this device.
class TaggerIdentity {
  const TaggerIdentity({required this.deviceId, required this.name, this.role = ''});

  final String deviceId;
  final String name;

  /// A `ClubRole` name, or empty.
  final String role;
}

/// What the client needs from the host's channel (a [SessionLink] in the app, a fake in tests).
abstract interface class TaggerTransport {
  bool get isConnected;

  /// True while the socket is welcomed; emits on every change (also on reconnect).
  Stream<bool> get connection;
  Stream<WsMessage> get messages;
  bool send(WsMessage message);
}

/// Where remote events land in this device's state.
abstract interface class TaggerSink {
  /// An event from another tagger. [present] is the tag's final state after the host's order;
  /// [addedBy] is the event that currently owns the tag (the first writer) when [present].
  Future<void> applyRemote(TagEvent event, {required bool present, TagEvent? addedBy});

  /// The host ordered one of this device's own events.
  Future<void> ownAcked(TagEvent event, int hostSeq);
}

/// Persists the client's outbox between runs (JSON text).
abstract interface class TaggerStateStore {
  String? read();
  Future<void> write(String json);
}

/// A rejected event the host dropped; shown in the host panel so the coach knows why.
class TaggerDiscardRecord {
  const TaggerDiscardRecord(this.reason, this.detail, this.at);

  final String reason;
  final String detail;
  final DateTime at;
}

/// Query parameter of the Camera's QR that carries the multi-tagger secret. It is only in the QR
/// (local to the room); the relay never sees it, only the hash of the pairing code.
const taggerSecretParam = 'm';
