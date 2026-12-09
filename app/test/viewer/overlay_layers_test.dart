import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';

Map<String, Object?> _free({int color = 0xFFFF0000}) => {
      'color': color,
      'points': [
        [0.1, 0.1],
        [0.2, 0.2],
      ],
    };

Map<String, Object?> _arrow(String group) => {
      'color': 0xFF00FF00,
      'points': [
        [0.3, 0.3],
        [0.6, 0.6],
      ],
      'style': 'solid',
      'group': group,
    };

Map<String, Object?> _zone() => {
      'color': 0xFF0000FF,
      'points': [
        [0.1, 0.1],
        [0.4, 0.1],
        [0.4, 0.4],
        [0.1, 0.1],
      ],
      'shape': {
        'type': 'zone',
        'vertices': [
          [0.1, 0.1],
          [0.4, 0.1],
          [0.4, 0.4],
        ],
      },
    };

Map<String, Object?> _zoneFill() => {
      'color': 0x550000FF,
      'points': [
        [0.15, 0.12],
        [0.35, 0.12],
      ],
      'child': true,
    };

Map<String, Object?> _spot() => {
      'color': 0xFFFFFF00,
      'points': [
        [0.5, 0.5],
        [0.55, 0.5],
      ],
      'shape': {'type': 'spot', 'x': 0.5, 'y': 0.5, 'radius': 0.1},
      'group': 'spot0',
      'role': 'master',
      'anchor': [0.5, 0.5],
    };

OverlayLayer _layer(
  String id, {
  required OverlayLayerKind kind,
  required TelestratorTiming timing,
  int z = 0,
  List<Map<String, Object?>>? strokes,
}) =>
    OverlayLayer(
      id: id,
      atMs: timing.startMs,
      strokes: strokes ?? [_free()],
      timing: timing,
      kind: kind,
      z: z,
    );

