import '../../../core/media/media_store_web.dart';
import 'clip_drawings_sidecar.dart';
import 'telestrator_timing.dart';

/// Browser builds: layers live in the media store beside library clips; clips held only in memory
/// (live session) keep none.
abstract final class ClipDrawingsStorePlatform {
  static final _drawings = SidecarDrawings(createMediaStore());

  static String sidecarPath(String clipPath) => '$clipPath${SidecarDrawings.suffix}';

  static Future<List<Map<String, dynamic>>> load(String clipPath) => _drawings.load(clipPath);

  static Future<List<TelestratorElement>> loadElements(String clipPath) => _drawings.loadElements(clipPath);

  static Future<bool> isUnreadable(String clipPath) => _drawings.isUnreadable(clipPath);

  static Future<void> append(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) =>
      _drawings.append(clipPath, atMs: atMs, endMs: endMs, strokes: strokes, id: id, timing: timing);

  static Future<void> replaceAt(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) =>
      _drawings.replaceAt(clipPath, atMs: atMs, endMs: endMs, strokes: strokes, id: id, timing: timing);

  static Future<void> upsertLayer(String clipPath, TelestratorElement layer) => _drawings.upsertLayer(clipPath, layer);

  static Future<void> removeLayer(String clipPath, String id) => _drawings.removeLayer(clipPath, id);

  static Future<void> saveLayers(String clipPath, List<TelestratorElement> layers) =>
      _drawings.saveLayers(clipPath, layers);

  static Future<void> removeAt(String clipPath, {required int atMs, int? endMs, String? id}) =>
      _drawings.removeAt(clipPath, atMs: atMs, endMs: endMs, id: id);

  static Future<void> delete(String clipPath) => _drawings.delete(clipPath);
}
