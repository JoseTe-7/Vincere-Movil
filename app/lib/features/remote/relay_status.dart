/// State of the Camera's connection to the relay (remote access over the internet).
enum RelayStatus {
  /// Not running.
  off,

  /// Dialling the relay (first time or after a drop).
  connecting,

  /// Registered: viewers outside the local network can reach this Camera.
  online,

  /// The relay refused this room's secret (another install uses the same room id).
  unauthorized,

  /// The relay is unreachable or answered with an error; retrying.
  error,
}

/// What the Camera screen needs from a running relay agent; the real one is `CameraRelayAgent`
/// (dart:io), tests use a fake.
abstract interface class RelayHandle {
  RelayStatus get status;
  Stream<RelayStatus> get statusChanges;

  /// Remote viewers connected through the relay.
  int get viewerCount;

  /// Reconnect now (the network changed).
  void retryNow();

  Future<void> stop();
}
