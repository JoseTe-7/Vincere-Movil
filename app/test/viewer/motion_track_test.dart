import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/motion_track.dart';

/// The vectors below are the contract shared with the native exporters (Android
/// `ClipEditExporter.MotionTrack`, iOS `ClipMedia.MotionTrack`). Reuse them in native tests.
void main() {
  group('interpolation', () {
    final linear = MotionTrack(const [MotionKey(0, 0.1, 0.2), MotionKey(1000, 0.5, 0.6), MotionKey(2000, 0.9, 0.2)]);

    test('linear below 4 keys (reference vectors)', () {
      void expectAt(int t, double x, double y) {
        expect(linear.at(t).dx, closeTo(x, 1e-9), reason: 'x at $t');
        expect(linear.at(t).dy, closeTo(y, 1e-9), reason: 'y at $t');
      }

      expectAt(500, 0.3, 0.4);
      expectAt(1500, 0.7, 0.4);
      expectAt(1000, 0.5, 0.6);
    });

    test('clamps outside the key range', () {
      expect(linear.at(-50), const Offset(0.1, 0.2));
      expect(linear.at(99999), const Offset(0.9, 0.2));
    });

    test('keys are clamped to the frame, sorted and de-duplicated', () {
      final t = MotionTrack(const [MotionKey(500, 2, -1), MotionKey(0, 0.5, 0.5), MotionKey(500, 0.2, 0.3)]);
      expect(t.keys.map((k) => k.t), [0, 500]);
      expect(t.keys.last.offset, const Offset(0.2, 0.3)); // latest sample for the same instant wins
      expect(MotionTrack(const [MotionKey(0, 5, -5)]).at(0), const Offset(1, 0));
    });

    test('centripetal Catmull-Rom from 4 keys (reference vectors)', () {
      final cr = MotionTrack(const [
        MotionKey(0, 0.1, 0.1),
        MotionKey(1000, 0.3, 0.2),
        MotionKey(2000, 0.5, 0.6),
        MotionKey(3000, 0.9, 0.5),
      ]);
      void expectAt(int t, double x, double y) {
        final p = cr.at(t);
        expect(p.dx, closeTo(x, 1e-5), reason: 'x at $t');
        expect(p.dy, closeTo(y, 1e-5), reason: 'y at $t');
      }

      expectAt(0, 0.1, 0.1);
      expectAt(500, 0.203033, 0.140533);
      expectAt(1000, 0.3, 0.2); // passes through every key
      expectAt(1500, 0.392254, 0.413215);
      expectAt(2500, 0.687266, 0.579640);
      expectAt(3000, 0.9, 0.5);
    });

    test('offsetAt is the displacement from the anchor', () {
      final o = linear.offsetAt(500, const Offset(0.1, 0.2));
      expect(o.dx, closeTo(0.2, 1e-9));
      expect(o.dy, closeTo(0.2, 1e-9));
    });
  });

  group('simplification', () {
    test('keeps first and last, drops collinear samples', () {
      final raw = [for (var i = 0; i <= 30; i++) MotionKey(i * 70, 0.1 + i * 0.01, 0.5)];
      final t = MotionTrack.simplify(raw);
      expect(t.keys.length, 2);
      expect(t.keys.first, raw.first);
      expect(t.keys.last, raw.last);
    });

    test('keeps corners and pauses (time-aware distance)', () {
      final raw = <MotionKey>[
        for (var i = 0; i <= 10; i++) MotionKey(i * 100, 0.1 + i * 0.04, 0.5), // moves
        for (var i = 1; i <= 10; i++) MotionKey(1000 + i * 100, 0.5, 0.5), // pauses
        for (var i = 1; i <= 10; i++) MotionKey(2000 + i * 100, 0.5, 0.5 + i * 0.03), // moves down
      ];
      final t = MotionTrack.simplify(raw);
      expect(t.keys.length, lessThan(raw.length));
      for (final k in raw) {
        final p = t.at(k.t);
        expect((p - k.offset).distance, lessThan(0.08), reason: 'at ${k.t}');
      }
    });

    test('enforces the 60 ms sampling gap', () {
      final raw = [for (var i = 0; i <= 200; i++) MotionKey(i * 10, 0.1 + 0.5 * math.sin(i / 10), 0.5)];
      final t = MotionTrack.simplify(raw);
      for (var i = 1; i < t.keys.length - 1; i++) {
        expect(t.keys[i].t - t.keys[i - 1].t, greaterThanOrEqualTo(MotionTrack.minSampleGapMs));
      }
      expect(t.keys.first.t, 0);
      expect(t.keys.last.t, 2000);
    });

    test('never exceeds 200 keys', () {
      final rnd = math.Random(7);
      final raw = [for (var i = 0; i < 3000; i++) MotionKey(i * 70, rnd.nextDouble(), rnd.nextDouble())];
      final t = MotionTrack.simplify(raw);
      expect(t.keys.length, lessThanOrEqualTo(MotionTrack.maxKeys));
      expect(t.keys.first.t, 0);
      expect(t.keys.last.t, raw.last.t);
    });
  });

  group('json', () {
    test('round trips and tolerates garbage', () {
      final t = MotionTrack(const [MotionKey(0, 0.1, 0.2), MotionKey(400, 0.3, 0.4)]);
      final back = MotionTrack.fromJson(t.toJson())!;
      expect(back.keys, t.keys);
      expect(MotionTrack.fromJson('nope'), isNull);
      expect(MotionTrack.fromJson(const []), isNull);
      expect(MotionTrack.fromJson([
        [0, 0.1, 0.2],
        'x',
        [1, 'a', 3],
        [100, 0.5],
        [200, 0.9, 0.9],
      ])!.keys.length, 2);
    });
  });

  group('recorder', () {
    test('starts at the origin and follows the finger displacement', () {
      final rec = MotionRecorder(startMs: 1000, origin: const Offset(0.4, 0.4), fingerStart: const Offset(0.8, 0.8));
      rec.add(1100, const Offset(0.9, 0.8));
      rec.add(1300, const Offset(0.9, 0.9));
      final t = rec.finish();
      expect(t.first, const MotionKey(1000, 0.4, 0.4));
      expect(t.last.t, 1300);
      expect(t.last.x, closeTo(0.5, 1e-9));
      expect(t.last.y, closeTo(0.5, 1e-9));
    });

    test('keeps the previous keys before the recording start', () {
      final rec = MotionRecorder(
        startMs: 1000,
        origin: const Offset(0.5, 0.5),
        fingerStart: Offset.zero,
        prefix: const [MotionKey(0, 0.2, 0.2), MotionKey(500, 0.3, 0.3)],
      );
      rec.add(1500, const Offset(0.2, 0));
      final t = rec.finish();
      expect(t.keys.first, const MotionKey(0, 0.2, 0.2));
      expect(t.at(500).dx, closeTo(0.3, 1e-9));
      expect(t.last.t, 1500);
    });
  });

  test('playback clock extrapolates only while playing, with a cap', () {
    final c = PlaybackClock();
    c.sample(positionMs: 1000, playing: true, speed: 0.5, nowMs: 100);
    expect(c.read(300), 1100);
    expect(c.read(100 + 5000), 1000 + (700 * 0.5).round());
    c.sample(positionMs: 2000, playing: false, speed: 0.5, nowMs: 400);
    expect(c.read(900), 2000);
  });
}
