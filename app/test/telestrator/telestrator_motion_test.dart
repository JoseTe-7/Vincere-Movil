import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/motion_track.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_shapes.dart';

const _size = Size(1000, 500);

TelestratorController _withArrow() {
  final c = TelestratorController()..aspect = 2;
  c.tool = TelestratorTool.arrow;
  c.addShape(buildShape(TelestratorTool.arrow, const Offset(.2, .5), const Offset(.4, .5), 2, c.options));
  return c;
}

void main() {
  group('eraser', () {
    test('erases a pen stroke by touching near it, as one undo step', () {
      final c = TelestratorController();
      c.begin(const Offset(.2, .2));
      c.extend(const Offset(.6, .2));
      // 12 px from the line is within the finger tolerance; 80 px is not.
      expect(c.hitTest(const Offset(400, 112), _size), isNotNull);
      expect(c.hitTest(const Offset(400, 180), _size), isNull);
      expect(c.erase(c.hitTest(const Offset(400, 112), _size)!), isTrue);
      expect(c.strokes, isEmpty);
      c.undo();
      expect(c.strokes, hasLength(1));
      c.redo();
      expect(c.strokes, isEmpty);
    });

    test('erasing a dashed arrow removes every dash and the head', () {
      final c = TelestratorController()..aspect = 2;
      c.setOptions(arrowStyle: ArrowStyle.dashed);
      c.addShape(buildShape(TelestratorTool.arrow, const Offset(.1, .5), const Offset(.9, .5), 2, c.options));
      expect(c.strokes.length, greaterThan(3));
      final hit = c.hitTest(const Offset(500, 250), _size)!;
      expect(hit.group, isNotNull);
      c.erase(hit);
      expect(c.strokes, isEmpty);
      c.undo();
      expect(c.strokes.length, greaterThan(3));
    });

    test('erases zones (inside and on the edge) and spotlights', () {
      final c = TelestratorController()..aspect = 2;
      c.addZoneRect(const Offset(.2, .2), const Offset(.4, .4));
      c.addSpot(const Offset(.8, .8));
      final zone = c.hitTest(const Offset(300, 150), _size)!; // inside
      expect(zone.kind, TelestratorHitKind.zone);
      expect(c.hitTest(const Offset(180, 150), _size)?.kind, TelestratorHitKind.zone); // 20 px outside the edge
      expect(c.hitTest(const Offset(100, 50), _size), isNull);
      final spot = c.hitTest(const Offset(800, 400), _size)!;
      expect(spot.kind, TelestratorHitKind.spot);
      c.erase(spot);
      c.erase(c.hitTest(const Offset(300, 150), _size)!);
      expect(c.isEmpty, isTrue);
      c.undo();
      c.undo();
      expect(c.zones, hasLength(1));
      expect(c.spots, hasLength(1));
    });

    test('the eraser candidate highlight does not touch the drawing', () {
      final c = _withArrow();
      final hit = c.hitTest(const Offset(300, 250), _size)!;
      c.setEraseCandidate(hit);
      expect(c.eraseCandidate, hit);
      expect(c.strokes, isNotEmpty);
      expect(c.canUndo, isTrue);
    });
  });

  group('motion', () {
    test('recording an arrow stores a track as one undo step', () {
      final c = _withArrow();
      final group = c.strokes.first.group!;
      c.selectHit(c.hitTest(const Offset(300, 250), _size, animatableOnly: true));
      expect(c.selectedGroup, group);
      expect(c.beginRecording(0, const Offset(.3, .5)), isTrue);
      expect(c.recording, isTrue);
      c.recordMove(500, const Offset(.4, .5));
      c.recordMove(1000, const Offset(.5, .6));
      c.endRecording();
      expect(c.recording, isFalse);
      final track = c.strokes.first.track!;
      expect(track.first.t, 0);
      expect(track.last.t, 1000);
      expect(c.strokes.where((s) => s.track != null), hasLength(1)); // only the master carries it
      // The element is displaced by pos(t) - pos(0).
      final offsets = c.groupOffsets(1000);
      expect(offsets[group]!.dx, closeTo(.2, 1e-9));
      expect(offsets[group]!.dy, closeTo(.1, 1e-9));
      c.undo();
      expect(c.strokes.first.track, isNull);
      c.redo();
      expect(c.strokes.first.track, isNotNull);
    });

    test('a tap while following records nothing and adds no undo step', () {
      final c = TelestratorController()..aspect = 2;
      final i = c.addSpot(const Offset(.5, .5));
      c.selectSpot(i);
      expect(c.beginRecording(0, const Offset(.5, .5)), isTrue);
      c.endRecording();
      expect(c.spots.single.track, isNull);
      c.undo(); // the only undo step is the spotlight placement itself
      expect(c.spots, isEmpty);
      expect(c.canUndo, isFalse);
    });

    test('a spot recording that starts late keeps it still until then', () {
      final c = TelestratorController()..aspect = 2;
      c.selectSpot(c.addSpot(const Offset(.5, .5)));
      c.beginRecording(2000, const Offset(.5, .5));
      c.recordMove(2500, const Offset(.6, .5));
      c.endRecording();
      final track = c.spots.single.track!;
      expect(track.first, const MotionKey(0, .5, .5));
      expect(track.at(1000).dx, closeTo(.5, 1e-9));
      expect(track.at(2500).dx, closeTo(.6, 1e-9));
    });

    test('moving a spot statically carries its track along', () {
      final c = TelestratorController()..aspect = 2;
      c.selectSpot(c.addSpot(const Offset(.5, .5)));
      c.beginRecording(0, const Offset(.5, .5));
      c.recordMove(1000, const Offset(.6, .5));
      c.endRecording();
      c.moveSpot(0, const Offset(.4, .4));
      final spot = c.spots.single;
      expect(spot.track!.first.x, closeTo(.4, 1e-9));
      expect(c.spotOffset(spot, 1000).dx, closeTo(.1, 1e-9));
    });

    test('toJson: master carries the track, native members get group, role and anchor', () {
      final c = TelestratorController()..aspect = 2;
      c.selectSpot(c.addSpot(const Offset(.5, .5)));
      c.beginRecording(0, const Offset(.5, .5));
      c.recordMove(1000, const Offset(.7, .5));
      c.endRecording();
      final json = c.toJson();
      final master = json.firstWhere((e) => e['shape'] != null);
      expect(master['role'], 'master');
      expect(master['group'], 'spot0');
      expect(master['anchor'], [.5, .5]);
      expect(master['track'], isA<List>());
      final children = json.where((e) => e['child'] == true).toList();
      expect(children, isNotEmpty);
      for (final child in children) {
        expect(child['group'], 'spot0');
        expect(child['role'], 'child');
        expect(child['anchor'], [.5, .5]);
        expect(child.containsKey('track'), isFalse);
      }
      // Survives a JSON round trip, children are regenerated rather than loaded.
      final copy = TelestratorController()..aspect = 2;
      copy.replaceFromJson(
        (jsonDecode(jsonEncode(json)) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
      expect(copy.spots.single.track!.keys, c.spots.single.track!.keys);
    });

    test('arrow groups and tracks round trip through the sidecar format', () {
      final c = _withArrow();
      c.selectHit(c.hitTest(const Offset(300, 250), _size, animatableOnly: true));
      c.beginRecording(0, const Offset(.3, .5));
      c.recordMove(800, const Offset(.3, .7));
      c.endRecording();
      final copy = TelestratorController()..aspect = 2;
      copy.replaceFromJson(
        (jsonDecode(jsonEncode(c.toJson())) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
      expect(copy.strokes.first.group, c.strokes.first.group);
      expect(copy.strokes.first.track!.keys, c.strokes.first.track!.keys);
    });

    test('drawings saved by older versions (no group / track / role) still open', () {
      final c = TelestratorController();
      c.replaceFromJson([
        {'color': 0xFFFF0000, 'points': [[.1, .2], [.3, .4]], 'width': 5.0, 'opacity': 1.0, 'style': 'straight'},
        {'color': 0xFF00FF00, 'points': [[.5, .5]]},
        {
          'color': 0xFFFFFF00,
          'points': [[.1, .1], [.2, .1], [.2, .2]],
          'shape': {'type': 'zone', 'vertices': [[.1, .1], [.2, .1], [.2, .2]]},
        },
        {'color': 0xFFFFFFFF, 'points': [[.1, .1], [.2, .2]], 'shape': {'type': 'spot', 'x': .5, 'y': .5, 'radius': .05}},
        {'color': 0xFFFFFFFF, 'points': [[.1, .1], [.2, .2]], 'child': true},
      ]);
      expect(c.strokes, hasLength(2));
      expect(c.zones, hasLength(1));
      expect(c.spots, hasLength(1));
      expect(c.hasMotion, isFalse);
      expect(c.strokes.every((s) => s.group == null && s.track == null), isTrue);
      expect(c.groupOffsets(5000), isEmpty);
      expect(c.spotOffset(c.spots.single, 5000), Offset.zero);
    });

    test('a damaged track is ignored instead of breaking the drawing', () {
      final c = TelestratorController();
      c.replaceFromJson([
        {'color': 0xFFFF0000, 'points': [[.1, .2], [.3, .4]], 'group': 'g1', 'track': 'garbage'},
        {'color': 0xFFFF0000, 'points': [[.1, .2]], 'group': 'g2', 'track': [[0, .1, .1], [10]]},
      ]);
      expect(c.strokes, hasLength(2));
      expect(c.strokes[0].track, isNull);
      expect(c.strokes[1].track!.keys, hasLength(1));
    });
  });
}
