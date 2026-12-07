import 'clip_drawings_stub.dart'
    if (dart.library.io) 'clip_drawings_io.dart' as platform;

/// Platform facade for persistent drawing snapshots. Native platforms store a JSON sidecar next
/// to the MP4; browser builds intentionally use a no-op implementation because their clips are
/// object URLs and do not have a writable filesystem path.
abstract final class ClipDrawingsStore {
  static String sidecarPath(String clipPath) => platform.ClipDrawingsStorePlatform.sidecarPath(clipPath);

  static Future<List<Map<String, dynamic>>> load(String clipPath) =>
      platform.ClipDrawingsStorePlatform.load(clipPath);

  static Future<void> append(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
  }) => platform.ClipDrawingsStorePlatform.append(clipPath, atMs: atMs, endMs: endMs, strokes: strokes);

  static Future<void> replaceAt(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
  }) => platform.ClipDrawingsStorePlatform.replaceAt(
        clipPath,
        atMs: atMs,
        endMs: endMs,
        strokes: strokes,
      );

  static Future<void> removeAt(String clipPath, {required int atMs, int? endMs}) =>
      platform.ClipDrawingsStorePlatform.removeAt(clipPath, atMs: atMs, endMs: endMs);

  static Future<void> delete(String clipPath) => platform.ClipDrawingsStorePlatform.delete(clipPath);
}
