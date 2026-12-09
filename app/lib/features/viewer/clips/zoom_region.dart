/// Tactical zoom of the clip editor: a stretch of the trimmed clip shown through a crop rectangle
/// that eases in and out. Pure Dart (no Flutter, no I/O) so the editor, the sidecar and the tests
/// share the same rules, and the native exporters mirror [zoomRectAt] (see
/// `app/test/vectors/zoom_vectors.json`, checked by Dart, Kotlin and Swift).
library;

import 'dart:math' as math;

/// Default length of a new zoom region (ms).
const zoomDefaultMs = 3000;

/// Default ease in / out (ms).
const zoomDefaultEaseMs = 300;

/// Shortest zoom region the editor creates or drags to (ms).
const zoomMinRegionMs = 500;

/// Smallest side of a zoom rectangle (normalized): 0.2 = 5x.
const zoomMinSize = 0.2;

/// Crop rectangle in video fractions (top-left origin). The video aspect is locked, so `w == h`
/// (both are fractions of their own side); [x]/[y] is the top-left corner.
class ZoomRect {
  const ZoomRect(this.x, this.y, this.w, this.h);

  /// Square (aspect-locked) rectangle of side [size] whose centre is ([cx], [cy]), kept inside 0..1.
  factory ZoomRect.fromCenter(double cx, double cy, double size) {
    final s = size.clamp(zoomMinSize, 1.0).toDouble();
    return ZoomRect(
      (cx - s / 2).clamp(0.0, 1.0 - s).toDouble(),
      (cy - s / 2).clamp(0.0, 1.0 - s).toDouble(),
      s,
      s,
    );
  }

  static const full = ZoomRect(0, 0, 1, 1);

  final double x;
  final double y;
  final double w;
  final double h;

  double get cx => x + w / 2;
  double get cy => y + h / 2;

  /// Magnification (`1 / w`).
  double get factor => 1 / w;

  /// Same rectangle with the aspect locked (`w == h`, the larger side wins) and kept in the frame.
  ZoomRect locked() {
    final s = (w.isFinite && h.isFinite ? math.max(w, h) : 1.0).clamp(zoomMinSize, 1.0).toDouble();
    final nx = x.isFinite ? x : 0.0;
    final ny = y.isFinite ? y : 0.0;
    return ZoomRect(nx.clamp(0.0, 1.0 - s).toDouble(), ny.clamp(0.0, 1.0 - s).toDouble(), s, s);
  }

  /// Linear blend towards [other] (`t` 0..1).
  ZoomRect lerp(ZoomRect other, double t) => ZoomRect(
        x + (other.x - x) * t,
        y + (other.y - y) * t,
        w + (other.w - w) * t,
        h + (other.h - h) * t,
      );

  bool get isFull => x == 0 && y == 0 && w == 1 && h == 1;

  @override
  bool operator ==(Object other) => other is ZoomRect && other.x == x && other.y == y && other.w == w && other.h == h;

  @override
  int get hashCode => Object.hash(x, y, w, h);

  @override
  String toString() => 'ZoomRect($x, $y, $w, $h)';
}

/// Starting framings offered by the editor (the user fine-tunes them over the video). They are
/// aspect-locked squares aimed at the upper half of a wide court view.
abstract final class ZoomPresets {
  /// Around the 6 m area.
  static const zone6m = ZoomRect(0.25, 0.10, 0.5, 0.5);

  /// The wider 9 m free-throw area.
  static const zone9m = ZoomRect(0.15, 0.05, 0.7, 0.7);

  /// The goal and its surroundings.
  static const goal = ZoomRect(0.35, 0.05, 0.3, 0.3);

  /// Default framing of a new region: centred, 2x.
  static const center = ZoomRect(0.25, 0.25, 0.5, 0.5);
}

/// A zoom on the trimmed clip's axis (before speed changes), so it follows the picture whatever the
/// playback rate. Outside `[startMs, endMs)` the full frame is shown.
class ZoomRegion {
  const ZoomRegion({
    required this.id,
    required this.startMs,
    required this.endMs,
    required this.rect,
    this.easeInMs = zoomDefaultEaseMs,
    this.easeOutMs = zoomDefaultEaseMs,
  });

  final String id;
  final int startMs;
  final int endMs;
  final ZoomRect rect;
  final int easeInMs;
  final int easeOutMs;

  int get durationMs => endMs - startMs;

  bool covers(int ms) => ms >= startMs && ms < endMs;

  ZoomRegion copyWith({int? startMs, int? endMs, ZoomRect? rect, int? easeInMs, int? easeOutMs}) => ZoomRegion(
        id: id,
        startMs: startMs ?? this.startMs,
        endMs: endMs ?? this.endMs,
        rect: (rect ?? this.rect).locked(),
        easeInMs: easeInMs ?? this.easeInMs,
        easeOutMs: easeOutMs ?? this.easeOutMs,
      );

  /// Sidecar form (keeps the id).
  Map<String, Object> toJson() => {'id': id, ...toNative()};

  /// Method-channel form: `{startMs, endMs, x, y, w, h, easeInMs, easeOutMs}` on the trimmed axis.
  Map<String, Object> toNative() {
    // The exporters lock the aspect (w == h); sending the locked rect keeps preview and export equal.
    final locked = rect.locked();
    return {
        'startMs': startMs,
        'endMs': endMs,
        'x': locked.x,
        'y': locked.y,
        'w': locked.w,
        'h': locked.h,
        'easeInMs': easeInMs,
        'easeOutMs': easeOutMs,
    };
  }

