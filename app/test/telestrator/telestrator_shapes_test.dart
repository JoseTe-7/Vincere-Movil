import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_shapes.dart';

const _a16x9 = 16 / 9;

bool _inFrame(ShapeResult r) => [...r.outline, ...r.fill]
    .every((l) => l.every((p) => p.dx >= 0 && p.dx <= 1 && p.dy >= 0 && p.dy <= 1));

void main() {
  test('tool list is the expected one', () {
    expect(TelestratorTool.values.map((t) => t.name), ['pen', 'arrow', 'zone', 'spotlight', 'court', 'text', 'eraser']);
  });

  test('drag shapes yield in-frame polylines', () {
    for (final tool in [TelestratorTool.arrow, TelestratorTool.zone, TelestratorTool.court]) {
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
    expect(line[2].dx, lessThan(.6));
    expect(line[4].dx, lessThan(.6));
  });

  test('arrow head grows with headScale', () {
    double wing(double scale) => buildShape(TelestratorTool.arrow, const Offset(.1, .5), const Offset(.6, .5), _a16x9,
            ShapeOptions(headScale: scale))
        .outline
        .single[2]
        .dx;
    expect(wing(2), lessThan(wing(1)));
  });

  test('curved arrow bends away from the chord, on the chosen side', () {
    final up = buildShape(TelestratorTool.arrow, const Offset(.1, .5), const Offset(.7, .5), _a16x9,
        const ShapeOptions(curveSign: 1, arrowStyle: ArrowStyle.curved));
    final down = buildShape(TelestratorTool.arrow, const Offset(.1, .5), const Offset(.7, .5), _a16x9,
        const ShapeOptions(curveSign: -1, arrowStyle: ArrowStyle.curved));
    double extreme(ShapeResult r) => r.outline.single.map((p) => p.dy - .5).reduce((a, b) => a.abs() > b.abs() ? a : b);
    expect(extreme(up).abs(), greaterThan(0.03));
    expect(extreme(up) * extreme(down), lessThan(0));
    expect(up.outline.single.length, greaterThan(20));
  });

  test('dashed arrow is made of several separate dashes plus the head', () {
    final r = buildShape(TelestratorTool.arrow, const Offset(.1, .5), const Offset(.8, .5), _a16x9,
        const ShapeOptions(arrowStyle: ArrowStyle.dashed));
    expect(r.outline.length, greaterThan(5));
    expect(r.outline.last.length, 3); // the head
  });

  test('spotlight geometry: cone from the top edge down to a halo on the floor', () {
    final g = SpotlightGeometry(const Offset(.5, .7), 0.06, _a16x9);
    expect(g.topLeft.dy, 0);
    expect(g.topRight.dy, 0);
    expect(g.topRight.dx - g.topLeft.dx, lessThan(g.floorRight.dx - g.floorLeft.dx));
    expect(g.contains(const Offset(.5, .7)), isTrue);
    expect(g.contains(const Offset(.5, .3)), isTrue); // inside the beam
    expect(g.contains(const Offset(.9, .3)), isFalse);
    // Halo is round on screen: pixel height = flatten * pixel width.
    final halo = g.halo();
    double w(List<Offset> l) => l.map((p) => p.dx).reduce(math.max) - l.map((p) => p.dx).reduce(math.min);
    double h(List<Offset> l) => l.map((p) => p.dy).reduce(math.max) - l.map((p) => p.dy).reduce(math.min);
    expect(h(halo) * 1 / _a16x9 / w(halo), closeTo(SpotlightGeometry.flatten, 0.02));
    final poly = g.polylines();
    expect(poly.outline.length, 3);
    expect(poly.fill, isNotEmpty);
    expect(_inFrame(poly), isTrue);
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

  group('controller', () {
    test('a shape is one undo step; hatching is see-through; undo/redo works', () {
      final c = TelestratorController();
      addTearDown(c.dispose);
      c.begin(const Offset(.1, .1));
      c.extend(const Offset(.2, .2));
      c.tool = TelestratorTool.court;
      c.addShape(buildShape(TelestratorTool.court, const Offset(.1, .2), const Offset(.9, .8), _a16x9));
      final count = c.strokes.length;
      expect(count, greaterThan(3));
      c.undo();
      expect(c.strokes.length, 1);
      c.redo();
      expect(c.strokes.length, count);
      c.undo();
      c.undo();
      expect(c.isEmpty, isTrue);
    });

    test('legacy polylines (no width/opacity) still load', () {
      final c = TelestratorController();
      addTearDown(c.dispose);
      c.replaceFromJson([
        {'color': 0xFFE53935, 'points': [[0.1, 0.2], [0.3, 0.4]]},
      ]);
      expect(c.strokes.single.width, isNull);
      expect(c.strokes.single.points.length, 2);
    });

    test('zone: editable vertices, insert, delete (min 3), json round-trip with export polylines', () {
      final c = TelestratorController();
      addTearDown(c.dispose);
      c.tool = TelestratorTool.zone;
      c.addZoneRect(const Offset(.2, .2), const Offset(.6, .6));
      expect(c.zones.single.vertices.length, 4);
      expect(c.selectedZone, 0);
      c.moveVertex(0, 0, const Offset(.1, .1));
      expect(c.zones.single.vertices.first, const Offset(.1, .1));
      c.insertVertex(0, 1, const Offset(.4, .1));
      expect(c.zones.single.vertices.length, 5);
      expect(c.removeVertex(0, 1), isTrue);
      expect(c.removeVertex(0, 1), isTrue);
      expect(c.removeVertex(0, 1), isFalse); // never fewer than 3
      expect(c.zones.single.vertices.length, 3);

      final json = c.toJson();
      expect(json.first['shape'], isNotNull);
      expect(json.skip(1).every((e) => e['child'] == true), isTrue);
      final copy = TelestratorController()..replaceFromJson([for (final j in json) Map<String, dynamic>.from(j)]);
      addTearDown(copy.dispose);
      expect(copy.zones.length, 1);
      expect(copy.zones.single.vertices.length, 3);
      expect(copy.strokes, isEmpty); // children are export-only approximations
    });

    test('spotlight: tap places, move drags, json round-trip', () {
      final c = TelestratorController();
      addTearDown(c.dispose);
      final i = c.addSpot(const Offset(.4, .6));
      c.moveSpot(i, const Offset(.5, .7));
      expect(c.spots.single.center, const Offset(.5, .7));
      final json = c.toJson();
      expect(json.first['shape'], isNotNull);
      expect(json.length, greaterThan(3)); // master + contour + rays
      final copy = TelestratorController()..replaceFromJson([for (final j in json) Map<String, dynamic>.from(j)]);
      addTearDown(copy.dispose);
      expect(copy.spots.single.center.dx, closeTo(.5, 1e-9));
    });

    test('opacity is baked into the exported colour and recents are capped at 6', () {
      final c = TelestratorController();
      addTearDown(c.dispose);
      c.opacity = 0.5;
      c.width = 10;
      c.begin(const Offset(.1, .1));
      c.extend(const Offset(.2, .2));
      final json = c.toJson().single;
      expect((json['color']! as int) >> 24 & 0xFF, closeTo(128, 1));
      expect(json['width'], 10);
      for (var i = 0; i < 9; i++) {
        c.rememberColor(Color(0xFF000000 | (i * 20)));
      }
      expect(c.recents.length, TelestratorController.maxRecents);
      c.width = 99;
      expect(c.width, TelestratorController.maxWidth);
    });
  });
}
