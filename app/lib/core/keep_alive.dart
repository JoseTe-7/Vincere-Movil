import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Keeps (Android foreground service / iOS background audio session) the coach's connection to the Camera alive with the
/// screen off (see `ViewerKeepAliveService.kt`). Every call is a safe no-op off Android, on web
/// and in tests (no platform channel there).
abstract final class AppKeepAlive {
  static const _channel = MethodChannel('vincerehandball/keepalive');

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static bool get _ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Android: foreground service. iOS: background audio session (see `AppDelegate.swift`).
  static bool get _supported => _android || _ios;

  /// Starts the service with its ongoing notification. False when Android refused (the app was
  /// not visible) or off Android; the connection then only lives while the app is on screen.
  static Future<bool> start({String? title, String? text}) async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('start', {'title': title, 'text': text}) ?? false;
    } on PlatformException catch (e) {
      debugPrint('AppKeepAlive.start failed: $e');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> stop() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  /// Whether Android exempts the app from battery optimization (Doze). Without the exemption,
  /// some phones (Xiaomi, Huawei, Samsung…) still cut the network after a while with the screen off.
  /// True off Android, where there is nothing to ask for.
  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!_android) return true;
    try {
      return await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations') ?? false;
    } on PlatformException catch (_) {
      return false;
    } on MissingPluginException {
      return true;
    }
  }

  /// Opens the system screen where the coach sets VincereHandball to "Don't optimize".
  static Future<bool> openBatterySettings() async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>('openBatterySettings') ?? false;
    } on PlatformException catch (_) {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
