import 'dart:math' as math;
import 'dart:ui';

/// Tools of the advanced telestrator. Everything except [pen] is built from plain polylines, so
/// the native exporters (which only know coloured polylines) burn the shapes into the video
/// without any change on their side.
enum TelestratorTool {
  pen('Lápiz'),
  arrow('Flecha'),
  curvedArrow('Flecha curva'),
  dashedArrow('Flecha discontinua'),
  zone('Zona sombreada'),
  area6('Área 6 m'),
  line9('Línea 9 m'),
  spotlight('Foco'),
  court('Pista / cuadrícula'),
  measure('Medir');

  const TelestratorTool(this.label);

  final String label;
}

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
  const ShapeOptions({this.curveSign = 1, this.metersAcross = 20, this.court = CourtKind.full});

  /// Side the curved arrow bends to (+1 / -1).
  final int curveSign;

  /// How many metres the full width of the video frame covers (calibration for 6 m, 9 m and the
  /// measuring line).
  final double metersAcross;
  final CourtKind court;
}

/// Polylines of a shape, as fractions of the frame: [outline] in the chosen colour and [fill]
/// (hatching) in a see-through version of it; [label] is the text already drawn into the lines.
class ShapeResult {
  const ShapeResult({this.outline = const [], this.fill = const [], this.label});

  final List<List<Offset>> outline;
  final List<List<Offset>> fill;
  final String? label;

  bool get isEmpty => outline.isEmpty && fill.isEmpty;
}

/// Frame fractions ↔ "unit" space where both axes share one scale (the frame width), so circles
/// stay round and distances are real on any aspect ratio.
class _Space {
  const _Space(this.aspect);

  final double aspect;

  Offset unit(Offset p) => Offset(p.dx, p.dy / aspect);
  Offset frac(Offset u) => Offset(u.dx.clamp(0.0, 1.0).toDouble(), (u.dy * aspect).clamp(0.0, 1.0).toDouble());
  List<Offset> fracAll(Iterable<Offset> us) => [for (final u in us) frac(u)];
}

/// Builds the shape [tool] draws when dragging from [a] to [b] (both frame fractions) on a frame
/// whose width / height is [aspect]. [pen] is not a shape: it returns an empty result.
ShapeResult buildShape(TelestratorTool tool, Offset a, Offset b, double aspect, [ShapeOptions options = const ShapeOptions()]) {
  final s = _Space(aspect <= 0 ? 16 / 9 : aspect);
  final ua = s.unit(a);
  final ub = s.unit(b);
  final length = (ub - ua).distance;
  if (tool != TelestratorTool.pen && length < 0.004) return const ShapeResult();
  switch (tool) {
    case TelestratorTool.pen:
      return const ShapeResult();
    case TelestratorTool.arrow:
      return ShapeResult(outline: [for (final l in _arrow(ua, ub, 0, false)) s.fracAll(l)]);
    case TelestratorTool.curvedArrow:
      return ShapeResult(outline: [for (final l in _arrow(ua, ub, 0.28 * options.curveSign, false)) s.fracAll(l)]);
    case TelestratorTool.dashedArrow:
      return ShapeResult(outline: [for (final l in _arrow(ua, ub, 0, true)) s.fracAll(l)]);
    case TelestratorTool.zone:
      final rect = Rect.fromPoints(ua, ub);
      final poly = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft, rect.topLeft];
      return ShapeResult(outline: [s.fracAll(poly)], fill: [for (final l in _hatch(poly)) s.fracAll(l)]);
    case TelestratorTool.area6:
      final poly = _halfDisc(ua, ub, 6 / options.metersAcross);
      return ShapeResult(outline: [s.fracAll(poly)], fill: [for (final l in _hatch(poly)) s.fracAll(l)]);
    case TelestratorTool.line9:
      final arc = _halfDisc(ua, ub, 9 / options.metersAcross);
      // Only the arc, dashed: the closing diameter is the goal line.
      return ShapeResult(outline: [for (final l in _dash(arc.take(arc.length - 1).toList(), 0.02, 0.012)) s.fracAll(l)]);
    case TelestratorTool.spotlight:
      return ShapeResult(outline: [
        s.fracAll(_circle(ua, length)),
        s.fracAll(_circle(ua, length * 0.78)),
      ]);
    case TelestratorTool.court:
      return _court(a, b, options.court);
    case TelestratorTool.measure:
      return _measure(s, ua, ub, options.metersAcross);
  }
}