void main() {
  group('serializacion', () {
    test('ida y vuelta conserva kind, z, style y timing', () {
      final layer = OverlayLayer(
        id: 'a',
        atMs: 1000,
        strokes: [_free()],
        timing: const TelestratorTiming.window(startMs: 1000, endMs: 3500),
        kind: OverlayLayerKind.arrow,
        z: 3,
        style: const OverlayStyle(color: 0xFF112233, width: 5, opacity: 0.8),
      );
      final back = TelestratorElement.fromJson(jsonDecode(jsonEncode(layer.toJson())));
      expect(back!.declaredKind, OverlayLayerKind.arrow);
      expect(back.z, 3);
      expect(back.style, const OverlayStyle(color: 0xFF112233, width: 5, opacity: 0.8));
      expect(back.timing, layer.timing);
      expect(back.independent, isTrue);
    });

    test('una entrada v1 sin kind/z no escribe campos nuevos y se lee como legado', () {
      final legacy = TelestratorElement.fromJson({
        'atMs': 2000,
        'strokes': [_free()],
      })!;
      expect(legacy.independent, isFalse);
      expect(legacy.toJson().containsKey('kind'), isFalse);
      expect(legacy.toJson().containsKey('z'), isFalse);
      expect(legacy.kind, OverlayLayerKind.stroke); // inferred
    });

    test('un kind desconocido se trata como legado', () {
      final e = TelestratorElement.fromJson({
        'atMs': 0,
        'kind': 'hologram',
        'strokes': [_free()],
      })!;
      expect(e.independent, isFalse);
    });
  });

  group('migracion v1 y splitByKind', () {
    test('una entrada con varios elementos se parte en una capa por elemento', () {
      final entry = TelestratorElement.fromJson({
        'id': 'old',
        'atMs': 1000,
        'strokes': [_free(), _arrow('g1'), _arrow('g1'), _zone(), _zoneFill(), _spot()],
      })!;
      final parts = entry.splitByKind();
      expect(parts.map((e) => e.kind), [
        OverlayLayerKind.stroke,
        OverlayLayerKind.arrow,
        OverlayLayerKind.zone,
        OverlayLayerKind.spot,
      ]);
      expect(parts.map((e) => e.id), ['old', 'old#1', 'old#2', 'old#3']);
      expect(parts[1].strokes, hasLength(2));
      expect(parts[2].strokes, hasLength(2), reason: 'la zona se lleva su sombreado');
      expect(parts.every((e) => e.timing == entry.timing), isTrue);
    });

    test('un elemento unico no cambia y readLayers asigna z por orden', () {
      final layers = readLayers([
        {'atMs': 3000, 'strokes': [_free()]},
        {'atMs': 1000, 'strokes': [_free()]},
      ]);
      expect(layers.map((e) => e.atMs), [1000, 3000]);
      expect(layers.map((e) => e.z), [0, 1]);
    });

    test('leer un sidecar legado no reescribe el fichero', () async {
      final root = await Directory.systemTemp.createTemp('vincere-layers-legacy-');
      addTearDown(() => root.delete(recursive: true));
      final clip = '${root.path}/clip.mp4';
      final raw = jsonEncode({
        'version': 1,
        'drawings': [
          {
            'atMs': 1000,
            'strokes': [_free(), _zone(), _zoneFill()],
          },
        ],
      });
      await File('$clip.drawings.json').writeAsString(raw);

      final layers = await const SidecarClipLayerRepository().load(clip);
      expect(layers, hasLength(2));
      expect(await File('$clip.drawings.json').readAsString(), raw);

      // Una edicion (upsert) si lo reescribe, ya en el modelo nuevo.
      await const SidecarClipLayerRepository().upsert(clip, layers.first.copyWith(z: 9));
      final json = jsonDecode(await File('$clip.drawings.json').readAsString()) as Map;
      expect(json['version'], 1);
      expect((json['drawings'] as List).every((d) => (d as Map)['kind'] != null), isTrue);
    });

    test('capas independientes del mismo fotograma no se fusionan', () {
      final a = _layer('a', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 1000), z: 0);
      final b = _layer('b', kind: OverlayLayerKind.zone, timing: const TelestratorTiming.freeze(startMs: 1000), z: 1);
      expect(mergeSameFrameFreezes([a, b]), hasLength(2));
      expect(upsertElement([a], b), hasLength(2));
    });
  });

  group('visibilidad por ventana', () {
    const w = TelestratorTiming.window(startMs: 2000, endMs: 5000);

    test('es [start, end)', () {
      expect(telestratorVisible(w, positionMs: 1999), isFalse);
      expect(telestratorVisible(w, positionMs: 2000), isTrue);
      expect(telestratorVisible(w, positionMs: 4999), isTrue);
      expect(telestratorVisible(w, positionMs: 5000), isFalse);
    });

    test('la exportacion recorta la ventana al recorte y descarta capas fuera', () {
      final layers = [
        _layer('in', kind: OverlayLayerKind.stroke, timing: w),
        _layer('out', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.window(startMs: 8000, endMs: 9000)),
        _layer('frz', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 3000)),
      ];
      final strokes = telestratorExportStrokes(layers, trimStartMs: 3000, trimEndMs: 6000);
      expect(strokes.map((s) => s['layerId']), ['in', 'frz']);
      expect(strokes.first['visibility'], {'kind': 'window', 'startMs': 0, 'endMs': 2000});
      expect(strokes.last['visibility'], {'kind': 'freeze', 'atMs': 0});
      expect(layersOutsideTrim(layers, trimStartMs: 3000, trimEndMs: 6000).map((l) => l.id), ['out']);
    });
  });

  group('orden z', () {
    test('la exportacion ordena de abajo a arriba y sella layerId/z/kind', () {
      const t = TelestratorTiming.window(startMs: 0, endMs: 4000);
      final layers = [
        _layer('top', kind: OverlayLayerKind.arrow, timing: t, z: 5),
        _layer('bottom', kind: OverlayLayerKind.zone, timing: t, z: 1, strokes: [_zone(), _zoneFill()]),
        _layer('mid', kind: OverlayLayerKind.spot, timing: t, z: 3, strokes: [_spot()]),
      ];
      final strokes = telestratorExportStrokes(layers, trimStartMs: 0, trimEndMs: 4000);
      expect(strokes.map((s) => s['layerId']), ['bottom', 'bottom', 'mid', 'top']);
      expect(strokes.map((s) => s['z']), [1, 1, 3, 5]);
      expect(strokes.map((s) => s['kind']), ['zone', 'zone', 'spot', 'arrow']);
    });

    test('moveLayerZ sube y baja y renumera sin huecos', () {
      const t = TelestratorTiming.window(startMs: 0, endMs: 1000);
      final layers = [
        _layer('a', kind: OverlayLayerKind.stroke, timing: t, z: 0),
        _layer('b', kind: OverlayLayerKind.stroke, timing: t, z: 4),
        _layer('c', kind: OverlayLayerKind.stroke, timing: t, z: 9),
      ];
      final up = moveLayerZ(layers, 'a', 1);
      expect(layersByZ(up).map((l) => l.id), ['b', 'a', 'c']);
      expect(up.map((l) => l.z).toSet(), {0, 1, 2});
      final down = moveLayerZ(up, 'c', -5);
      expect(layersByZ(down).map((l) => l.id), ['c', 'b', 'a']);
      expect(nextLayerZ(down), 3);
    });

    test('la ruta de galeria funde los freeze de un fotograma y ordena por z', () {
      final layers = [
        _layer('b', kind: OverlayLayerKind.zone, timing: const TelestratorTiming.freeze(startMs: 1000, freezeMs: 3000), z: 2),
        _layer('a', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 1000), z: 1),
        _layer('w', kind: OverlayLayerKind.arrow, timing: const TelestratorTiming.window(startMs: 500, endMs: 2000), z: 0),
      ];
      final drawings = overlayDrawingsJson(layers);
      expect(drawings, hasLength(2));
      expect(drawings.first['id'], 'w');
      final freeze = drawings.last;
      expect(freeze['holdMs'], 3000);
      expect([for (final s in freeze['strokes']! as List) (s as Map)['layerId']], ['a', 'b']);
    });
  });

  group('persistencia', () {
    late Directory root;
    late String clip;
    const repo = SidecarClipLayerRepository();
    setUp(() async {
      root = await Directory.systemTemp.createTemp('vincere-layers-');
      clip = '${root.path}/clip.mp4';
    });
    tearDown(() => root.delete(recursive: true));

    test('las capas sobreviven a cerrar y reabrir (repositorio nuevo)', () async {
      final layers = [
        _layer('a', kind: OverlayLayerKind.zone, timing: const TelestratorTiming.window(startMs: 1000, endMs: 3500), z: 1, strokes: [_zone(), _zoneFill()]),
        _layer('b', kind: OverlayLayerKind.arrow, timing: const TelestratorTiming.freeze(startMs: 1000, freezeMs: 2000), z: 0, strokes: [_arrow('g')]),
      ];
      await repo.replaceAll(clip, layers);

      final reopened = await const SidecarClipLayerRepository().load(clip);
      expect(reopened.map((l) => l.id), ['b', 'a'], reason: 'ordenadas por z');
      expect(reopened.map((l) => l.kind), [OverlayLayerKind.arrow, OverlayLayerKind.zone]);
      expect(reopened.last.strokes, hasLength(2));
      expect(reopened.last.timing, layers.first.timing);
    });

    test('upsert reemplaza por id, remove borra y vaciar elimina el sidecar', () async {
      await repo.upsert(clip, _layer('a', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 0)));
      await repo.upsert(clip, _layer('b', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 0), z: 1));
      expect(await repo.load(clip), hasLength(2));
      await repo.upsert(clip, _layer('a', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 40), z: 7));
      final after = await repo.load(clip);
      expect(after, hasLength(2));
      expect(after.firstWhere((l) => l.id == 'a').z, 7);
      await repo.remove(clip, 'a');
      await repo.remove(clip, 'b');
      expect(File('$clip.drawings.json').existsSync(), isFalse);
      expect(await repo.load(clip), isEmpty);
    });

    test('un fallo de escritura se propaga (el editor lo muestra y reintenta)', () async {
      // El directorio padre es un fichero: crear el sidecar debe fallar.
      final blocker = File('${root.path}/blocker')..writeAsStringSync('x');
      expect(
        () => repo.replaceAll('${blocker.path}/clip.mp4', [_layer('a', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 0))]),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('la API antigua (replaceAt por fotograma) sustituye todas las capas de ese fotograma', () async {
      await repo.replaceAll(clip, [
        _layer('a', kind: OverlayLayerKind.stroke, timing: const TelestratorTiming.freeze(startMs: 1000)),
        _layer('b', kind: OverlayLayerKind.zone, timing: const TelestratorTiming.freeze(startMs: 1000), z: 1),
      ]);
      await ClipDrawingsStore.replaceAt(clip, atMs: 1000, strokes: [
        {'color': 0xFF00FF00, 'points': <List<double>>[[0.1, 0.1]]},
      ]);
      final layers = await repo.load(clip);
      expect(layers, hasLength(1));
      expect(layers.single.strokes, hasLength(1));
    });
  });

  group('Telestrator.toLayers', () {
    test('parte el dibujo en un elemento por capa y su union es toJson', () {
      final c = TelestratorController();
      addTearDown(c.dispose);
      c.replaceFromJson([
        {..._free()},
        {..._zone()},
        {..._spot()},
      ]);
      final layers = c.toLayers();
      expect(layers.map((l) => l.kind), [OverlayLayerKind.stroke, OverlayLayerKind.zone, OverlayLayerKind.spot]);
      expect(layers.expand((l) => l.strokes).length, c.toJson().length);
      c.replaceFromJson(const []);
      expect(c.toLayers(), isEmpty);
    });

    testWidgets('colores y trazos libres sin grupo forman una sola capa', (tester) async {
      final c = TelestratorController();
      addTearDown(c.dispose);
      c.begin(const Offset(0.1, 0.1));
      c.extend(const Offset(0.2, 0.2));
      c.begin(const Offset(0.5, 0.5));
      c.extend(const Offset(0.6, 0.6));
      expect(c.toLayers(), hasLength(1));
      expect(c.toLayers().single.strokes, hasLength(2));
    });
  });
}
