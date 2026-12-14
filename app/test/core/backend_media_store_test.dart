import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/core/media/backend_media_store.dart';
import 'package:vincere_handball/core/media/media_store.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings_sidecar.dart';

import 'fake_media_backend.dart';

void main() {
  late FakeMediaBackend backend;
  late BackendMediaStore store;

  setUp(() {
    backend = FakeMediaBackend();
    store = BackendMediaStore(backend);
  });

  test('writes under opfs: refs, reads back and measures', () async {
    final ref = await store.write('clips/s/a.mp4', Stream.fromIterable([[1, 2], [3]]));
    expect(ref, 'opfs:clips/s/a.mp4');
    expect(await store.exists(ref), isTrue);
    expect(await store.length(ref), 3);
    expect(await store.read(ref).expand((c) => c).toList(), [1, 2, 3]);
  });

  test('refs that are not of this store are absent, not errors', () async {
    for (final ref in ['', '/data/user/0/clip.mp4', 'opfs:', 'opfs:../x', 'opfs:a//b']) {
      expect(await store.exists(ref), isFalse, reason: ref);
      await store.delete(ref);
      expect(await store.readSidecar(ref, '.json'), isNull);
    }
    expect(() => store.write('../x', const Stream.empty()), throwsArgumentError);
  });

  test('one object URL per file, revoked when it changes or goes away', () async {
    final ref = await store.write('clips/s/a.mp4', Stream.value([1]));
    final url = await store.playableUri(ref);
    expect(await store.playableUri(ref), url);
    await store.write('clips/s/a.mp4', Stream.value([2]));
    await pumpEventQueue();
    expect(backend.revoked, [url]);
    final next = await store.playableUri(ref);
    expect(next, isNot(url));
    await store.delete(ref);
    await pumpEventQueue();
    expect(backend.revoked, [url, next]);
    await expectLater(store.playableUri(ref), throwsStateError);
  });

  test('delete removes the sidecars and only them', () async {
    final a = await store.write('clips/s/a.mp4', Stream.value([1]));
    final b = await store.write('clips/s/a.mp4x', Stream.value([1]));
    await store.writeSidecar(a, '.drawings.json', 'ñ');
    expect(await store.readSidecar(a, '.drawings.json'), 'ñ');
    await store.delete(a);
    expect(backend.files.keys, ['clips/s/a.mp4x']);
    expect(await store.exists(b), isTrue);
  });

  test('a write over the quota leaves nothing behind', () async {
    backend.quota = 2;
    await expectLater(store.write('clips/s/a.mp4', Stream.value([1, 2, 3])), throwsA(isA<MediaQuotaExceededException>()));
    expect(backend.files, isEmpty);
  });

  group('drawings sidecar', () {
    const stroke = <String, Object>{
      'color': 0xFFFF0000,
      'points': [
        [0.1, 0.1],
        [0.2, 0.2],
      ],
    };

    test('appends, fuses the frame, replaces and removes', () async {
      final ref = await store.write('clips/s/a.mp4', Stream.value([1]));
      final drawings = SidecarDrawings(store);
      await Future.wait([
        drawings.append(ref, atMs: 1000, endMs: 1034, strokes: [stroke]),
        drawings.append(ref, atMs: 1000, endMs: 1034, strokes: [stroke]),
      ]);
      var layers = await drawings.load(ref);
      expect(layers, hasLength(1));
      expect(layers.single['strokes'], hasLength(2));
      await drawings.replaceAt(ref, atMs: 1000, endMs: 1034, strokes: [stroke]);
      layers = await drawings.load(ref);
      expect(layers.single['strokes'], hasLength(1));
      await drawings.removeAt(ref, atMs: 1000, endMs: 1034);
      expect(await drawings.load(ref), isEmpty);
    });

    test('keeps a copy of a sidecar it cannot read before replacing it', () async {
      final ref = await store.write('clips/s/a.mp4', Stream.value([1]));
      final drawings = SidecarDrawings(store);
      await store.writeSidecar(ref, SidecarDrawings.suffix, jsonEncode({'version': 9}));
      expect(await drawings.isUnreadable(ref), isTrue);
      await drawings.append(ref, atMs: 0, strokes: [stroke]);
      expect(await store.readSidecar(ref, '${SidecarDrawings.suffix}.corrupt'), contains('9'));
      expect(await drawings.isUnreadable(ref), isFalse);
    });

    test('clips without a stored file keep nothing', () async {
      final drawings = SidecarDrawings(store);
      await drawings.append('', atMs: 0, strokes: [stroke]);
      await drawings.append('opfs:clips/s/gone.mp4', atMs: 0, strokes: [stroke]);
      expect(backend.files, isEmpty);
    });
  });
}
