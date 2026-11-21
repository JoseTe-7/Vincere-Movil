/// STUN/TURN servers the next live-view peer connection uses. Empty on a local network (no
/// Internet needed, SPEC §4); filled with the relay's servers when the Camera is reached remotely.
abstract final class LiveIce {
  static List<Map<String, Object?>> servers = const [];
}