// region Arrows

List<List<Offset>> _arrow(Offset a, Offset b, double curve, bool dashed) {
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
  final head = (len * 0.2).clamp(0.022, 0.06).toDouble();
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

// region Zones and rings

List<Offset> _circle(Offset c, double r) =>
    [for (var i = 0; i <= 48; i++) c + Offset(math.cos(i / 48 * 2 * math.pi), math.sin(i / 48 * 2 * math.pi)) * r];

/// Half disc centred on [c], opening towards [towards], closed by its diameter (the goal line).
List<Offset> _halfDisc(Offset c, Offset towards, double radius) {
  final base = math.atan2(towards.dy - c.dy, towards.dx - c.dx);
  final pts = [
    for (var i = 0; i <= 32; i++)
      c + Offset(math.cos(base - math.pi / 2 + i / 32 * math.pi), math.sin(base - math.pi / 2 + i / 32 * math.pi)) * radius,
  ];
  return [...pts, pts.first];
}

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

// region Measuring

ShapeResult _measure(_Space s, Offset ua, Offset ub, double metersAcross) {
  final d = ub - ua;
  final len = d.distance;
  final meters = len * metersAcross;
  final angle = math.atan2(d.dy.abs(), d.dx.abs()) * 180 / math.pi;
  final label = '${meters.toStringAsFixed(1)}m ${angle.round()}°';
  final dir = d / len;
  final normal = Offset(-dir.dy, dir.dx);
  const tick = 0.012;
  final mid = (ua + ub) / 2 + normal * 0.03;
  return ShapeResult(
    outline: [
      s.fracAll([ua, ub]),
      s.fracAll([ua - normal * tick, ua + normal * tick]),
      s.fracAll([ub - normal * tick, ub + normal * tick]),
      for (final g in glyphLines(label, mid, 0.032)) s.fracAll(g),
    ],
    label: label,
  );
}

// endregion

// region Seven-segment text

const _segments = <String, String>{
  '0': 'abcdef',
  '1': 'bc',
  '2': 'abged',
  '3': 'abgcd',
  '4': 'fgbc',
  '5': 'afgcd',
  '6': 'afgedc',
  '7': 'abc',
  '8': 'abcdefg',
  '9': 'abcdfg',
};

/// Polylines (unit space) spelling [text] centred on [center], [height] tall: digits as seven
/// segments, plus ".", "m", "°", "-" and spaces. Burned in as strokes, so a label survives export.
List<List<Offset>> glyphLines(String text, Offset center, double height) {
  const w = 0.55, advance = 0.85;
  final total = text.length * advance * height - (advance - w) * height;
  var x = center.dx - total / 2;
  final top = center.dy - height / 2;
  final out = <List<Offset>>[];
  Offset p(double gx, double gy) => Offset(x + gx * height, top + gy * height);
  for (final ch in text.split('')) {
    final segs = _segments[ch];
    if (segs != null) {
      final map = <String, List<Offset>>{
        'a': [p(0, 0), p(w, 0)],
        'b': [p(w, 0), p(w, .5)],
        'c': [p(w, .5), p(w, 1)],
        'd': [p(0, 1), p(w, 1)],
        'e': [p(0, .5), p(0, 1)],
        'f': [p(0, 0), p(0, .5)],
        'g': [p(0, .5), p(w, .5)],
      };
      for (final k in segs.split('')) {
        out.add(map[k]!);
      }
    } else if (ch == '.') {
      out.add([p(0.12, 1), p(0.12, 0.98)]);
    } else if (ch == 'm') {
      out.add([p(0, 1), p(0, .45), p(.1, .38), p(.2, .45), p(.2, 1)]);
      out.add([p(.2, .45), p(.3, .38), p(.4, .45), p(.4, 1)]);
    } else if (ch == '°') {
      out.add([p(0, 0), p(.3, 0), p(.3, .3), p(0, .3), p(0, 0)]);
    } else if (ch == '-') {
      out.add([p(0, .5), p(w, .5)]);
    }
    x += advance * height;
  }
  return out;
}

// endregion
