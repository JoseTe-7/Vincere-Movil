import 'dart:math' as math;
import 'dart:ui';

/// Tools of the telestrator. Shapes are built from plain polylines, so the native exporters (which
/// only know coloured polylines) burn them into the video without any change on their side.
///
/// Arrow variants (straight, curved, dashed) are an [ArrowStyle] option of [arrow]. [zone] and
/// [spotlight] are editable objects (and [eraser] removes elements, it draws nothing);
/// zones and spotlights are editable objects (see `TelestratorController`); their polylines are an export
/// approximation generated on demand.
enum TelestratorTool { pen, arrow, zone, spotlight, court, text, eraser }

enum ArrowStyle { straight, curved, dashed }

enum CourtKind {
  full('Pista completa'),
  half('Media pista'),
  grid('Cuadrícula');

  const CourtKind(this.label);

  final String label;
}

/// Real size of a handball court in metres.
const courtLengthM = 40.0;
const courtWidthM = 20.0;

/// Options shared by the shape generators.
class ShapeOptions {
  const ShapeOptions({
    this.curveSign = 1,
    this.court = CourtKind.full,
    this.arrowStyle = ArrowStyle.straight,
    this.headScale = 1,
  });

  /// Side the curved arrow bends to (+1 / -1).
  final int curveSign;
  final CourtKind court;
  final ArrowStyle arrowStyle;

  /// Arrow head size relative to its default; follows the stroke thickness.
  final double headScale;
}

/// Polylines of a shape, as fractions of the frame: [outline] in the chosen colour and [fill]
/// (hatching) in a see-through version of it.
class ShapeResult {
  const ShapeResult({this.outline = const [], this.fill = const []});

  final List<List<Offset>> outline;
  final List<List<Offset>> fill;

  bool get isEmpty => outline.isEmpty && fill.isEmpty;
}

/// Frame fractions <-> "unit" space where both axes share one scale (the frame width), so circles
/// stay round on any aspect ratio.
class _Space {
  const _Space(this.aspect);

  final double aspect;

  Offset unit(Offset p) => Offset(p.dx, p.dy / aspect);
  Offset frac(Offset u) => Offset(u.dx.clamp(0.0, 1.0).toDouble(), (u.dy * aspect).clamp(0.0, 1.0).toDouble());
  List<Offset> fracAll(Iterable<Offset> us) => [for (final u in us) frac(u)];
}

/// Builds the shape [tool] draws when dragging from [a] to [b] (both frame fractions) on a frame
/// whose width / height is [aspect]. [TelestratorTool.pen] and [TelestratorTool.spotlight] are not
/// drag shapes and return an empty result; [TelestratorTool.zone] returns its rectangle preview.
ShapeResult buildShape(TelestratorTool tool, Offset a, Offset b, double aspect, [ShapeOptions options = const ShapeOptions()]) {
  final s = _Space(aspect <= 0 ? 16 / 9 : aspect);
  final ua = s.unit(a);
  final ub = s.unit(b);
  final length = (ub - ua).distance;
  if (tool != TelestratorTool.pen && length < 0.004) return const ShapeResult();
  switch (tool) {
    case TelestratorTool.pen:
    case TelestratorTool.spotlight:
    case TelestratorTool.eraser:
    case TelestratorTool.text:
      return const ShapeResult();
    case TelestratorTool.arrow:
      final curve = options.arrowStyle == ArrowStyle.curved ? 0.28 * options.curveSign : 0.0;
      final dashed = options.arrowStyle == ArrowStyle.dashed;
      return ShapeResult(outline: [for (final l in _arrow(ua, ub, curve, dashed, options.headScale)) s.fracAll(l)]);
    case TelestratorTool.zone:
      final rect = Rect.fromPoints(ua, ub);
      final poly = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft, rect.topLeft];
      return ShapeResult(outline: [s.fracAll(poly)], fill: [for (final l in _hatch(poly)) s.fracAll(l)]);
    case TelestratorTool.court:
      return _court(a, b, options.court);
  }
}

// region Arrows

List<List<Offset>> _arrow(Offset a, Offset b, double curve, bool dashed, double headScale) {
  final len = (b - a).distance;
  final dir = (b - a) / len;
  final normal = Offset(-dir.dy, dir.dx);
  final List<Offset> shaft;
  if (curve == 0) {
    shaft = [a, b];
  } else {
    final control = (a + b) / 2 + normal * (len * curve);
    shaft = [
      for (var i = 0; i <= 24; i++) _quad(a, control, b, i / 24),
    ];
  }
  // Direction of the tip: along the last segment of the shaft.
  final prev = shaft[shaft.length - 2];
  final tipDir = (b - prev) / (b - prev).distance;
  final head = (len * 0.2).clamp(0.022, 0.06).toDouble() * headScale.clamp(0.5, 2.5);
  Offset wing(double angle) {
    final c = math.cos(angle), sn = math.sin(angle);
    final back = Offset(-tipDir.dx, -tipDir.dy);
    return b + Offset(back.dx * c - back.dy * sn, back.dx * sn + back.dy * c) * head;
  }

  final wings = [wing(0.5), b, wing(-0.5)];
  if (!dashed) return [[...shaft, ...wings]];
  return [..._dash(shaft, 0.026, 0.016), wings];
}

