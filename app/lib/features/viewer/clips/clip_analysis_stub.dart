/// No-op implementation for browser builds, where clips have no writable filesystem path.
abstract final class ClipAnalysisStorePlatform {
  static Future<Object?> read(String path) async => null;

  static Future<void> write(String path, Map<String, Object> json) async {}

  static Future<void> remove(String path) async {}
}
