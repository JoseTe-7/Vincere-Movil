import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club_public/data/club_thumbnail_cache.dart';

void main() {
  late Directory tmp;
  late ClubThumbnailCache cache;

  List<int> bytes(int n) => List<int>.filled(n, 7);

  Future<List<String>> names() async => [
        for (final e in Directory('${tmp.path}/${ClubThumbnailCache.folderName}').listSync()) e.uri.pathSegments.where((s) => s.isNotEmpty).last,
      ]..sort();

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('vh_thumbs_');
    cache = ClubThumbnailCache(tempRoot: () async => tmp, maxBytes: 100);
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  Future<void> put(String key, int size, DateTime used) async {
    // Written straight to disk: storing through get() already prunes.
    final dir = Directory('${tmp.path}/${ClubThumbnailCache.folderName}')..createSync(recursive: true);
    File('${dir.path}/$key.jpg')
      ..writeAsBytesSync(bytes(size))
      ..setLastModifiedSync(used);
  }

  test('stores a thumbnail once and serves it from disk afterwards', () async {
    var fetches = 0;
    final a = await cache.get('t-1', () async {
      fetches++;
      return bytes(10);
    });
    final b = await cache.get('t-1', () async {
      fetches++;
      return bytes(10);
    });
    expect(fetches, 1);
    expect(b!.path, a!.path);
    expect(await a.length(), 10);
  });

  test('a failing or empty fetch yields null and leaves nothing behind', () async {
    expect(await cache.get('t-1', () async => throw const SocketException('offline')), isNull);
    expect(await cache.get('t-2', () async => null), isNull);
    expect(await cache.get('t-3', () async => <int>[]), isNull);
    expect(await cache.sizeBytes(), 0);
  });

  test('concurrent requests for a key share one fetch', () async {
    var fetches = 0;
    Future<List<int>?> slow() async {
      fetches++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return bytes(5);
    }

    final results = await Future.wait([cache.get('t-1', slow), cache.get('t-1', slow)]);
    expect(fetches, 1);
    expect(results.first!.path, results.last!.path);
  });

  test('prune keeps the folder under the cap, least recently used first', () async {
    final base = DateTime(2026, 1, 1);
    await put('a', 40, base);
    await put('b', 40, base.add(const Duration(hours: 1)));
    await put('c', 40, base.add(const Duration(hours: 2)));
    expect(await cache.sizeBytes(), 120);

    await cache.prune();
    expect(await cache.sizeBytes(), lessThanOrEqualTo(100));
    expect(await names(), ['b.jpg', 'c.jpg']);
  });

  test('reading a file protects it from the next prune (touch)', () async {
    final base = DateTime(2026, 1, 1);
    await put('a', 40, base);
    await put('b', 40, base.add(const Duration(hours: 1)));
    await put('c', 40, base.add(const Duration(hours: 2)));
    // "a" is the oldest, but it is shown again now.
    await cache.get('a', () async => fail('must come from disk'));

    await cache.prune();
    expect(await names(), ['a.jpg', 'c.jpg']);
  });

  test('storing a new thumbnail prunes the oldest ones on the spot', () async {
    final base = DateTime(2026, 1, 1);
    await put('a', 60, base);
    await put('b', 30, base.add(const Duration(hours: 1)));
    await cache.get('c', () async => bytes(30));
    expect(await names(), ['b.jpg', 'c.jpg']);
  });

  test('prune removes interrupted writes and never throws without a folder', () async {
    await cache.prune();
    await cache.get('a', () async => bytes(10));
    File('${tmp.path}/${ClubThumbnailCache.folderName}/x.jpg.part').writeAsBytesSync(bytes(5));
    await cache.prune();
    expect(await names(), ['a.jpg']);
  });

  test('prune does not break writes in progress in parallel', () async {
    final big = ClubThumbnailCache(tempRoot: () async => tmp, maxBytes: 100000);
    final files = await Future.wait([for (var i = 0; i < 30; i++) big.get('k$i', () async => bytes(50))]);
    expect(files.every((f) => f != null && f.existsSync()), isTrue);
    expect(await big.sizeBytes(), 30 * 50);
    expect((await names()).where((n) => n.endsWith('.part')), isEmpty);
  });

  test('housekeeping deletes the folder where old versions cached whole videos', () async {
    final legacy = Directory('${tmp.path}/${ClubThumbnailCache.legacyVideoFolder}')..createSync();
    File('${legacy.path}/team-a_c1.mp4').writeAsBytesSync(bytes(1000));
    await cache.housekeeping();
    expect(legacy.existsSync(), isFalse);
  });

  test('keys are file-name safe', () async {
    final f = await cache.get('t-a/b:c', () async => bytes(3));
    expect(f!.path, endsWith('t-a_b_c.jpg'));
  });
}
