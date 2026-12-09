import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_analysis.dart';
import 'package:vincere_handball/features/viewer/clips/zoom_region.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_layer_timeline.dart';
import 'package:vincere_handball/features/viewer/ui/zoom_frame_editor.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

ZoomRegion region(int a, int b, {String? id, ZoomRect rect = ZoomPresets.zone6m}) =>
    ZoomRegion(id: id ?? 'z$a', startMs: a, endMs: b, rect: rect);

Widget app(Widget child) => MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  test('toNative y copyWith fuerzan el aspecto del video (w == h)', () {
    final r = region(0, 1000, rect: const ZoomRect(0.1, 0.1, 0.4, 0.6));
    final n = r.toNative();
    expect(n['w'], n['h']);
    expect(n['w'], 0.6);
    final c = region(0, 1000).copyWith(rect: const ZoomRect(0.9, 0.9, 0.5, 0.3));
    expect(c.rect.w, c.rect.h);
    expect(c.rect.x + c.rect.w, lessThanOrEqualTo(1.0));
  });

  test('ClipAnalysis.fromJson cuenta los tramos de velocidad descartados', () {
    final a = ClipAnalysis.fromJson({
      'speedSegments': [
        {'startMs': 0, 'endMs': 1000, 'rate': 0.5},
        {'startMs': 200, 'endMs': 800, 'rate': 2},
      ],
    });
    expect(a.speedSegments, hasLength(1));
    expect(a.droppedSpeedSegments, 1);
  });

  final vectors = jsonDecode(File('test/vectors/zoom_vectors.json').readAsStringSync()) as Map<String, dynamic>;

  test('zoomRectAt coincide con los vectores compartidos con Kotlin y Swift', () {
    for (final v in vectors['rectAt'] as List) {
      final regions = [
        for (final (i, r) in (v['regions'] as List).indexed) ZoomRegion.fromJson(r, index: i)!,
      ];
      final got = zoomRectAt(regions, v['ms'] as num);
      final want = (v['expected'] as List).map((e) => (e as num).toDouble()).toList();
      expect([got.x, got.y, got.w, got.h], [for (final w in want) closeTo(w, 1e-9)], reason: v['name'] as String);
    }
  });

  test('el lector tolerante coincide con los vectores compartidos', () {
    for (final v in vectors['parse'] as List) {
      final input = v['input'];
      final parsed = ClipAnalysis.fromJson({'zooms': input}).zoomRegions;
      final expected = v['expected'] as List;
      expect(parsed.length, expected.length, reason: v['name'] as String);
      for (final (i, e) in expected.indexed) {
        final r = parsed[i];
        expect([r.startMs, r.endMs, r.easeInMs, r.easeOutMs], [e['startMs'], e['endMs'], e['easeInMs'], e['easeOutMs']],
            reason: v['name'] as String);
        final rect = (e['rect'] as List).map((n) => (n as num).toDouble()).toList();
        expect([r.rect.x, r.rect.y, r.rect.w, r.rect.h], [for (final n in rect) closeTo(n, 1e-9)],
            reason: v['name'] as String);
      }
    }
  });

  test('roundtrip del sidecar: zooms se guardan y se leen; sin zooms la clave no se escribe', () {
    final analysis = ClipAnalysis(
      speedSegments: const [SpeedSegment(startMs: 0, endMs: 1000, rate: 0.5)],
      zoomRegions: [region(1000, 4000, id: 'a', rect: ZoomPresets.goal)],
    );
    final json = jsonDecode(jsonEncode(analysis.toJson()));
    final back = ClipAnalysis.fromJson(json);
    expect(back.zoomRegions.single.id, 'a');
    expect(back.zoomRegions.single.rect, ZoomPresets.goal);
    expect(back.speedSegments.single.rate, 0.5);
    expect(const ClipAnalysis(speedSegments: [SpeedSegment(startMs: 0, endMs: 1, rate: 2)]).toJson().containsKey('zooms'), isFalse);
  });

  test('un sidecar v1 sin zooms se lee sin zooms y un analisis solo de zoom no esta vacio', () {
    final v1 = ClipAnalysis.fromJson({
      'schemaVersion': 1,
      'speedSegments': [
        {'startMs': 0, 'endMs': 500, 'rate': 2},
      ],
    });
    expect(v1.zoomRegions, isEmpty);
    expect(v1.isEmpty, isFalse);
    expect(ClipAnalysis(zoomRegions: [region(0, 1000)]).isEmpty, isFalse);
    expect(const ClipAnalysis().isEmpty, isTrue);
  });

  test('normalizeZoomRegions recorta solapes y respeta la duracion', () {
    final out = normalizeZoomRegions([region(3000, 5000), region(0, 2000), region(1500, 3500)], lengthMs: 4800);
    expect([for (final r in out) (r.startMs, r.endMs)], [(0, 2000), (2000, 3500), (3500, 4800)]);
  });

  test('bounds y rango libre no cruzan a los vecinos', () {
    final regions = [region(0, 1000), region(2000, 3000), region(5000, 6000)];
    final b = zoomRegionBounds(regions, 1, 8000);
    expect((b.lo, b.hi), (1000, 5000));
    expect(freeZoomRange(regions, atMs: 1100, lengthMs: 8000), (start: 1100, end: 2000));
    expect(freeZoomRange(regions, atMs: 6500, lengthMs: 8000), (start: 6500, end: 8000));
    expect(freeZoomRange([region(0, 8000)], atMs: 100, lengthMs: 8000), isNull);
    // En hueco amplio: duracion por defecto de 3 s.
    expect(freeZoomRange(const [], atMs: 1000, lengthMs: 10000), (start: 1000, end: 4000));
  });

  test('adjustZoomRect mantiene el aspecto, el minimo y el cuadro dentro del video', () {
    final moved = adjustZoomRect(ZoomPresets.center, dx: 5, dy: -5);
    expect((moved.x, moved.y, moved.w, moved.h), (0.5, 0.0, 0.5, 0.5));
    expect(adjustZoomRect(ZoomPresets.center, scale: 100).w, zoomMinSize);
    expect(adjustZoomRect(ZoomPresets.center, scale: 0.01).w, 1.0);
    expect(adjustZoomRect(ZoomPresets.center, scale: 2).w, closeTo(0.25, 1e-9));
  });

  test('payload nativo: claves, eje recortado y ausencia cuando no hay zooms', () {
    final payload = nativeZoomsPayload([region(1000, 4000, rect: ZoomPresets.zone9m)]);
    expect(payload.single, {
      'startMs': 1000,
      'endMs': 4000,
      'x': 0.15,
      'y': 0.05,
      'w': 0.7,
      'h': 0.7,
      'easeInMs': 300,
      'easeOutMs': 300,
    });
    expect(nativeZoomsPayload(const []), isEmpty);
  });

  test('matrixFor lleva el recorte a todo el cuadro', () {
    final m = ZoomPreview.matrixFor(const ZoomRect(0.5, 0.25, 0.5, 0.5), 200, 100);
    final topLeft = apply(m, 100, 25);
    expect(topLeft.$1, closeTo(0, 1e-9));
    expect(topLeft.$2, closeTo(0, 1e-9));
    final bottomRight = apply(m, 200, 75);
    expect(bottomRight.$1, closeTo(200, 1e-9));
    expect(bottomRight.$2, closeTo(100, 1e-9));
  });

  testWidgets('pista de zoom: marcadores >=44dp, arrastran y respetan al vecino', (tester) async {
    var regions = [region(1000, 3000), region(6000, 8000)];
    int? selected = 0;
    await tester.pumpWidget(app(StatefulBuilder(
      builder: (context, setState) => TelestratorLayerTimeline(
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
        zoomRegions: regions,
        selectedZoomIndex: selected,
        onZoomSelect: (i) => setState(() => selected = i),
        onZoomChanged: (i, s, e) => setState(() => regions = [...regions]..[i] = regions[i].copyWith(startMs: s, endMs: e)),
      ),
    )));
    for (final k in ['clip-zoom-bar-0', 'clip-zoom-bar-1', 'clip-zoom-track']) {
      expect(tester.getSize(find.byKey(ValueKey(k))).height, greaterThanOrEqualTo(44), reason: k);
    }
    final end = find.byKey(const ValueKey('clip-zoom-marker-end'));
    final size = tester.getSize(end);
    expect(size.width >= 44 && size.height >= 44, isTrue);
    await tester.drag(end, const Offset(4000, 0));
    await tester.pump();
    expect(regions[0].endMs, 6000); // tope: inicio del vecino
    await tester.tap(find.byKey(const ValueKey('clip-zoom-bar-1')));
    await tester.pump();
    expect(selected, 1);
    expect(find.byKey(const ValueKey('clip-zoom-track')), findsOneWidget);
  });

  testWidgets('editor de encuadre: arrastre y pellizco devuelven un rect acotado', (tester) async {
    var rect = ZoomPresets.center;
    await tester.pumpWidget(app(Center(
      child: SizedBox(
        width: 400,
        height: 225,
        child: StatefulBuilder(
          builder: (context, setState) => ZoomFrameEditor(rect: rect, onChanged: (r) => setState(() => rect = r)),
        ),
      ),
    )));
    await tester.drag(find.byKey(const ValueKey('clip-zoom-frame')), const Offset(4000, 0));
    await tester.pump();
    expect(rect.x, closeTo(0.5, 1e-9)); // tope: borde derecho
    expect(rect.w, rect.h);
  });

  testWidgets('ZoomPreview aplica la transformacion segun el tiempo y no con enabled=false', (tester) async {
    final ms = ValueNotifier<int>(0);
    Widget build({bool enabled = true}) => app(SizedBox(
          width: 200,
          height: 100,
          child: ZoomPreview(
            zooms: [region(1000, 4000, rect: const ZoomRect(0.5, 0, 0.5, 0.5))],
            trimStartMs: 500,
            sourceMs: ms,
            enabled: enabled,
            child: const SizedBox.expand(),
          ),
        ));
    await tester.pumpWidget(build());
    Matrix4 current() => tester.widget<Transform>(find.byKey(const ValueKey('clip-zoom-preview'))).transform;
    expect(current().storage[0], 1.0);
    ms.value = 500 + 2000; // dentro del tramo
    await tester.pump();
    expect(current().storage[0], closeTo(2.0, 1e-9));
    await tester.pumpWidget(build(enabled: false));
    expect(current().storage[0], 1.0);
  });
}

(double, double) apply(Matrix4 m, double x, double y) {
  final s = m.storage;
  return (s[0] * x + s[4] * y + s[12], s[1] * x + s[5] * y + s[13]);
}