  /// Tolerant reader: damaged entries return null; the rect is clamped and aspect-locked; the ease
  /// defaults when absent.
  static ZoomRegion? fromJson(Object? raw, {int index = 0}) {
    if (raw is! Map) return null;
    final start = raw['startMs'], end = raw['endMs'];
    final x = raw['x'], y = raw['y'], w = raw['w'], h = raw['h'];
    if (start is! num || end is! num || x is! num || y is! num || w is! num || h is! num) return null;
    if (!start.isFinite || !end.isFinite || end <= start) return null;
    int ease(Object? v) => v is num && v.isFinite ? v.toInt().clamp(0, 5000) : zoomDefaultEaseMs;
    final id = raw['id'];
    return ZoomRegion(
      id: id is String && id.isNotEmpty ? id : 'zoom-$index',
      startMs: start.toInt(),
      endMs: end.toInt(),
      rect: ZoomRect(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()).locked(),
      easeInMs: ease(raw['easeInMs']),
      easeOutMs: ease(raw['easeOutMs']),
    );
  }
}

/// Sorts [regions] and removes overlaps like `normalizeSpeedSegments`: each starts no earlier than the
/// end of the previous one, and is dropped when nothing is left or it falls outside `[0, lengthMs]`.
List<ZoomRegion> normalizeZoomRegions(List<ZoomRegion> regions, {int? lengthMs}) {
  final sorted = [...regions]..sort((a, b) {
      final c = a.startMs.compareTo(b.startMs);
      return c != 0 ? c : a.endMs.compareTo(b.endMs);
    });
  final out = <ZoomRegion>[];
  var cursor = 0;
  for (final r in sorted) {
    final start = r.startMs < cursor ? cursor : r.startMs;
    var end = r.endMs;
    if (lengthMs != null && end > lengthMs) end = lengthMs;
    if (end <= start) continue;
    out.add(start == r.startMs && end == r.endMs ? r : r.copyWith(startMs: start, endMs: end));
    cursor = end;
  }
  return out;
}

/// Free space `[lo, hi]` around region [index] bounded by its neighbours.
({int lo, int hi}) zoomRegionBounds(List<ZoomRegion> regions, int index, int lengthMs) {
  final self = regions[index];
  var lo = 0, hi = lengthMs;
  for (final (i, r) in regions.indexed) {
    if (i == index) continue;
    if (r.endMs <= self.startMs && r.endMs > lo) lo = r.endMs;
    if (r.startMs >= self.endMs && r.startMs < hi) hi = r.startMs;
  }
  return (lo: lo, hi: hi);
}

/// Range for a new region near [atMs]: it fits in a free gap (never overlaps), is about
/// [preferredMs] long and at least [minMs]. Null when no gap is large enough.
({int start, int end})? freeZoomRange(
  List<ZoomRegion> regions, {
  required int atMs,
  required int lengthMs,
  int preferredMs = zoomDefaultMs,
  int minMs = zoomMinRegionMs,
}) {
  final sorted = normalizeZoomRegions(regions, lengthMs: lengthMs);
  final gaps = <(int, int)>[];
  var cursor = 0;
  for (final r in sorted) {
    if (r.startMs - cursor >= minMs) gaps.add((cursor, r.startMs));
    cursor = r.endMs;
  }
  if (lengthMs - cursor >= minMs) gaps.add((cursor, lengthMs));
  if (gaps.isEmpty) return null;
  (int, int)? gap = gaps.where((g) => atMs >= g.$1 && g.$2 - atMs >= minMs).firstOrNull;
  gap ??= gaps.where((g) => g.$1 >= atMs).firstOrNull ?? gaps.last;
  final start = atMs.clamp(gap.$1, gap.$2 - minMs).toInt();
  final end = (start + preferredMs).clamp(start + minMs, gap.$2).toInt();
  return (start: start, end: end);
}

/// Moves the rectangle by ([dx], [dy]) and rescales it by [scale] around its centre, keeping the
/// aspect locked and the rectangle inside the frame.
ZoomRect adjustZoomRect(ZoomRect base, {double dx = 0, double dy = 0, double scale = 1}) {
  final size = (base.w / (scale <= 0 ? 1 : scale)).clamp(zoomMinSize, 1.0).toDouble();
  return ZoomRect.fromCenter(base.cx + dx, base.cy + dy, size);
}

/// The optional `zooms` key of the export calls (`trimAnnotate`), on the trimmed axis before speed.
/// Native readers must tolerate its absence.
List<Map<String, Object>> nativeZoomsPayload(List<ZoomRegion> regions) => [
      for (final r in normalizeZoomRegions(regions)) r.toNative(),
    ];

double _smoothstep(double u) => u * u * (3 - 2 * u);

/// Rectangle shown at [ms] of the trimmed clip: the full frame outside a region, easing (smoothstep)
/// into the region's rectangle over `easeInMs`, holding it, and easing back over `easeOutMs`. When
/// both eases do not fit they shrink proportionally. NATIVE CONTRACT: Kotlin and Swift mirror this.
ZoomRect zoomRectAt(List<ZoomRegion> regions, num ms) {
  for (final r in regions) {
    if (ms < r.startMs || ms >= r.endMs) continue;
    final duration = (r.endMs - r.startMs).toDouble();
    var ein = r.easeInMs.clamp(0, 1 << 30).toDouble();
    var eout = r.easeOutMs.clamp(0, 1 << 30).toDouble();
    if (ein + eout > duration) {
      final k = duration / (ein + eout);
      ein *= k;
      eout *= k;
    }
    var u = 1.0;
    if (ein > 0 && ms < r.startMs + ein) {
      u = (ms - r.startMs) / ein;
    } else if (eout > 0 && ms >= r.endMs - eout) {
      u = 1 - (ms - (r.endMs - eout)) / eout;
    }
    return ZoomRect.full.lerp(r.rect, _smoothstep(u.clamp(0.0, 1.0).toDouble()));
  }
  return ZoomRect.full;
}
