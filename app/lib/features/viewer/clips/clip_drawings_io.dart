import 'dart:convert';
import 'dart:io';

import 'package:uuid/uuid.dart';

import 'telestrator_timing.dart';

/// Persistent drawing layers made over frames of a clip.
///
/// Drawings are stored beside the original MP4 in a small sidecar so they do not modify the
/// recording, database schema or existing clip compatibility. Each `drawings[]` entry is a
/// [TelestratorElement] (additive fields `id`, `timing`, `origin`; the file stays `version: 1`).
/// Entries written by older releases are migrated while reading.
abstract final class ClipDrawingsStorePlatform {
  static String sidecarPath(String clipPath) => '$clipPath.drawings.json';

  /// Writes are chained per clip so concurrent read-modify-write cycles never lose a layer.
  static final Map<String, Future<void>> _queues = {};

  static Future<T> _serial<T>(String clipPath, Future<T> Function() action) {
    final previous = _queues[clipPath] ?? Future<void>.value();
    final run = previous.then((_) => action());
    final tail = run.then<void>((_) {}, onError: (_) {});
    _queues[clipPath] = tail;
    tail.whenComplete(() {
      if (identical(_queues[clipPath], tail)) _queues.remove(clipPath);
    });
    return run;
  }

  /// JSON maps of the layers. Besides the sidecar fields, a `freeze` layer with its own hold adds
  /// `holdMs`, read by the native overlay export (share / gallery) as that pause's duration;
  /// `window` layers reach that route as a pause on their first frame (it cannot animate them).
  ///
  /// This is the payload of the native overlay route (gallery / share): every stroke carries
  /// `layerId`/`z`/`kind` and independent freezes of one frame form a single pause (see
  /// [overlayDrawingsJson]); windows stay separate and are shown over their range natively.
  static Future<List<Map<String, dynamic>>> load(String clipPath) async => [
        for (final json in overlayDrawingsJson(await loadElements(clipPath))) Map<String, dynamic>.from(json),
      ];

  /// Inserts or replaces the layer with the same id (independent layers never fuse). Throws on
  /// I/O errors so the caller can tell the user.
  static Future<void> upsertLayer(String clipPath, TelestratorElement layer) => _serial(clipPath, () async {
    final layers = await _readElements(clipPath);
    final next = [
      for (final l in layers)
        if (l.id != layer.id) l,
      _clean(layer.declared()),
    ];
    await _writeSnapshots(File(sidecarPath(clipPath)), next);
  });

  /// Removes the layer [id] (and the sidecar when it was the last one).
  static Future<void> removeLayer(String clipPath, String id) => _serial(clipPath, () async {
    final layers = await _readElements(clipPath);
    final next = removeElementById(layers, id);
    if (next.length == layers.length) return;
    if (next.isEmpty) {
      await delete(clipPath);
    } else {
      await _writeSnapshots(File(sidecarPath(clipPath)), next);
    }
  });

  /// Replaces the whole sidecar with [layers] (empty deletes it).
  static Future<void> saveLayers(String clipPath, List<TelestratorElement> layers) => _serial(clipPath, () async {
    if (layers.isEmpty) {
      await delete(clipPath);
    } else {
      await _writeSnapshots(File(sidecarPath(clipPath)), [for (final l in layers) _clean(l.declared())]);
    }
  });

  /// Deep, normalised copy of a layer (same strokes sanitising as [append]).
  static TelestratorElement _clean(TelestratorElement e) => TelestratorElement(
        id: e.id,
        atMs: e.atMs,
        strokes: [
          for (final s in e.strokes)
            _normalizeStroke({for (final entry in s.entries) if (entry.value != null) entry.key: entry.value!}),
        ],
        timing: e.timing,
        endMs: e.endMs,
        origin: e.origin,
        kind: e.declaredKind,
        z: e.z,
        style: e.style,
      );

  /// Migrated, sanitised layers ordered by start time (same-frame freezes already merged).
  ///
  /// Queued behind any write of the same clip, so the `.bak` recovery in [_readElements] never
  /// observes the sidecar missing in the middle of a publication.
  static Future<List<TelestratorElement>> loadElements(String clipPath) =>
      _serial(clipPath, () => _readElements(clipPath));
  /// True when the sidecar (or its only `.bak`) exists but cannot be read: corrupt JSON or a version
  /// this release does not know. Queued like [loadElements]. A missing sidecar is not unreadable.
  static Future<bool> isUnreadable(String clipPath) => _serial(clipPath, () async => (await _load(clipPath)).unreadable);

