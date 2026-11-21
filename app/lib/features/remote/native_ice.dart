import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Gives the native live streamer (libwebrtc in the capture plugin) the STUN/TURN servers to use
/// for remote viewers. An empty list restores local-network-only behaviour.
abstract final class NativeIce {
  static const _channel = MethodChannel('vincerehandball/live_ice');

  static Future<void> set(List<Map<String, Object?>> servers) async {
    try {
      await _channel.invokeMethod<void>('set', servers);
    } on MissingPluginException {
      // Not on the Android capture plugin (tests, web): nothing to configure.
    } catch (e) {
      debugPrint('Could not set live ICE servers: $e');
    }
  }
}
