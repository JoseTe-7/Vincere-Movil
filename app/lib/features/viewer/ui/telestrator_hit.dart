import 'dart:math' as math;
import 'dart:ui';

/// Touch tolerance (logical px) used by the eraser and by selection of drawn elements.
const telestratorHitTolerance = 20.0;

/// Distance in px from [p] to the segment [a]-[b].
double distanceToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (len2 == 0) return (p - a).distance;
  final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0).toDouble();
  return (p - (a + ab * t)).distance;
}

/// Distance in px from [p] to a polyline given in frame fractions, scaled by [size].
double distanceToPolyline(Offset p, List<Offset> fractions, Size size, {Offset shift = Offset.zero}) {
  if (fractions.isEmpty) return double.infinity;
  Offset px(Offset f) => Offset((f.dx + shift.dx) * size.width, (f.dy + shift.dy) * size.height);
  if (fractions.length == 1) return (p - px(fractions.single)).distance;
  var best = double.infinity;
  for (var i = 1; i < fractions.length; i++) {
    best = math.min(best, distanceToSegment(p, px(fractions[i - 1]), px(fractions[i])));
  }
  return best;
}

/// Even-odd point-in-polygon test; everything in the same space.
bool pointInPolygon(Offset p, List<Offset> polygon) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i], b = polygon[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) && p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// Distance in px from [p] to the closed outline of a polygon given in frame fractions.
double distanceToPolygonEdge(Offset p, List<Offset> fractions, Size size, {Offset shift = Offset.zero}) {
  if (fractions.length < 2) return double.infinity;
  return distanceToPolyline(p, [...fractions, fractions.first], size, shift: shift);
}
