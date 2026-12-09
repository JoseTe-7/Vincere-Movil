import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_analysis.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_layer_timeline.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

SpeedSegment seg(int a, int b, [double r = 0.5]) => SpeedSegment(startMs: a, endMs: b, rate: r);

void main() {
  test('nuevas velocidades 0.75x y 1.5x se parsean y etiquetan', () {
    expect(speedRates, containsAll([0.75, 1.5]));
    final p = ClipAnalysis.fromJson({
      'speedSegments': [
        {'startMs': 0, 'endMs': 1000, 'rate': 0.75},
        {'startMs': 1000, 'endMs': 2000, 'rate': 1.5},
      ],
    });
    expect(p.speedSegments.map((s) => s.rate), [0.75, 1.5]);
    expect(speedRateLabel(0.5), '0.5x');
    expect(speedRateLabel(2), '2x');
  });

  test('normalizeSpeedSegments ordena y elimina solapes de forma determinista', () {
    final out = normalizeSpeedSegments([seg(3000, 5000), seg(0, 2000), seg(1500, 3500, 2), seg(4000, 4500)], lengthMs: 4800);
    expect([for (final s in out) (s.startMs, s.endMs)], [(0, 2000), (2000, 3500), (3500, 4800)]);
  });

  test('bounds y arrastre no cruzan a los vecinos', () {
    final segs = [seg(0, 1000), seg(2000, 3000), seg(5000, 6000)];
    final b = speedSegmentBounds(segs, 1, 8000);
    expect((b.lo, b.hi), (1000, 5000));
    var r = dragSpeedRange(baseStart: 2000, baseEnd: 3000, deltaMs: 9999, kind: SpeedDragKind.move, lo: b.lo, hi: b.hi);
    expect((r.start, r.end), (4000, 5000));
    r = dragSpeedRange(baseStart: 2000, baseEnd: 3000, deltaMs: -9999, kind: SpeedDragKind.start, lo: b.lo, hi: b.hi);
    expect((r.start, r.end), (1000, 3000));
    r = dragSpeedRange(baseStart: 2000, baseEnd: 3000, deltaMs: 9999, kind: SpeedDragKind.end, lo: b.lo, hi: b.hi);
    expect((r.start, r.end), (2000, 5000));
    r = dragSpeedRange(baseStart: 2000, baseEnd: 3000, deltaMs: 9999, kind: SpeedDragKind.start, lo: b.lo, hi: b.hi);
    expect(r.end - r.start, speedMinSegmentMs);
  });

  test('freeSpeedRange se ajusta al hueco libre', () {
    final segs = [seg(0, 1000), seg(1500, 8000)];
    // El cursor esta dentro de un tramo: usa el hueco 1000-1500.
    expect(freeSpeedRange(segs, atMs: 500, lengthMs: 10000), (start: 1000, end: 1500));
    // Cursor en hueco final: duracion preferida acotada.
    expect(freeSpeedRange(segs, atMs: 8500, lengthMs: 10000), (start: 8500, end: 10000));
    expect(freeSpeedRange([seg(0, 10000)], atMs: 100, lengthMs: 10000), isNull);
  });

  testWidgets('marcadores del tramo: >=44dp, arrastran y respetan al vecino', (tester) async {
    var segs = [seg(1000, 3000), seg(6000, 8000)];
    int? selected = 0;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: TelestratorLayerTimeline(
            layers: const [],
            selectedId: null,
            durationMs: 10000,
            trimStartMs: 0,
            trimEndMs: 10000,
            positionMs: ValueNotifier<int>(0),
            onSelect: (_) {},
            onTimingChanged: (_, _) {},
            onDelete: (_) {},
            showBaseTrack: true,
            speedSegments: segs,
            selectedSpeedIndex: selected,
            onSpeedSelect: (i) => setState(() => selected = i),
            onSpeedChanged: (i, s, e) => setState(() => segs = [...segs]..[i] = segs[i].copyWith(startMs: s, endMs: e)),
          ),
        ),
      ),
    ));
    for (final k in ['clip-speed-bar-0', 'clip-speed-bar-1', 'clip-speed-track']) {
      expect(tester.getSize(find.byKey(ValueKey(k))).height, greaterThanOrEqualTo(44), reason: k);
    }
    final end = find.byKey(const ValueKey('clip-speed-marker-end'));
    final size = tester.getSize(end);
    expect(size.width >= 44 && size.height >= 44, isTrue);
    await tester.drag(end, const Offset(4000, 0));
    await tester.pump();
    expect(segs[0].endMs, 6000); // tope: inicio del vecino
    await tester.tap(find.byKey(const ValueKey('clip-speed-bar-1')));
    await tester.pump();
    expect(selected, 1);
    await tester.tap(find.byKey(const ValueKey('clip-speed-track')), warnIfMissed: false);
  });
}
