import 'clip_analysis_stub.dart'
    if (dart.library.io) 'clip_analysis_io.dart' as platform;
import 'zoom_region.dart';

/// Version written to the analysis sidecar. Readers ignore unknown fields so it can grow.
const clipAnalysisSchemaVersion = 1;

/// Allowed playback rates of a [SpeedSegment].
const speedRates = <double>[0.25, 0.5, 0.75, 1, 1.5, 2];

/// Shortest speed segment the editor creates or drags to (ms).
const speedMinSegmentMs = 200;

/// `0.5x`, `2x` label of a playback rate.
String speedRateLabel(double rate) => '${rate == rate.roundToDouble() ? rate.toInt() : rate}x';

enum SpeedDragKind { move, start, end }

/// Sorts [segments] and removes overlaps deterministically: each segment starts no earlier than the
/// end of the previous one (it is trimmed) and is dropped when nothing is left or it falls outside
/// `[0, lengthMs]`. Pass `lengthMs: null` to skip the upper clamp.
List<SpeedSegment> normalizeSpeedSegments(List<SpeedSegment> segments, {int? lengthMs}) {
  final sorted = [...segments]..sort((a, b) {
      final c = a.startMs.compareTo(b.startMs);
      return c != 0 ? c : a.endMs.compareTo(b.endMs);
    });
  final out = <SpeedSegment>[];
  var cursor = 0;
  for (final s in sorted) {
    final start = s.startMs < cursor ? cursor : s.startMs;
    var end = s.endMs;
    if (lengthMs != null && end > lengthMs) end = lengthMs;
    if (end <= start) continue;
    out.add(start == s.startMs && end == s.endMs ? s : s.copyWith(startMs: start, endMs: end));
    cursor = end;
  }
  return out;
}

/// Free space `[lo, hi]` around segment [index] bounded by its neighbours (segments sorted, not overlapping).
({int lo, int hi}) speedSegmentBounds(List<SpeedSegment> segments, int index, int lengthMs) {
  final self = segments[index];
  var lo = 0, hi = lengthMs;
  for (final (i, s) in segments.indexed) {
    if (i == index) continue;
    if (s.endMs <= self.startMs && s.endMs > lo) lo = s.endMs;
    if (s.startMs >= self.endMs && s.startMs < hi) hi = s.startMs;
  }
  return (lo: lo, hi: hi);
}

/// Applies a drag of [deltaMs] to a segment, clamped to the free space `[lo, hi]` so it never crosses a neighbour.
({int start, int end}) dragSpeedRange({
  required int baseStart,
  required int baseEnd,
  required int deltaMs,
  required SpeedDragKind kind,
  required int lo,
  required int hi,
  int minMs = speedMinSegmentMs,
}) {
  final min = minMs < hi - lo ? minMs : hi - lo;
  switch (kind) {
    case SpeedDragKind.move:
      final len = baseEnd - baseStart;
      final start = (baseStart + deltaMs).clamp(lo, hi - len).toInt();
      return (start: start, end: start + len);
    case SpeedDragKind.start:
      return (start: (baseStart + deltaMs).clamp(lo, baseEnd - min).toInt(), end: baseEnd);
    case SpeedDragKind.end:
      return (start: baseStart, end: (baseEnd + deltaMs).clamp(baseStart + min, hi).toInt());
  }
}

/// Range for a new segment starting near [atMs]: it fits in a free gap (never overlaps), is about
/// [preferredMs] long and at least [minMs]. Null when no gap is large enough.
({int start, int end})? freeSpeedRange(
  List<SpeedSegment> segments, {
  required int atMs,
  required int lengthMs,
  int preferredMs = 2000,
  int minMs = speedMinSegmentMs,
}) {
  final sorted = normalizeSpeedSegments(segments, lengthMs: lengthMs);
  final gaps = <(int, int)>[];
  var cursor = 0;
  for (final s in sorted) {
    if (s.startMs - cursor >= minMs) gaps.add((cursor, s.startMs));
    cursor = s.endMs;
  }
  if (lengthMs - cursor >= minMs) gaps.add((cursor, lengthMs));
  if (gaps.isEmpty) return null;
  (int, int)? gap = gaps.where((g) => atMs >= g.$1 && g.$2 - atMs >= minMs).firstOrNull;
  gap ??= gaps.where((g) => g.$1 >= atMs).firstOrNull ?? gaps.last;
  final start = (atMs.clamp(gap.$1, gap.$2 - minMs)).toInt();
  final end = (start + preferredMs).clamp(start + minMs, gap.$2).toInt();
  return (start: start, end: end);
}

/// A stretch of the (trimmed) clip played at [rate]. Times are relative to the trimmed clip.
class SpeedSegment {
  const SpeedSegment({required this.startMs, required this.endMs, required this.rate});

  final int startMs;
  final int endMs;
  final double rate;

  SpeedSegment copyWith({int? startMs, int? endMs, double? rate}) =>
      SpeedSegment(startMs: startMs ?? this.startMs, endMs: endMs ?? this.endMs, rate: rate ?? this.rate);

