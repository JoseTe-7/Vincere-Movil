import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_analysis.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';

Map<String, Object?> _stroke({Object? track}) => {
      'color': 0xFFFF0000,
      'points': [
        [0.1, 0.2],
        [0.3, 0.4],
      ],
      'track': ?track,
    };

TelestratorElement _freeze(String id, int at, {int? hold, int? end}) => TelestratorElement(
      id: id,
      atMs: at,
      endMs: end,
      strokes: [_stroke()],
      timing: TelestratorTiming.freeze(startMs: at, freezeMs: hold),
    );

TelestratorElement _window(String id, int start, int end) => TelestratorElement(
      id: id,
      atMs: start,
      strokes: [_stroke()],
      timing: TelestratorTiming.window(startMs: start, endMs: end),
    );

void main() {
  group('migracion', () {
    test('sin timing y sin track pasa a freeze en atMs', () {
      final e = TelestratorElement.fromJson({'atMs': 1200, 'endMs': 1233, 'strokes': [_stroke()]})!;
      expect(e.timing.mode, TelestratorTimingMode.freeze);
      expect(e.timing.startMs, 1200);
      expect(e.timing.freezeMs, isNull);
      expect(e.endMs, 1233);
      expect(e.origin, 'migrated');
    });

    test('con track pasa a window y el endMs legado no es el fin de la ventana', () {
      final e = TelestratorElement.fromJson({
        'atMs': 1000,
        'endMs': 1033,
        'strokes': [
          _stroke(track: [
            [0, 0.1, 0.1],
            [4000, 0.5, 0.5],
          ]),
        ],
      })!;
      expect(e.timing.mode, TelestratorTimingMode.window);
      expect(e.timing.endMs, 1000 + 4000);
      expect(e.endMs, isNull);
    });

    test('track corto usa al menos 2500 ms', () {
      final e = TelestratorElement.fromJson({
        'atMs': 0,
        'strokes': [
          _stroke(track: [
            [0, 0.1, 0.1],
            [800, 0.5, 0.5],
          ]),
        ],
      })!;
      expect(e.timing.endMs, 2500);
    });

    test('atMs invalido pasa a 0 y sin trazos se descarta', () {
      expect(TelestratorElement.fromJson({'atMs': -5, 'strokes': [_stroke()]})!.atMs, 0);
      expect(TelestratorElement.fromJson({'atMs': 'x', 'strokes': [_stroke()]})!.atMs, 0);
      expect(TelestratorElement.fromJson({'atMs': 10, 'strokes': []}), isNull);
    });

    test('timing invalido se sanea', () {
      final unknown = TelestratorElement.fromJson({
        'atMs': 500,
        'strokes': [_stroke()],
        'timing': {'mode': 'otro', 'startMs': 500, 'freezeMs': 99999},
      })!;
      expect(unknown.timing.mode, TelestratorTimingMode.freeze);
      expect(unknown.timing.freezeMs, telestratorFreezeMaxMs);
      final low = TelestratorElement.fromJson({
        'atMs': 500,
        'strokes': [_stroke()],
        'timing': {'mode': 'freeze', 'startMs': 500, 'freezeMs': 10},
      })!;
      expect(low.timing.freezeMs, telestratorFreezeMinMs);
      final badWindow = TelestratorElement.fromJson({
        'atMs': 500,
        'strokes': [_stroke()],
        'timing': {'mode': 'window', 'startMs': 500, 'endMs': 100},
      })!;
      expect(badWindow.timing.endMs, 500 + telestratorWindowDefaultMs);
    });

    test('ida y vuelta conserva id y timing', () {
      final original = _window('w1', 1000, 3500);
      final back = TelestratorElement.fromJson(original.toJson())!;
      expect(back.id, 'w1');
      expect(back.timing, original.timing);
      expect(back.origin, 'authored');
    });
  });

  group('visibilidad', () {
    const window = TelestratorTiming.window(startMs: 1000, endMs: 2000);
    const freeze = TelestratorTiming.freeze(startMs: 1000, freezeMs: 2000);

    test('window es [start, end)', () {
      expect(telestratorVisible(window, positionMs: 999), isFalse);
      expect(telestratorVisible(window, positionMs: 1000), isTrue);
      expect(telestratorVisible(window, positionMs: 1999), isTrue);
      expect(telestratorVisible(window, positionMs: 2000), isFalse);
    });

    test('freeze solo es visible durante su hold', () {
      expect(telestratorVisible(freeze, positionMs: 1000), isFalse);
      expect(telestratorVisible(freeze, positionMs: 1000, holdFrameMs: 1000), isTrue);
      expect(telestratorVisible(freeze, positionMs: 1000, holdFrameMs: 1500), isFalse);
    });

    test('window activa durante un hold dentro de su rango', () {
      expect(telestratorVisible(window, positionMs: 5000, holdFrameMs: 1500), isTrue);
      expect(telestratorVisible(window, positionMs: 1500, holdFrameMs: 2500), isFalse);
    });

    test('visibilidad de exportacion en el eje del recorte', () {
      expect(
        telestratorExportVisibility(window, trimStartMs: 500, trimEndMs: 1500),
        {'kind': 'window', 'startMs': 500, 'endMs': 1000},
      );
      expect(
        telestratorExportVisibility(window, trimStartMs: 1990, trimEndMs: 3000),
        isNull,
      );
      expect(
        telestratorExportVisibility(freeze, trimStartMs: 500, trimEndMs: 1500),
        {'kind': 'freeze', 'atMs': 500},
      );
      expect(telestratorExportVisibility(freeze, trimStartMs: 1001, trimEndMs: 1500), isNull);
    });
  });

  group('planificador', () {
    test('une freezes manuales y de capas con max en el mismo fotograma', () {
      final plan = planFreezePoints(
        manual: const [FreezePoint(atMs: 500, holdMs: 1000), FreezePoint(atMs: 100, holdMs: 3000)],
        elements: [_freeze('a', 1500, hold: 2000), _freeze('b', 4000, hold: 2000), _window('w', 1200, 3000)],
        trimStartMs: 1000,
        trimEndMs: 4000,
      );
      expect([for (final f in plan) (f.atMs, f.holdMs)], [(100, 3000), (500, 2000), (3000, 2000)]);
    });

    test('freeze en R=0 y R=L se conservan, fuera del recorte se descartan', () {
      final plan = planFreezePoints(
        manual: const [],
        elements: [_freeze('a', 1000), _freeze('b', 4000, hold: 4000), _freeze('c', 4001), _freeze('d', 999)],
        trimStartMs: 1000,
        trimEndMs: 4000,
        defaultHoldMs: 3000,
      );
      expect([for (final f in plan) (f.atMs, f.holdMs)], [(0, 3000), (3000, 4000)]);
    });

    test('holds fuera de rango se acotan', () {
      final plan = planFreezePoints(
        manual: const [FreezePoint(atMs: 0, holdMs: 50), FreezePoint(atMs: 10, holdMs: 90000)],
        elements: const [],
        trimStartMs: 0,
        trimEndMs: 1000,
      );
      expect([for (final f in plan) f.holdMs], [1000, 5000]);
    });

    test('duracion de salida = L + h y el hold no se escala por la velocidad', () {
      expect(
        plannedOutputDurationMs(lengthMs: 4000, segments: const [], freezes: const [FreezePoint(atMs: 1000, holdMs: 2000)]),
        6000,
      );
      expect(
        plannedOutputDurationMs(
          lengthMs: 4000,
          segments: const [SpeedSegment(startMs: 0, endMs: 2000, rate: 0.5)],
          freezes: const [FreezePoint(atMs: 1000, holdMs: 2000)],
        ),
        4000 + 2000 + 2000,
      );
    });
  });

  group('fusion', () {
    test('solo se fusionan freezes del mismo fotograma', () {
      final merged = mergeSameFrameFreezes([
        _freeze('a', 1000, hold: 2000, end: 1033),
        _freeze('b', 1001, hold: 4000, end: 1033),
        _window('w1', 1000, 3000),
        _window('w2', 1000, 3000),
        _freeze('c', 2000),
      ]);
      expect(merged.map((e) => e.id).toSet(), {'a', 'w1', 'w2', 'c'});
      final a = merged.firstWhere((e) => e.id == 'a');
      expect(a.strokes, hasLength(2));
      expect(a.timing.freezeMs, 4000);
    });
  });

  group('almacen', () {
    late Directory root;
    setUp(() async => root = await Directory.systemTemp.createTemp('vincere-telestrator-'));
    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    test('replace/remove por id sin tocar otras capas', () async {
      final clip = '${root.path}/clip.mp4';
      await ClipDrawingsStore.append(
        clip,
        atMs: 1000,
        id: 'w1',
        timing: const TelestratorTiming.window(startMs: 1000, endMs: 3500),
        strokes: [_stroke().cast<String, Object>()],
      );
      await ClipDrawingsStore.append(
        clip,
        atMs: 1000,
        id: 'w2',
        timing: const TelestratorTiming.window(startMs: 1000, endMs: 3500),
        strokes: [_stroke().cast<String, Object>()],
      );
      var layers = await ClipDrawingsStore.loadElements(clip);
      expect(layers, hasLength(2));

      await ClipDrawingsStore.replaceAt(
        clip,
        id: 'w1',
        atMs: 2000,
        timing: const TelestratorTiming.window(startMs: 2000, endMs: 4000),
        strokes: [_stroke().cast<String, Object>()],
      );
      layers = await ClipDrawingsStore.loadElements(clip);
      expect(layers.map((e) => e.id), ['w2', 'w1']);
      expect(layers.last.timing.startMs, 2000);

      await ClipDrawingsStore.removeAt(clip, atMs: 0, id: 'w2');
      layers = await ClipDrawingsStore.loadElements(clip);
      expect(layers.map((e) => e.id), ['w1']);
    });

    test('un sidecar anterior se migra al leer', () async {
      final clip = '${root.path}/legacy.mp4';
      await File('$clip.drawings.json').writeAsString(
        '{"version":1,"drawings":[{"atMs":2000,"strokes":[{"color":4294901760,"points":[[0.1,0.2]]}]}]}',
      );
      final loaded = await ClipDrawingsStore.load(clip);
      expect(loaded.single['timing'], {'mode': 'freeze', 'startMs': 2000});
      expect(loaded.single['id'], isNotEmpty);
    });
  });
}
