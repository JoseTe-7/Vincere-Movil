import 'clip_drawings_stub.dart'
    if (dart.library.io) 'clip_drawings_io.dart' as platform;
import 'telestrator_timing.dart';

/// Platform facade for persistent drawing layers. Native platforms store a JSON sidecar next
/// to the MP4; browser builds intentionally use a no-op implementation because their clips are
/// object URLs and do not have a writable filesystem path.
///
/// Layers carry an `id` and a `timing` (see [TelestratorElement]); sidecars from older releases
/// are migrated on read. Without an id, [replaceAt]/[removeAt] address a layer by its frame.
abstract final class ClipDrawingsStore {
  static String sidecarPath(String clipPath) => platform.ClipDrawingsStorePlatform.sidecarPath(clipPath);

  /// Layers as JSON maps (`id`, `atMs`, `endMs?`, `strokes`, `timing`, `origin`).
  static Future<List<Map<String, dynamic>>> load(String clipPath) =>
      platform.ClipDrawingsStorePlatform.load(clipPath);

  /// Layers as typed elements.
  static Future<List<TelestratorElement>> loadElements(String clipPath) =>
      platform.ClipDrawingsStorePlatform.loadElements(clipPath);

  /// True when the sidecar exists but cannot be read (corrupt or from a newer version). The next
  /// write keeps a `.corrupt` copy of it before replacing it.
  static Future<bool> isUnreadable(String clipPath) => platform.ClipDrawingsStorePlatform.isUnreadable(clipPath);

  static Future<void> append(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) => platform.ClipDrawingsStorePlatform.append(
        clipPath,
        atMs: atMs,
        endMs: endMs,
        strokes: strokes,
        id: id,
        timing: timing,
      );

  static Future<void> replaceAt(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) => platform.ClipDrawingsStorePlatform.replaceAt(
        clipPath,
        atMs: atMs,
        endMs: endMs,
        strokes: strokes,
        id: id,
        timing: timing,
      );

  static Future<void> removeAt(String clipPath, {required int atMs, int? endMs, String? id}) =>
      platform.ClipDrawingsStorePlatform.removeAt(clipPath, atMs: atMs, endMs: endMs, id: id);

  static Future<void> delete(String clipPath) => platform.ClipDrawingsStorePlatform.delete(clipPath);

  /// Layer-model writes (independent layers, no fusion). They throw on I/O errors.
  static Future<void> upsertLayer(String clipPath, TelestratorElement layer) =>
      platform.ClipDrawingsStorePlatform.upsertLayer(clipPath, layer);

  static Future<void> removeLayer(String clipPath, String id) =>
      platform.ClipDrawingsStorePlatform.removeLayer(clipPath, id);

  /// Replaces the whole sidecar (an empty list deletes it).
  static Future<void> saveLayers(String clipPath, List<TelestratorElement> layers) =>
      platform.ClipDrawingsStorePlatform.saveLayers(clipPath, layers);
}

/// Storage contract of the layers of a clip, independent of the persistence engine (no Drift): the
/// editor and exporters depend on this, not on the sidecar. Another backend (for example the main
/// app database) only has to implement it.
abstract interface class ClipLayerRepository {
  /// Layers bottom to top by `z`, legacy entries already migrated / split by kind.
  Future<List<OverlayLayer>> load(String clipPath);

  Future<void> upsert(String clipPath, OverlayLayer layer);

  Future<void> remove(String clipPath, String layerId);

  /// Replaces every layer of the clip (empty removes them all).
  Future<void> replaceAll(String clipPath, List<OverlayLayer> layers);
}

/// [ClipLayerRepository] over the `<clip>.mp4.drawings.json` sidecar (atomic writes, serial queue).
class SidecarClipLayerRepository implements ClipLayerRepository {
  const SidecarClipLayerRepository();

  @override
  Future<List<OverlayLayer>> load(String clipPath) async => layersByZ(await ClipDrawingsStore.loadElements(clipPath));

  @override
  Future<void> upsert(String clipPath, OverlayLayer layer) => ClipDrawingsStore.upsertLayer(clipPath, layer);

  @override
  Future<void> remove(String clipPath, String layerId) => ClipDrawingsStore.removeLayer(clipPath, layerId);

  @override
  Future<void> replaceAll(String clipPath, List<OverlayLayer> layers) =>
      ClipDrawingsStore.saveLayers(clipPath, layers);
}