  /// Unqueued read (with `.bak` recovery); only for code already running inside [_serial].
  /// A damaged sidecar reads as empty so it never makes the video unplayable or unexportable.
  static Future<List<TelestratorElement>> _readElements(String clipPath) async => (await _load(clipPath)).layers;

  /// Parses a sidecar file; null when it is corrupt or its version/shape is not understood.
  static Future<List<TelestratorElement>?> _parse(File file) async {
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map || decoded['version'] != 1 || decoded['drawings'] is! List) return null;
      return readLayers(decoded['drawings'] as List);
    } catch (_) {
      return null;
    }
  }

  static Future<({List<TelestratorElement> layers, bool unreadable})> _load(String clipPath) async {
    final file = File(sidecarPath(clipPath));
    final backup = File('${file.path}.bak');
    final hasFile = await file.exists();
    final hasBackup = await backup.exists();
    if (!hasFile && !hasBackup) return (layers: <TelestratorElement>[], unreadable: false);
    if (hasFile) {
      final primary = await _parse(file);
      if (primary != null) {
        if (hasBackup) {
          try {
            await backup.delete();
          } on FileSystemException {
            // The primary sidecar is present and remains authoritative.
          }
        }
        return (layers: primary, unreadable: false);
      }
      // Unreadable primary: its `.bak` (if any) may be the only good copy and is never deleted here.
      final fallback = hasBackup ? await _parse(backup) : null;
      return (layers: fallback ?? <TelestratorElement>[], unreadable: true);
    }
    // Recover a previous write interrupted between staging the old file and publishing the new one.
    final recovered = await _parse(backup);
    if (recovered == null) return (layers: <TelestratorElement>[], unreadable: true);
    try {
      await backup.rename(file.path);
    } on FileSystemException {
      // Could not republish: the backup stays in place as the only copy and is used as is.
    }
    return (layers: recovered, unreadable: false);
  }

  /// Copies [source] to a `.corrupt` file that never overwrites an earlier one.
  static Future<void> _preserveCopy(File source) async {
    var target = File('${source.path}.corrupt');
    var n = 1;
    while (await target.exists()) {
      target = File('${source.path}.corrupt-${n++}');
    }
    await source.copy(target.path);
  }

  /// Optional per-stroke fields written by newer editors. Older sidecars simply lack them.
  static const _optionalStrokeKeys = ['width', 'opacity', 'style', 'shape', 'child', 'group', 'role', 'anchor', 'track'];

  /// Deep, growable copy of a stroke: colour and points are mandatory, the optional fields
  /// (thickness, opacity, editable-shape metadata) are preserved when present.
  static Map<String, Object?> _normalizeStroke(Map<String, Object?> stroke) => <String, Object?>{
        'color': stroke['color'] as int,
        'points': [
          for (final point in stroke['points'] as List) List<double>.from(point as List),
        ],
        for (final key in _optionalStrokeKeys)
          if (stroke[key] != null) key: _deepCopy(stroke[key]!),
      };

  static Object _deepCopy(Object value) {
    if (value is Map) {
      return <String, Object>{
        for (final e in value.entries)
          if (e.value != null) e.key.toString(): _deepCopy(e.value as Object),
      };
    }
    if (value is List) {
      return <Object>[for (final v in value) if (v != null) _deepCopy(v as Object)];
    }
    return value;
  }

  static TelestratorElement _build({
    required String id,
    required int atMs,
    required int? endMs,
    required List<Map<String, Object>> strokes,
    required TelestratorTiming? timing,
    String origin = 'authored',
    TelestratorElement? keep,
  }) {
    final safeAt = atMs < 0 ? 0 : atMs;
    final effective = timing ?? TelestratorTiming.freeze(startMs: safeAt);
    final safeEnd = endMs != null && endMs > effective.startMs ? endMs : null;
    return TelestratorElement(
      id: id,
      atMs: effective.startMs,
      strokes: [for (final s in strokes) _normalizeStroke(s)],
      timing: effective,
      endMs: safeEnd,
      origin: origin,
      kind: keep?.declaredKind,
      z: keep?.z ?? 0,
      style: keep?.style,
    );
  }

  /// Layer addressed by [id] or, for legacy callers, by the frame interval it covers.
  ///
  /// Without an id the frame holds one drawing for these callers (the whole union of its layers), so
  /// every freeze layer of that frame is addressed, however many independent layers it has.
  static List<TelestratorElement> _matching(List<TelestratorElement> layers, {String? id, required int atMs, int? endMs}) {
    if (id != null) return [for (final l in layers) if (l.id == id) l];
    final safeAt = atMs < 0 ? 0 : atMs;
    final probe = TelestratorElement(
      id: '',
      atMs: safeAt,
      strokes: const [],
      timing: TelestratorTiming.freeze(startMs: safeAt),
      endMs: endMs != null && endMs > safeAt ? endMs : null,
    );
    return [for (final l in layers) if (l.isFreeze && telestratorSameFrame(l, probe)) l];
  }

  /// Adds a layer. Only `freeze` layers of the same frame fuse (strokes concatenated, longer hold
  /// wins); a `window` layer is always stored as its own entry.
  static Future<void> append(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) async {
    if (strokes.isEmpty) return;
    await _serial(clipPath, () async {
      final file = File(sidecarPath(clipPath));
      await file.parent.create(recursive: true);
      final layers = await _readElements(clipPath);
      final element = _build(
        id: id ?? const Uuid().v4(),
        atMs: atMs,
        endMs: endMs,
        strokes: strokes,
        timing: timing,
      );
      await _writeSnapshots(file, mergeSameFrameFreezes([...layers, element]));
    });
  }

  /// Replaces the layer [id] (or, without an id, the one covering the frame interval) with the
  /// supplied drawing. An empty [strokes] list removes it.
  static Future<void> replaceAt(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) => _serial(clipPath, () async {
    final file = File(sidecarPath(clipPath));
    final layers = await _readElements(clipPath);
    final matching = _matching(layers, id: id, atMs: atMs, endMs: endMs);
    final existing = matching.firstOrNull;
    var next = layers;
    for (final m in matching) {
      next = removeElementById(next, m.id);
    }
    if (strokes.isNotEmpty) {
      next = mergeSameFrameFreezes([
        ...next,
        _build(
          id: existing?.id ?? id ?? const Uuid().v4(),
          atMs: atMs,
          endMs: endMs,
          strokes: strokes,
          timing: timing ?? existing?.timing,
          origin: existing?.origin ?? 'authored',
          keep: id != null ? existing : null,
        ),
      ]);
    }
    if (next.isEmpty) {
      await delete(clipPath);
    } else {
      await _writeSnapshots(file, next);
    }
  });

  /// Removes the layer [id] or, without an id, the one that overlaps the supplied frame interval.
  static Future<void> removeAt(String clipPath, {required int atMs, int? endMs, String? id}) => _serial(clipPath, () async {
    final file = File(sidecarPath(clipPath));
    final layers = await _readElements(clipPath);
    var next = layers;
    for (final m in _matching(layers, id: id, atMs: atMs, endMs: endMs)) {
      next = removeElementById(next, m.id);
    }
    if (next.isEmpty) {
      await delete(clipPath);
    } else {
      await _writeSnapshots(file, next);
    }
  });

  /// Atomic sidecar publication with recovery of the previous committed JSON on interruption.
  static Future<void> _writeSnapshots(File file, List<TelestratorElement> drawings) async {
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    final backup = File('${file.path}.bak');
    await temporary.writeAsString(
      jsonEncode({'version': 1, 'drawings': [for (final d in drawings) d.toJson()]}),
      flush: true,
    );
    final hasFile = await file.exists();
    // Never replace data this release cannot read without keeping a copy first (a failure here
    // aborts the write).
    if (hasFile) {
      if (await _parse(file) == null) {
        await _preserveCopy(file);
        if (await backup.exists()) await _preserveCopy(backup);
      }
    } else if (await backup.exists()) {
      await _preserveCopy(backup);
    }
    if (await backup.exists()) {
      try {
        await backup.delete();
      } on FileSystemException {
        // A stale backup must not prevent a new drawing from being saved.
      }
    }
    if (hasFile) await file.rename(backup.path);
    try {
      await temporary.rename(file.path);
    } catch (_) {
      if (!await file.exists() && await backup.exists()) await backup.rename(file.path);
      rethrow;
    }
    if (await backup.exists()) {
      try {
        await backup.delete();
      } on FileSystemException {
        // _readElements() removes a stale backup when the primary sidecar exists.
      }
    }
    if (await temporary.exists()) {
      try {
        await temporary.delete();
      } on FileSystemException {
        // The committed sidecar remains valid; a later delete cleans this temporary file.
      }
    }
  }

  static Future<void> delete(String clipPath) async {
    final base = sidecarPath(clipPath);
    for (final suffix in ['', '.tmp', '.bak']) {
      final file = File('$base$suffix');
      if (await file.exists()) await file.delete();
    }
  }
}
