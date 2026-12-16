import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';

Map<String, Object?> _stroke(int color, double width, double opacity) => {
      'color': color,
      'width': width,
      'opacity': opacity,
      'points': [
        [0.125, 0.25],
        [0.5, 0.75],
      ],
    };

TelestratorElement _layer(String id, OverlayLayerKind kind, TelestratorTiming timing, int z, Map<String, Object?> stroke) =>
    TelestratorElement(
      id: id,
      atMs: timing.startMs,
      strokes: [stroke],
      timing: timing,
      kind: kind,
      z: z,
      style: OverlayStyle(color: stroke['color'] as int, width: stroke['width'] as double, opacity: stroke['opacity'] as double),
    );

void main() {
  late Directory root;
  late String clip;
  const repo = SidecarClipLayerRepository();
  setUp(() async {
    root = await Directory.systemTemp.createTemp('vincere-roundtrip-');
    clip = '${root.path}/clip.mp4';
  });
  tearDown(() => root.delete(recursive: true));

  final layers = [
    _layer('a', OverlayLayerKind.arrow, const TelestratorTiming.window(startMs: 1000, endMs: 4000), 0, _stroke(0xFFFF0000, 6, 1)),
    _layer('b', OverlayLayerKind.zone, const TelestratorTiming.freeze(startMs: 2000, freezeMs: 1500), 1, _stroke(0xFF00AA00, 3.5, 0.4)),
    _layer('c', OverlayLayerKind.stroke, const TelestratorTiming.window(startMs: 6000, endMs: 8000), 2, _stroke(0xFF0000FF, 8, 0.75)),
  ];

  test('varias capas: tiempos, geometria y estilo intactos al reabrir', () async {
    await repo.replaceAll(clip, layers);
    final back = await const SidecarClipLayerRepository().load(clip);
    expect(back.map((l) => l.id), ['a', 'b', 'c']);
    for (final (i, l) in back.indexed) {
      final o = layers[i];
      expect(l.timing, o.timing);
      expect(l.kind, o.kind);
      expect(l.z, o.z);
      expect(l.strokes.single['points'], o.strokes.single['points']);
      expect(l.effectiveStyle!.color, o.style!.color);
      expect(l.effectiveStyle!.width, o.style!.width);
      expect(l.effectiveStyle!.opacity, o.style!.opacity);
    }
  });

  test('la carga repetida es estable (sin deriva tras guardar lo cargado)', () async {
    await repo.replaceAll(clip, layers);
    final first = await repo.load(clip);
    await repo.replaceAll(clip, first);
    final second = await repo.load(clip);
    expect([for (final l in second) l.toJson()], [for (final l in first) l.toJson()]);
  });

  test('payload nativo: visibilidad en el eje del recorte, orden por z y capas fuera omitidas', () async {
    await repo.replaceAll(clip, layers);
    final back = await repo.load(clip);
    final out = telestratorExportStrokes(back, trimStartMs: 1500, trimEndMs: 5000);
    expect(out.map((s) => s['layerId']), ['a', 'b'], reason: 'c queda fuera del recorte');
    expect(out[0]['visibility'], {'kind': 'window', 'startMs': 0, 'endMs': 2500});
    expect(out[1]['visibility'], {'kind': 'freeze', 'atMs': 500});
    expect(out[0]['width'], 6.0);
    expect(out[1]['opacity'], 0.4);
    expect(out[1]['z'], 1);
    expect(out[1]['kind'], 'zone');
    expect(layersOutsideTrim(back, trimStartMs: 1500, trimEndMs: 5000).map((l) => l.id), ['c']);
  });
}
