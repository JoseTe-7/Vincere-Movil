import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';

void main() {
  test('telestrator extends strokes without mutating immutable point lists', () {
    final controller = TelestratorController();
    addTearDown(controller.dispose);
    controller.begin(const Offset(0.1, 0.2));
    final published = controller.strokes;
    expect(() => published.add(TelestratorStroke(Colors.red, const [])), throwsUnsupportedError);
    expect(() => published.single.points.add(const Offset(0.2, 0.3)), throwsUnsupportedError);
    expect(() => controller.extend(const Offset(0.3, 0.4)), returnsNormally);
    expect(controller.strokes.single.points, [
      const Offset(0.1, 0.2),
      const Offset(0.3, 0.4),
    ]);
  });


  test('the first drawing can be appended when no sidecar exists', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-first-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/new-clip.mp4';
    final sourcePoints = <List<double>>[[0.1, 0.2], [0.3, 0.4]];
    await ClipDrawingsStore.append(
      clipPath,
      atMs: 1000,
      strokes: [
        {'color': 0xFFFF0000, 'points': sourcePoints},
      ],
    );
    sourcePoints[0][0] = 0.99;
    final saved = await ClipDrawingsStore.load(clipPath);
    expect(saved, hasLength(1));
    final points = ((saved.single['strokes'] as List).single as Map)['points'] as List;
    expect((points.first as List).first, 0.1);
  });

  test('drawings added repeatedly on the same frame merge into one export snapshot', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-merge-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';

    await ClipDrawingsStore.append(
      clipPath,
      atMs: 1033,
      endMs: 1066,
      strokes: [
        {'color': 0xFFFF0000, 'points': <List<double>>[[0.1, 0.2], [0.3, 0.4]]},
      ],
    );
    await ClipDrawingsStore.append(
      clipPath,
      atMs: 1034,
      endMs: 1066,
      strokes: [
        {'color': 0xFF00FF00, 'points': <List<double>>[[0.5, 0.5]]},
      ],
    );

    final drawings = await ClipDrawingsStore.load(clipPath);
    expect(drawings, hasLength(1));
    expect(drawings.single['atMs'], 1033);
    expect(drawings.single['endMs'], 1066);
    expect(drawings.single['strokes'] as List, hasLength(2));
  });

  test('drawing snapshots with overlapping frame intervals are merged', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-frame-interval-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';

    await ClipDrawingsStore.append(
      clipPath,
      atMs: 1000,
      endMs: 1033,
      strokes: [
        {'color': 0xFFFF0000, 'points': <List<double>>[[0.1, 0.2]]},
      ],
    );
    await ClipDrawingsStore.append(
      clipPath,
      atMs: 1010,
      endMs: 1033,
      strokes: [
        {'color': 0xFF00FF00, 'points': <List<double>>[[0.3, 0.4]]},
      ],
    );

    final drawings = await ClipDrawingsStore.load(clipPath);
    expect(drawings, hasLength(1));
    expect(drawings.single['strokes'] as List, hasLength(2));
  });

  test('legacy sidecars with duplicate snapshots are normalized when loaded', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-legacy-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';
    await File('$clipPath.drawings.json').writeAsString('''
      {"version":1,"drawings":[
        {"atMs":2000,"strokes":[{"color":4294901760,"points":[[0.1,0.2]]}]},
        {"atMs":2000,"strokes":[{"color":4278255360,"points":[[0.3,0.4]]}]}
      ]}
    ''');

    final drawings = await ClipDrawingsStore.load(clipPath);
    expect(drawings, hasLength(1));
    expect(drawings.single['strokes'] as List, hasLength(2));
  });

  test('drawing snapshots are persisted in timestamp order and can be removed with the clip', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';

    await ClipDrawingsStore.append(
      clipPath,
      atMs: 5200,
      strokes: [
        {'color': 0xFFFF0000, 'points': <List<double>>[[0.1, 0.2], [0.3, 0.4]]},
      ],
    );
    await ClipDrawingsStore.append(
      clipPath,
      atMs: 1200,
      strokes: [
        {'color': 0xFFFFFF00, 'points': <List<double>>[[0.5, 0.5]]},
      ],
    );

    final drawings = await ClipDrawingsStore.load(clipPath);
    expect(drawings, hasLength(2));
    expect(drawings.map((drawing) => drawing['atMs']), [1200, 5200]);
    expect((drawings.first['strokes'] as List), hasLength(1));

    await ClipDrawingsStore.delete(clipPath);
    expect(await ClipDrawingsStore.load(clipPath), isEmpty);
  });

  test('an existing drawing can be replaced and removed by its frame interval', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-edit-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';
    await ClipDrawingsStore.append(
      clipPath,
      atMs: 3000,
      endMs: 3033,
      strokes: [
        {'color': 0xFFFF0000, 'points': <List<double>>[[0.1, 0.2]]},
      ],
    );
    await ClipDrawingsStore.replaceAt(
      clipPath,
      atMs: 3000,
      endMs: 3033,
      strokes: [
        {'color': 0xFF00FF00, 'points': <List<double>>[[0.7, 0.8]]},
      ],
    );

    var drawings = await ClipDrawingsStore.load(clipPath);
    expect(drawings, hasLength(1));
    expect((drawings.single['strokes'] as List), hasLength(1));
    final stroke = (drawings.single['strokes'] as List).single as Map;
    expect(stroke['color'], 0xFF00FF00);
    expect(((stroke['points'] as List).single as List), [0.7, 0.8]);

    await ClipDrawingsStore.removeAt(clipPath, atMs: 3000, endMs: 3033);
    drawings = await ClipDrawingsStore.load(clipPath);
    expect(drawings, isEmpty);
    expect(await File(ClipDrawingsStore.sidecarPath(clipPath)).exists(), isFalse);
  });

  test('saved strokes can be restored into the telestrator for editing', () {
    final controller = TelestratorController();
    addTearDown(controller.dispose);
    controller.replaceFromJson([
      {
        'color': 0xFF123456,
        'points': <List<double>>[[0.25, 0.5], [0.75, 0.9]],
      },
    ]);
    expect(controller.strokes, hasLength(1));
    expect(controller.strokes.single.color, const Color(0xFF123456));
    expect(controller.strokes.single.points, [const Offset(0.25, 0.5), const Offset(0.75, 0.9)]);
  });

  test('recovers the last committed drawing sidecar after an interrupted replacement', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-recovery-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';
    final sidecar = File('$clipPath.drawings.json');
    final backup = File('${sidecar.path}.bak');
    await backup.writeAsString(
      '{"version":1,"drawings":[{"atMs":2500,"strokes":[{"color":4294901760,"points":[[0.2,0.3]]}]}]}',
    );

    final drawings = await ClipDrawingsStore.load(clipPath);
    expect(drawings, hasLength(1));
    expect(drawings.single['atMs'], 2500);
    expect(await sidecar.exists(), isTrue);
    expect(await backup.exists(), isFalse);
  });

  test('sidecar keeps the motion fields of a moving element and still reads older files', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-motion-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/moving.mp4';
    await ClipDrawingsStore.append(
      clipPath,
      atMs: 1500,
      strokes: [
        {
          'color': 0xFFFF0000,
          'points': [<double>[0.1, 0.2], <double>[0.3, 0.2]],
          'group': 'g1',
          'role': 'master',
          'anchor': <double>[0.1, 0.2],
          'track': [<num>[0, 0.1, 0.2], <num>[800, 0.5, 0.6]],
        },
      ],
    );
    final stroke = ((await ClipDrawingsStore.load(clipPath)).single['strokes'] as List).single as Map;
    expect(stroke['group'], 'g1');
    expect(stroke['role'], 'master');
    expect(stroke['anchor'], [0.1, 0.2]);
    expect(stroke['track'], [[0, 0.1, 0.2], [800, 0.5, 0.6]]);

    // A file written before tracks existed opens and yields a static drawing.
    final legacy = '${root.path}/legacy.mp4';
    await File('$legacy.drawings.json').writeAsString(
      '{"version":1,"drawings":[{"atMs":1000,"strokes":[{"color":4294901760,"points":[[0.1,0.2],[0.4,0.4]],"width":5.0}]}]}',
    );
    final controller = TelestratorController();
    controller.replaceFromJson([
      for (final s in (await ClipDrawingsStore.load(legacy)).single['strokes'] as List) Map<String, dynamic>.from(s as Map),
    ]);
    expect(controller.strokes, hasLength(1));
    expect(controller.hasMotion, isFalse);
  });

  test('reads are queued behind writes and never see the sidecar missing mid-publication', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-serial-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';
    final writes = <Future<void>>[];
    final reads = <Future<List<Map<String, dynamic>>>>[];
    for (var i = 0; i < 8; i++) {
      writes.add(ClipDrawingsStore.append(
        clipPath,
        atMs: 1000 + i * 100,
        strokes: [
          {'color': 0xFFFF0000, 'points': <List<double>>[[0.1, 0.2], [0.3, 0.4]]},
        ],
      ));
      reads.add(ClipDrawingsStore.load(clipPath));
    }
    await Future.wait(writes);
    final seen = [for (final r in reads) (await r).length];
    // Each read runs after the write issued just before it: exactly i + 1 layers, never fewer.
    expect(seen, [1, 2, 3, 4, 5, 6, 7, 8]);
  });

  test('an interrupted publication is recovered from the .bak sidecar on read', () async {
    final root = await Directory.systemTemp.createTemp('vincere-clip-drawings-bak-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final clipPath = '${root.path}/clip.mp4';
    await ClipDrawingsStore.append(
      clipPath,
      atMs: 500,
      strokes: [
        {'color': 0xFFFF0000, 'points': <List<double>>[[0.1, 0.2]]},
      ],
    );
    final sidecar = File(ClipDrawingsStore.sidecarPath(clipPath));
    await sidecar.rename('${sidecar.path}.bak');
    expect(await ClipDrawingsStore.loadElements(clipPath), hasLength(1));
    expect(await sidecar.exists(), isTrue);
  });
}
