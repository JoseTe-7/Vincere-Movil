import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextStyle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';

import 'telestrator_timing.dart';
import 'text_overlay_paint.dart';

/// Rasterised text layers of one export call: the `bitmaps` payload and its temporary PNG files.
///
/// Contract with the native exporters (key `bitmaps`, sent beside `strokes` / `drawings`; omitted
/// when empty): a list of
/// `{path: String (absolute PNG), x, y, w, h: double (0..1, top-left corner and size of the box
/// relative to the OUTPUT frame), z: int, layerId: String, kind: 'text', visibility:
/// {kind: 'window', startMs, endMs} | {kind: 'freeze', atMs}}`, with the same (trimmed) time axis
/// and semantics as the `visibility` of `strokes`.
class TelestratorBitmaps {
  const TelestratorBitmaps(this.items, [this._dir]);

  static const empty = TelestratorBitmaps([]);

  final List<Map<String, Object>> items;
  final Directory? _dir;

  bool get isEmpty => items.isEmpty;

  /// Adds `bitmaps` to a native call arguments map (nothing when there is none).
  void addTo(Map<String, Object?> arguments) {
    if (items.isNotEmpty) arguments['bitmaps'] = items;
  }

  /// Deletes the temporary PNGs. Safe to call more than once.
  Future<void> dispose() async {
    final dir = _dir;
    if (dir == null) return;
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (error) {
      debugPrint('VincereHandball: no se pudo limpiar los PNG de texto: $error');
    }
  }
}

/// Output frame size used to rasterise: the video size, never above [maxSide] on its long side.
ui.Size telestratorRasterSize(ui.Size video, {double maxSide = 2560}) {
  if (video.width <= 0 || video.height <= 0) return const ui.Size(1920, 1080);
  final scale = math.min(1.0, maxSide / math.max(video.width, video.height));
  return ui.Size((video.width * scale).roundToDouble(), (video.height * scale).roundToDouble());
}

/// Pixel size of the video at [path] (rotation applied), or null when it cannot be read.
Future<ui.Size?> probeVideoSize(String path) async {
  final controller = VideoPlayerController.file(File(path));
  try {
    await controller.initialize();
    final size = controller.value.size;
    return size.isEmpty ? null : size;
  } catch (_) {
    return null;
  } finally {
    await controller.dispose();
  }
}

/// Rasterises every text of the layers visible inside `[trimStartMs, trimEndMs]` (bottom to top by
/// `z`) to PNG files in a fresh temporary directory and returns them as the `bitmaps` payload.
/// Returns [TelestratorBitmaps.empty] (no directory created) when nothing needs it.
///
/// [outputSize] is the output frame in px; [dir] overrides the temporary directory (tests).
Future<TelestratorBitmaps> telestratorExportBitmaps(
  Iterable<TelestratorElement> layers, {
  required int trimStartMs,
  required int trimEndMs,
  required ui.Size outputSize,
  Directory? dir,
  TextStyle base = textOverlayBaseStyle,
}) async {
  final jobs = <(TelestratorElement, Map<String, Object>)>[];
  for (final layer in layersByZ(textLayersOf(layers))) {
    final visibility = telestratorExportVisibility(layer.timing, trimStartMs: trimStartMs, trimEndMs: trimEndMs);
    if (visibility != null) jobs.add((layer, visibility));
  }
  if (jobs.isEmpty) return TelestratorBitmaps.empty;
  final root = dir ??
      await Directory(p.join((await getTemporaryDirectory()).path, 'text_bitmaps', const Uuid().v4())).create(recursive: true);
  final items = <Map<String, Object>>[];
  try {
    var n = 0;
    for (final (layer, visibility) in jobs) {
      for (final text in textOverlaysOf(layer.strokes)) {
        final bitmap = await renderTextOverlayBitmap(text, outputSize, base: base);
        final file = File(p.join(root.path, '${n++}.png'));
        await file.writeAsBytes(bitmap.png, flush: true);
        items.add({
          'path': file.path,
          'x': bitmap.x,
          'y': bitmap.y,
          'w': bitmap.w,
          'h': bitmap.h,
          'z': layer.z,
          'layerId': layer.id,
          'kind': 'text',
          'visibility': visibility,
        });
      }
    }
  } catch (_) {
    await TelestratorBitmaps(const [], root).dispose();
    rethrow;
  }
  return TelestratorBitmaps(items, root);
}

/// Bitmaps for the overlay route (gallery / share / Drive / batch): no trim, so layers keep their
/// source time axis. Reads the clip's sidecar layers and the video size itself.
Future<TelestratorBitmaps> telestratorBitmapsForClip(
  String clipPath,
  Iterable<TelestratorElement> layers,
) async {
  if (textLayersOf(layers).isEmpty) return TelestratorBitmaps.empty;
  final size = telestratorRasterSize(await probeVideoSize(clipPath) ?? const ui.Size(1920, 1080));
  return telestratorExportBitmaps(
    layers,
    trimStartMs: 0,
    trimEndMs: 1 << 30,
    outputSize: size,
  );
}