Offset _quad(Offset a, Offset c, Offset b, double t) {
  final u = 1 - t;
  return a * (u * u) + c * (2 * u * t) + b * (t * t);
}

/// Splits a polyline into dashes of [dash] followed by gaps of [gap] (unit space).
List<List<Offset>> _dash(List<Offset> line, double dash, double gap) {
  final out = <List<Offset>>[];
  var drawing = true;
  var left = dash;
  var current = <Offset>[line.first];
  for (var i = 1; i < line.length; i++) {
    var from = line[i - 1];
    final to = line[i];
    var remaining = (to - from).distance;
    if (remaining == 0) continue;
    final dir = (to - from) / remaining;
    while (remaining > 0) {
      final step = math.min(left, remaining);
      from = from + dir * step;
      remaining -= step;
      left -= step;
      if (drawing) current.add(from);
      if (left <= 1e-9) {
        if (drawing) {
          out.add(current);
          current = [];
        } else {
          current = [from];
        }
        drawing = !drawing;
        left = drawing ? dash : gap;
      }
    }
  }
  if (drawing && current.length > 1) out.add(current);
  return out;
}

// endregion

// region Zones

/// Diagonal hatching inside a closed polygon, as separate segments.
List<List<Offset>> _hatch(List<Offset> polygon, {double spacing = 0.014, double angle = math.pi / 4}) {
  final cs = math.cos(-angle), sn = math.sin(-angle);
  Offset rot(Offset p) => Offset(p.dx * cs - p.dy * sn, p.dx * sn + p.dy * cs);
  final ci = math.cos(angle), si = math.sin(angle);
  Offset back(Offset p) => Offset(p.dx * ci - p.dy * si, p.dx * si + p.dy * ci);
  final poly = [for (final p in polygon) rot(p)];
  var minY = double.infinity, maxY = -double.infinity;
  for (final p in poly) {
    minY = math.min(minY, p.dy);
    maxY = math.max(maxY, p.dy);
  }
  final out = <List<Offset>>[];
  for (var y = minY + spacing / 2; y < maxY; y += spacing) {
    final xs = <double>[];
    for (var i = 0; i < poly.length - 1; i++) {
      final p = poly[i], q = poly[i + 1];
      if ((p.dy <= y && q.dy > y) || (q.dy <= y && p.dy > y)) {
        xs.add(p.dx + (y - p.dy) / (q.dy - p.dy) * (q.dx - p.dx));
      }
    }
    xs.sort();
    for (var i = 0; i + 1 < xs.length; i += 2) {
      out.add([back(Offset(xs[i], y)), back(Offset(xs[i + 1], y))]);
    }
  }
  return out;
}

/// Export approximation of an editable zone: closed outline plus diagonal hatching, all in frame
/// fractions. [vertices] are frame fractions (open ring, at least 3).
ShapeResult zonePolylines(List<Offset> vertices, double aspect) {
  if (vertices.length < 3) return const ShapeResult();
  final s = _Space(aspect <= 0 ? 16 / 9 : aspect);
  final ring = [for (final v in vertices) s.unit(v)];
  final closed = [...ring, ring.first];
  return ShapeResult(
    outline: [s.fracAll(closed)],
    fill: [for (final l in _hatch(closed)) s.fracAll(l)],
  );
}

// endregion

// region Spotlight

/// Geometry of the overhead spotlight: a cone from the top edge of the frame down to an ellipse
/// on the floor under the player. Everything in frame fractions.
class SpotlightGeometry {
  SpotlightGeometry(this.center, this.radius, double aspect)
      : aspect = aspect <= 0 ? 16 / 9 : aspect;

  /// Foot position (centre of the floor halo).
  final Offset center;

  /// Halo radius as a fraction of the frame width.
  final double radius;
  final double aspect;

  /// The floor ellipse is flattened to read as a circle seen in perspective.
  static const flatten = 0.34;

  double get radiusX => radius;
  double get radiusY => radius * flatten * aspect;

  Offset haloPoint(double angle, [double scale = 1]) => Offset(
        center.dx + math.cos(angle) * radiusX * scale,
        center.dy + math.sin(angle) * radiusY * scale,
      );