  bool covers(int ms) => ms >= startMs && ms < endMs;

  Map<String, Object> toJson() => {'startMs': startMs, 'endMs': endMs, 'rate': rate};

  static SpeedSegment? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final start = raw['startMs'], end = raw['endMs'], rate = raw['rate'];
    if (start is! num || end is! num || rate is! num || end <= start) return null;
    return SpeedSegment(startMs: start.toInt(), endMs: end.toInt(), rate: rate.toDouble().clamp(0.1, 4).toDouble());
  }
}

/// The picture stops at [atMs] for [holdMs] (relative to the trimmed clip).
class FreezePoint {
  const FreezePoint({required this.atMs, required this.holdMs});

  final int atMs;
  final int holdMs;

  FreezePoint copyWith({int? atMs, int? holdMs}) =>
      FreezePoint(atMs: atMs ?? this.atMs, holdMs: holdMs ?? this.holdMs);

  Map<String, Object> toJson() => {'atMs': atMs, 'holdMs': holdMs};

  static FreezePoint? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final at = raw['atMs'], hold = raw['holdMs'];
    if (at is! num || hold is! num || hold <= 0) return null;
    return FreezePoint(atMs: at.toInt(), holdMs: hold.toInt());
  }
}

/// Timeline analysis of a clip (speed changes, freezes), stored in a versioned JSON
/// sidecar beside the clip. All times are relative to the trimmed clip. The editor previews it and
/// the native `trimAnnotate` export bakes speed and freezes into the saved MP4.
class ClipAnalysis {
  const ClipAnalysis({
    this.speedSegments = const [],
    this.freezePoints = const [],
    this.zoomRegions = const [],
    this.droppedSpeedSegments = 0,
  });

  final List<SpeedSegment> speedSegments;
  final List<FreezePoint> freezePoints;

  /// Speed segments discarded by normalisation when reading a sidecar (overlaps from older files). Not serialised.
  final int droppedSpeedSegments;

  /// Tactical zooms on the trimmed-clip axis (before speed). Stored as the optional `zooms` key, so
  /// sidecars written before zooms existed read as "no zooms" and older readers ignore the key.
  final List<ZoomRegion> zoomRegions;

  bool get isEmpty => speedSegments.isEmpty && freezePoints.isEmpty && zoomRegions.isEmpty;

  ClipAnalysis copyWith({
    List<SpeedSegment>? speedSegments,
    List<FreezePoint>? freezePoints,
    List<ZoomRegion>? zoomRegions,
  }) =>
      ClipAnalysis(
        speedSegments: speedSegments ?? this.speedSegments,
        freezePoints: freezePoints ?? this.freezePoints,
        zoomRegions: zoomRegions ?? this.zoomRegions,
      );

  Map<String, Object> toJson() => {
        'schemaVersion': clipAnalysisSchemaVersion,
        'speedSegments': [for (final s in speedSegments) s.toJson()],
        'freezePoints': [for (final f in freezePoints) f.toJson()],
        if (zoomRegions.isNotEmpty) 'zooms': [for (final z in zoomRegions) z.toJson()],
      };

  /// Tolerant reader: legacy files may still hold a `notes` list, which is ignored. Unknown or damaged entries are skipped, never thrown.
  static ClipAnalysis fromJson(Object? raw) {
    if (raw is! Map) return const ClipAnalysis();
    List<T> read<T>(String key, T? Function(Object?) parse) {
      final list = raw[key];
      if (list is! List) return <T>[];
      return [
        for (final item in list)
          if (parse(item) case final T value) value,
      ];
    }

    final rawSpeed = read('speedSegments', SpeedSegment.fromJson);
    final speed = normalizeSpeedSegments(rawSpeed);
    return ClipAnalysis(
      speedSegments: speed,
      droppedSpeedSegments: rawSpeed.length - speed.length,
      freezePoints: read('freezePoints', FreezePoint.fromJson),
      zoomRegions: normalizeZoomRegions([
        for (final (i, item) in (raw['zooms'] is List ? raw['zooms'] as List : const []).indexed)
          if (ZoomRegion.fromJson(item, index: i) case final ZoomRegion zoom) zoom,
      ]),
    );
  }
}

/// Platform facade for the analysis sidecar (`<clip>.analysis.json`). Browser builds use a no-op.
abstract final class ClipAnalysisStore {
  static String sidecarPath(String clipPath) => '$clipPath.analysis.json';

  static Future<ClipAnalysis> load(String clipPath) async =>
      ClipAnalysis.fromJson(await platform.ClipAnalysisStorePlatform.read(sidecarPath(clipPath)));

  /// Saves [analysis]; an empty analysis removes the sidecar.
  static Future<void> save(String clipPath, ClipAnalysis analysis) => analysis.isEmpty
      ? platform.ClipAnalysisStorePlatform.remove(sidecarPath(clipPath))
      : platform.ClipAnalysisStorePlatform.write(sidecarPath(clipPath), analysis.toJson());

  static Future<void> delete(String clipPath) => platform.ClipAnalysisStorePlatform.remove(sidecarPath(clipPath));
}
