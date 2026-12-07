/// No-op implementation for browser builds, where clips are managed by object URLs/IndexedDB.
abstract final class ClipDrawingsStorePlatform {
  static String sidecarPath(String clipPath) => '$clipPath.drawings.json';

  static Future<List<Map<String, dynamic>>> load(String clipPath) async => <Map<String, dynamic>>[];

  static Future<void> append(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
  }) async {}

  static Future<void> replaceAt(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
  }) async {}

  static Future<void> removeAt(String clipPath, {required int atMs, int? endMs}) async {}

  static Future<void> delete(String clipPath) async {}
}