  List<Offset> halo([double scale = 1, int steps = 40]) =>
      [for (var i = 0; i <= steps; i++) _clamp(haloPoint(i / steps * 2 * math.pi, scale))];

  double get topHalfWidth => radius * 0.38;
  Offset get topLeft => _clamp(Offset(center.dx - topHalfWidth, 0));
  Offset get topRight => _clamp(Offset(center.dx + topHalfWidth, 0));
  Offset get floorLeft => _clamp(Offset(center.dx - radiusX, center.dy));
  Offset get floorRight => _clamp(Offset(center.dx + radiusX, center.dy));

  /// Hit test (frame fractions): inside the halo or the beam.
  bool contains(Offset p) {
    final dx = (p.dx - center.dx) / radiusX;
    final dy = (p.dy - center.dy) / (radiusY == 0 ? 1 : radiusY);
    if (dx * dx + dy * dy <= 1) return true;
    if (p.dy > center.dy || p.dy < 0) return false;
    final t = center.dy <= 0 ? 1.0 : p.dy / center.dy;
    final half = topHalfWidth + (radiusX - topHalfWidth) * t;
    return (p.dx - center.dx).abs() <= half;
  }

  Offset _clamp(Offset p) => Offset(p.dx.clamp(0.0, 1.0).toDouble(), p.dy.clamp(0.0, 1.0).toDouble());

  /// Export approximation in polylines: halo contour, the two beam edges and rays as hatching.
  ShapeResult polylines() {
    final rays = <List<Offset>>[];
    const count = 5;
    for (var i = 0; i < count; i++) {
      final t = i / (count - 1);
      final top = Offset.lerp(topLeft, topRight, t)!;
      final angle = math.pi + t * math.pi; // upper half of the halo, left to right
      rays.add([top, _clamp(haloPoint(angle, 0.9))]);
    }
    return ShapeResult(
      outline: [
        halo(),
        [topLeft, floorLeft],
        [topRight, floorRight],
      ],
      fill: [...rays, halo(0.6)],
    );
  }
}

// endregion

// region Court

ShapeResult _court(Offset a, Offset b, CourtKind kind) {
  final rect = Rect.fromPoints(a, b);
  if (rect.width < 0.02 || rect.height < 0.02) return const ShapeResult();
  final lengthM = kind == CourtKind.full ? courtLengthM : courtLengthM / 2;

  Offset at(double mx, double my) => Offset(
        rect.left + mx / lengthM * rect.width,
        rect.top + my / courtWidthM * rect.height,
      );

  if (kind == CourtKind.grid) {
    const cols = 8, rows = 4;
    return ShapeResult(outline: [
      for (var i = 0; i <= cols; i++) [Offset(rect.left + rect.width * i / cols, rect.top), Offset(rect.left + rect.width * i / cols, rect.bottom)],
      for (var j = 0; j <= rows; j++) [Offset(rect.left, rect.top + rect.height * j / rows), Offset(rect.right, rect.top + rect.height * j / rows)],
    ]);
  }

  // Lines of one goal, in court metres measured from its goal line (x) and the touchline (y).
  List<List<Offset>> goalSide(bool mirrored) {
    Offset p(double x, double y) => at(mirrored ? lengthM - x : x, y.clamp(0.0, courtWidthM).toDouble());
    List<Offset> zone(double r) => [
          for (var i = 0; i <= 12; i++) p(r * math.cos((90 - i * 90 / 12) * math.pi / 180), 8.5 - r * math.sin((90 - i * 90 / 12) * math.pi / 180)),
          for (var i = 0; i <= 12; i++) p(r * math.cos(i * 90 / 12 * math.pi / 180), 11.5 + r * math.sin(i * 90 / 12 * math.pi / 180)),
        ];
    // Goal-area line: arcs around both posts joined by a straight stretch.
    final sixLine = zone(6);
    final nine = zone(9);
    return [
      [p(-0.4, 8.5), p(-0.4, 11.5)], // the goal
      sixLine,
      for (final d in _dashFrac(nine)) d,
      [p(7, 10 - 0.15), p(7, 10 + 0.15)], // 7 m penalty mark
    ];
  }

  return ShapeResult(outline: [
    [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft, rect.topLeft],
    if (kind == CourtKind.full) [at(lengthM / 2, 0), at(lengthM / 2, courtWidthM)],
    ...goalSide(false),
    if (kind == CourtKind.full) ...goalSide(true),
  ]);
}

/// Dashes in fraction space (the court is already a distorted fit, so dashes follow the screen).
List<List<Offset>> _dashFrac(List<Offset> line) => _dash(line, 0.02, 0.014);

// endregion
