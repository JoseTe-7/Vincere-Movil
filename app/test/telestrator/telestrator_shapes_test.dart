import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_shapes.dart';

const _a16x9 = 16 / 9;

bool _inFrame(ShapeResult r) => [...r.outline, ...r.fill]
    .every((l) => l.every((p) => p.dx >= 0 && p.dx <= 1 && p.dy >= 0 && p.dy <= 1));

void main() {
  test('every tool yields in-frame polylines', () {
    for (final tool in TelestratorTool.values.where((t) => t != TelestratorTool.pen)) {
      final r = buildShape(tool, const Offset(.2, .3), const Offset(.6, .6), _a16x9);
      expect(r.isEmpty, isFalse, reason: tool.name);
      expect(_inFrame(r), isTrue, reason: tool.name);
      for (final l in [...r.outline, ...r.fill]) {
        expect(l.length, greaterThanOrEqualTo(2), reason: tool.name);
      }
    }
  });

  test('a tap without drag draws nothing', () {
    expect(buildShape(TelestratorTool.arrow, const Offset(.5, .5), const Offset(.5, .5), _a16x9).isEmpty, isTrue);
  });

  test('straight arrow: one polyline ending at the target with a head', () {
    final r = buildShape(TelestratorTool.arrow, const Offset(.1, .5), const Offset(.6, .5), _a16x9);
    expect(r.outline.length, 1);
    final line = r.outline.single;
    expect((line.first - const Offset(.1, .5)).distance, lessThan(1e-9));
    expect((line[1] - const Offset(.6, .5)).distance, lessThan(1e-9));
    expect(line.length, 5); // start, tip, wing, tip, wing
    // Wings sit behind the tip.
    expect(line[2].dx, lessThan(.6));
    expect(line[4].dx, lessThan(.6));
  });

  test('curved arrow bends away from the chord, on the chosen side', () {
    final up = buildShape(TelestratorTool.curvedArrow, const Offset(.1, .5), const Offset(.7, .5), _a16x9,
        const ShapeOptions(curveSign: 1));
    final down = buildShape(TelestratorTool.curvedArrow, const Offset(.1, .5), const Offset(.7, .5), _a16x9,
        const ShapeOptions(curveSign: -1));
    double extreme(ShapeResult r) => r.outline.single.map((p) => p.dy - .5).reduce((a, b) => a.abs() > b.abs() ? a : b);
    expect(extreme(up).abs(), greaterThan(0.03));
    expect(extreme(up) * extreme(down), lessThan(0));
    expect(up.outline.single.length, greaterThan(20));
  });

  test('dashed arrow is made of several separate dashes plus the head', () {
    final r = buildShape(TelestratorTool.dashedArrow, const Offset(.1, .5), const Offset(.8, .5), _a16x9);
    expect(r.outline.length, greaterThan(5));
    expect(r.outline.last.length, 3); // the head
  });

  test('6 m zone: hatching stays inside the half disc and uses the calibrated radius', () {
    const options = ShapeOptions(metersAcross: 20);
    final r = buildShape(TelestratorTool.area6, const Offset(.1, .5), const Offset(.5, .5), _a16x9, options);
    expect(r.fill, isNotEmpty);
    // 6 m of 20 m across = 0.3 of the frame width from the goal centre.
    final radius = 0.3;
    for (final line in r.fill) {
      for (final p in line) {
        final dx = p.dx - .1;
        final dy = (p.dy - .5) / _a16x9; // unit space
        expect(math.sqrt(dx * dx + dy * dy), lessThanOrEqualTo(radius + 1e-6));
        expect(dx, greaterThanOrEqualTo(-1e-6)); // opens towards the drag
      }
    }
    final arcFarthest = r.outline.single.map((p) => p.dx).reduce(math.max);
    expect(arcFarthest, closeTo(.1 + radius, 0.01));
  });

  test('9 m line is dashed and further out than the 6 m one', () {
    final six = buildShape(TelestratorTool.area6, const Offset(.1, .5), const Offset(.5, .5), _a16x9);
    final nine = buildShape(TelestratorTool.line9, const Offset(.1, .5), const Offset(.5, .5), _a16x9);
    expect(nine.outline.length, greaterThan(3));
    final far9 = nine.outline.expand((l) => l).map((p) => p.dx).reduce(math.max);
    final far6 = six.outline.expand((l) => l).map((p) => p.dx).reduce(math.max);
    expect(far9, greaterThan(far6));
  });

  test('spotlight draws two concentric rings centred on the start', () {
    final r = buildShape(TelestratorTool.spotlight, const Offset(.5, .5), const Offset(.6, .5), _a16x9);
    expect(r.outline.length, 2);
    for (final ring in r.outline) {
      final cx = ring.map((p) => p.dx).reduce((a, b) => a + b) / ring.length;
      expect(cx, closeTo(.5, 0.01));
    }
    double width(List<Offset> l) => l.map((p) => p.dx).reduce(math.max) - l.map((p) => p.dx).reduce(math.min);
    expect(width(r.outline[1]), lessThan(width(r.outline[0])));
    // Round on screen: the vertical extent in pixels equals the horizontal one.
    double height(List<Offset> l) => l.map((p) => p.dy).reduce(math.max) - l.map((p) => p.dy).reduce(math.min);
    expect(height(r.outline[0]) / _a16x9, closeTo(width(r.outline[0]), 0.01));
  });

  test('court kinds: full has two goals, half one, grid is 8 x 4 cells', () {
    final full = buildShape(TelestratorTool.court, const Offset(.05, .1), const Offset(.95, .9), _a16x9,
        const ShapeOptions(court: CourtKind.full));
    final half = buildShape(TelestratorTool.court, const Offset(.05, .1), const Offset(.95, .9), _a16x9,
        const ShapeOptions(court: CourtKind.half));
    final grid = buildShape(TelestratorTool.court, const Offset(.05, .1), const Offset(.95, .9), _a16x9,
        const ShapeOptions(court: CourtKind.grid));
    expect(full.outline.length, greaterThan(half.outline.length));
    expect(grid.outline.length, 9 + 5);
    expect(_inFrame(full) && _inFrame(half) && _inFrame(grid), isTrue);
  });

  test('measuring: distance uses the calibrated width, angle is against the horizontal', () {
    final r = buildShape(TelestratorTool.measure, const Offset(.1, .5), const Offset(.6, .5), _a16x9,
        const ShapeOptions(metersAcross: 20));
    expect(r.label, '10.0m 0°');
    final diag = buildShape(TelestratorTool.measure, const Offset(.2, .2), const Offset(.4, .2 + .2 * _a16x9), _a16x9,
        const ShapeOptions(metersAcross: 40));
    // 45° and sqrt(2) * .2 * 40 m.
    expect(diag.label, '${(math.sqrt(2) * .2 * 40).toStringAsFixed(1)}m 45°');
    expect(r.outline.length, greaterThan(3)); // line, two ticks and the glyphs
  });

  test('glyph text spells digits as segments', () {
    expect(glyphLines('8', Offset.zero, 1).length, 7);
    expect(glyphLines('1', Offset.zero, 1).length, 2);
    expect(glyphLines('1.5m°', Offset.zero, 1).length, 2 + 1 + 5 + 2 + 1);
  });

  group('controller', () {
    test('a shape is one undo step; hatching is see-through; json round-trips', () {
      final c = TelestratorController();
      c.begin(const Offset(.1, .1));
      c.extend(const Offset(.2, .2));
      c.tool = TelestratorTool.area6;
      c.addShape(buildShape(TelestratorTool.area6, const Offset(.1, .5), const Offset(.5, .5), _a16x9));
      final count = c.strokes.length;
      expect(count, greaterThan(3));
      expect(c.strokes[1].color.a, closeTo(0.5, 0.01)); // hatching follows the pen line
      expect(c.strokes.last.color.a, 1);

      final json = c.toJson();
      final copy = TelestratorController()..replaceFromJson([for (final j in json) Map<String, dynamic>.from(j)]);
      expect(copy.strokes.length, count);

      c.undo();
      expect(c.strokes.length, 1);
      c.undo();
      expect(c.isEmpty, isTrue);
    });

    test('scale is clamped', () {
      final c = TelestratorController()..setOptions(metersAcross: 500);
      expect(c.options.metersAcross, 45);
      c.setOptions(metersAcross: 1);
      expect(c.options.metersAcross, 8);
    });
  });
}
