import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';

const _good =
    '{"version":1,"drawings":[{"atMs":2500,"strokes":[{"color":4294901760,"points":[[0.2,0.3]]}]}]}';

TelestratorElement _layer(String id) => TelestratorElement(
      id: id,
      atMs: 1000,
      strokes: [
        {'color': 0xFFFF0000, 'points': <List<double>>[[0.1, 0.2]]},
      ],
      timing: TelestratorTiming.freeze(startMs: 1000),
    );

Future<(String, File)> _setup(String content) async {
  final root = await Directory.systemTemp.createTemp('vincere-unreadable-');
  addTearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });
  final clip = '${root.path}/clip.mp4';
  final sidecar = File(ClipDrawingsStore.sidecarPath(clip));
  await sidecar.writeAsString(content);
  return (clip, sidecar);
}

void main() {
  test('missing sidecar is not unreadable', () async {
    final root = await Directory.systemTemp.createTemp('vincere-unreadable-none-');
    addTearDown(() => root.delete(recursive: true));
    expect(await ClipDrawingsStore.isUnreadable('${root.path}/c.mp4'), isFalse);
  });

  test('corrupt JSON and future versions are unreadable but still read as empty', () async {
    for (final content in ['{not json', '{"version":2,"drawings":[]}']) {
      final (clip, _) = await _setup(content);
      expect(await ClipDrawingsStore.isUnreadable(clip), isTrue);
      expect(await ClipDrawingsStore.loadElements(clip), isEmpty);
    }
  });

  test('saving over an unreadable sidecar keeps a unique .corrupt copy each time', () async {
    final (clip, sidecar) = await _setup('{"version":2,"drawings":[]}');
    await ClipDrawingsStore.saveLayers(clip, [_layer('a')]);
    final first = File('${sidecar.path}.corrupt');
    expect(await first.readAsString(), '{"version":2,"drawings":[]}');
    expect(await ClipDrawingsStore.isUnreadable(clip), isFalse);

    await sidecar.writeAsString('garbage');
    await ClipDrawingsStore.upsertLayer(clip, _layer('b'));
    expect(await first.readAsString(), '{"version":2,"drawings":[]}');
    expect(await File('${sidecar.path}.corrupt-1').readAsString(), 'garbage');
  });

  test('a readable .bak is not deleted while the primary is unreadable', () async {
    final (clip, sidecar) = await _setup('garbage');
    final backup = File('${sidecar.path}.bak')..writeAsStringSync(_good);
    final layers = await ClipDrawingsStore.loadElements(clip);
    expect(layers, hasLength(1));
    expect(await backup.exists(), isTrue);
    expect(await ClipDrawingsStore.isUnreadable(clip), isTrue);
  });

  test('moveLayerZ keeps legacy layers undeclared', () {
    final legacy = _layer('legacy');
    final declared = _layer('new').copyWith(kind: OverlayLayerKind.values.first);
    final moved = moveLayerZ([legacy, declared], 'legacy', 1);
    expect(moved.firstWhere((l) => l.id == 'legacy').declaredKind, isNull);
    expect(moved.firstWhere((l) => l.id == 'legacy').kind, legacy.kind);
    expect(moved.firstWhere((l) => l.id == 'new').declaredKind, isNotNull);
  });
}
