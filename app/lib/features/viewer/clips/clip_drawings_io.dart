import 'dart:convert';
import 'dart:io';

/// Persistent drawing snapshot made over a paused frame of a clip.
///
/// Drawings are stored beside the original MP4 in a small sidecar so they do not modify the
/// recording, database schema or existing clip compatibility.
abstract final class ClipDrawingsStorePlatform {
  static String sidecarPath(String clipPath) => '$clipPath.drawings.json';

  static Future<List<Map<String, dynamic>>> load(String clipPath) async {
    final file = File(sidecarPath(clipPath));
    final backup = File('${file.path}.bak');
    // Recover a previous write interrupted between staging the old file and publishing the new one.
    if (!await file.exists() && await backup.exists()) {
      try {
        await backup.rename(file.path);
      } on FileSystemException {
        return <Map<String, dynamic>>[];
      }
    } else if (await file.exists() && await backup.exists()) {
      try {
        await backup.delete();
      } on FileSystemException {
        // The primary sidecar is present and remains authoritative.
      }
    }
    if (!await file.exists()) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map || decoded['version'] != 1 || decoded['drawings'] is! List) {
        return <Map<String, dynamic>>[];
      }
      return _mergeSameFrameSnapshots(<Map<String, dynamic>>[
        for (final raw in decoded['drawings'] as List)
          if (raw is Map) _deepMutableMap(raw),
      ]);
    } catch (_) {
      // A damaged/old sidecar must never make the original video unplayable or unexportable.
      return <Map<String, dynamic>>[];
    }
  }

  static Map<String, dynamic> _deepMutableMap(Map raw) => {
        for (final entry in raw.entries)
          entry.key.toString(): entry.value is List
              ? [
                  for (final value in entry.value as List)
                    value is Map
                        ? _deepMutableMap(value)
                        : value is List
                            ? [for (final item in value) item]
                            : value,
                ]
              : entry.value,
      };

  /// Optional per-stroke fields written by newer editors. Older sidecars simply lack them.
  static const _optionalStrokeKeys = ['width', 'opacity', 'style', 'shape', 'child', 'group', 'role', 'anchor', 'track'];

  /// Deep, growable copy of a stroke: colour and points are mandatory, the optional fields
  /// (thickness, opacity, editable-shape metadata) are preserved when present.
  static Map<String, Object> _normalizeStroke(Map<String, Object> stroke) => <String, Object>{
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

  /// Older releases stored one snapshot per tap, even when the coach drew again on the same
  /// paused frame. Combine those snapshots so export creates one pause and one set of labels.
  static List<Map<String, dynamic>> _mergeSameFrameSnapshots(
    List<Map<String, dynamic>> snapshots,
  ) {
    final ordered = snapshots.map(_deepMutableMap).toList()
      ..sort((a, b) => ((a['atMs'] as num?)?.toInt() ?? 0)
          .compareTo((b['atMs'] as num?)?.toInt() ?? 0));
    final merged = <Map<String, dynamic>>[];
    for (final snapshot in ordered) {
      final atMs = (snapshot['atMs'] as num?)?.toInt() ?? 0;
      final previous = merged.isEmpty ? null : merged.last;
      final previousAtMs = (previous?['atMs'] as num?)?.toInt() ?? -1000000;
      if (previous != null && _sameFrame(previous, snapshot, previousAtMs, atMs)) {
        final strokes = List<dynamic>.from(previous['strokes'] as List? ?? const [])
          ..addAll(List<dynamic>.from(snapshot['strokes'] as List? ?? const []));
        previous['strokes'] = strokes;
        final nextEnd = (snapshot['endMs'] as num?)?.toInt();
        final currentEnd = (previous['endMs'] as num?)?.toInt();
        if (nextEnd != null && (currentEnd == null || nextEnd > currentEnd)) {
          previous['endMs'] = nextEnd;
        }
      } else {
        merged.add(snapshot);
      }
    }
    return merged;
  }

  /// Prefer exact frame interval overlap when available; old sidecars only have a timestamp,
  /// so they retain the one-millisecond compatibility tolerance.
  static bool _sameFrame(
    Map<String, dynamic> previous,
    Map<String, dynamic> current,
    int previousAtMs,
    int currentAtMs,
  ) {
    if ((currentAtMs - previousAtMs).abs() <= 1) return true;
    final previousEndMs = (previous['endMs'] as num?)?.toInt();
    final currentEndMs = (current['endMs'] as num?)?.toInt();
    return previousEndMs != null &&
        currentEndMs != null &&
        currentAtMs < previousEndMs &&
        previousAtMs < currentEndMs;
  }

  static Future<void> append(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
  }) async {
    if (strokes.isEmpty) return;
    final file = File(sidecarPath(clipPath));
    await file.parent.create(recursive: true);
    // load() may have returned a const/immutable snapshot in older versions. Always create a
    // growable list and deep-copy the incoming points before appending/persisting.
    final drawings = _mergeSameFrameSnapshots(await load(clipPath));
    final mutableStrokes = <Map<String, Object>>[
      for (final stroke in strokes) _normalizeStroke(stroke),
    ];
    final safeAtMs = atMs < 0 ? 0 : atMs;
    final safeEndMs = endMs != null && endMs > safeAtMs ? endMs : null;
    final matchingIndex = drawings.indexWhere((drawing) {
      final existingAtMs = (drawing['atMs'] as num?)?.toInt() ?? -1;
      return _sameFrame(
        drawing,
        {'atMs': safeAtMs, if (safeEndMs != null) 'endMs': safeEndMs},
        existingAtMs,
        safeAtMs,
      );
    });
    if (matchingIndex >= 0) {
      final existing = drawings[matchingIndex];
      final mergedStrokes = List<Map<String, Object>>.from(
        (existing['strokes'] as List? ?? const <Map<String, Object>>[])
            .map((stroke) => Map<String, Object>.from(stroke as Map)),
      )..addAll(mutableStrokes);
      existing['strokes'] = mergedStrokes;
      final previousEnd = (existing['endMs'] as num?)?.toInt();
      if (safeEndMs != null) {
        existing['endMs'] = previousEnd == null ? safeEndMs : (previousEnd > safeEndMs ? previousEnd : safeEndMs);
      }
    } else {
      drawings.add({
        'atMs': safeAtMs,
        if (safeEndMs != null) 'endMs': safeEndMs,
        'strokes': mutableStrokes,
      });
    }
    drawings.sort((a, b) => ((a['atMs'] as num?)?.toInt() ?? 0)
        .compareTo((b['atMs'] as num?)?.toInt() ?? 0));
    await _writeSnapshots(file, drawings);
  }

  /// Replaces the complete drawing for a frame. Used by the review screen when an existing
  /// annotation is edited, so edits never leave a second snapshot at the same timestamp.
  static Future<void> replaceAt(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
  }) async {
    final file = File(sidecarPath(clipPath));
    final drawings = _mergeSameFrameSnapshots(await load(clipPath));
    final safeAtMs = atMs < 0 ? 0 : atMs;
    final safeEndMs = endMs != null && endMs > safeAtMs ? endMs : null;
    final matching = drawings.indexWhere((drawing) => _sameFrame(
          drawing,
          {'atMs': safeAtMs, if (safeEndMs != null) 'endMs': safeEndMs},
          (drawing['atMs'] as num?)?.toInt() ?? -1,
          safeAtMs,
        ));
    if (strokes.isEmpty) {
      if (matching >= 0) drawings.removeAt(matching);
    } else {
      final normalizedStrokes = <Map<String, Object>>[
        for (final stroke in strokes) _normalizeStroke(stroke),
      ];
      final snapshot = <String, dynamic>{
        'atMs': safeAtMs,
        if (safeEndMs != null) 'endMs': safeEndMs,
        'strokes': normalizedStrokes,
      };
      if (matching >= 0) {
        drawings[matching] = snapshot;
      } else {
        drawings.add(snapshot);
      }
      drawings.sort((a, b) => ((a['atMs'] as num?)?.toInt() ?? 0)
          .compareTo((b['atMs'] as num?)?.toInt() ?? 0));
    }
    await _writeSnapshots(file, drawings);
  }

  /// Removes the annotation that overlaps the supplied frame interval.
  static Future<void> removeAt(String clipPath, {required int atMs, int? endMs}) async {
    final file = File(sidecarPath(clipPath));
    final drawings = _mergeSameFrameSnapshots(await load(clipPath));
    final safeAtMs = atMs < 0 ? 0 : atMs;
    drawings.removeWhere((drawing) => _sameFrame(
          drawing,
          {'atMs': safeAtMs, if (endMs != null && endMs > safeAtMs) 'endMs': endMs},
          (drawing['atMs'] as num?)?.toInt() ?? -1,
          safeAtMs,
        ));
    if (drawings.isEmpty) {
      await delete(clipPath);
    } else {
      await _writeSnapshots(file, drawings);
    }
  }

  /// Atomic sidecar publication with recovery of the previous committed JSON on interruption.
  static Future<void> _writeSnapshots(File file, List<Map<String, dynamic>> drawings) async {
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    final backup = File('${file.path}.bak');
    await temporary.writeAsString(jsonEncode({'version': 1, 'drawings': drawings}), flush: true);
    if (await backup.exists()) {
      try {
        await backup.delete();
      } on FileSystemException {
        // A stale backup must not prevent a new drawing from being saved.
      }
    }
    if (await file.exists()) await file.rename(backup.path);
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
        // load() removes a stale backup when the primary sidecar exists.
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
