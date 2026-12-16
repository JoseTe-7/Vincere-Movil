import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/data/public_storage.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'fake_public_storage.dart';

const _ana = PublishActor(name: 'Ana Ruiz', role: ClubRole.headCoach, deviceId: 'DEV-ANA');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late FakePublicStorage storage;
  late LibraryDatabase db;

  DriveClubPublishRepository repo({int maxCalls = 200}) => DriveClubPublishRepository(
        db: db,
        storage: storage,
        clubId: 'club-1',
        rootFolderId: storage.rootId,
        retries: 0,
        retryDelay: Duration.zero,
        maxCalls: maxCalls,
        now: () => DateTime.utc(2026, 11, 3, 10),
        thumbnailMaker: (_, _) async => null,
      );

  PublishRequest request(String id, {String? path}) {
    final file = File('${tmp.path}/$id.mp4');
    if (path == null) file.writeAsStringSync('video-$id');
    return PublishRequest(clipId: id, filePath: path ?? file.path, title: 'Clip $id', author: _ana, teamId: 'team-a');
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('vh_robust_');
    storage = FakePublicStorage();
    db = LibraryDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await db.close();
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // disposable
    }
  });

  test('videos without metadata in one subfolder share a stable collectionId (one session)', () async {
    final sub = storage.addFolder(storage.rootId, 'Jornada 3');
    final other = storage.addFolder(storage.rootId, 'Jornada 4');
    storage.addFile(sub, 'a.mp4', mime: 'video/mp4');
    storage.addFile(sub, 'b.mp4', mime: 'video/mp4');
    storage.addFile(other, 'c.mp4', mime: 'video/mp4');
    await repo().refresh();
    final first = {for (final c in await repo().list()) c.title: c.collectionId};
    expect(first['a'], isNotNull);
    expect(first['a'], first['b']);
    expect(first['a'], isNot(first['c']));
    await repo().refresh();
    final second = {for (final c in await repo().list()) c.title: c.collectionId};
    expect(second, first, reason: 'stable across refreshes');
  });

  test('meta reads count in the request budget', () async {
    final sub = storage.addFolder(storage.rootId, 'Sesion');
    for (var i = 0; i < 6; i++) {
      storage.addFile(sub, 'c$i.mp4', mime: 'video/mp4');
      storage.addFile(
        sub,
        'c$i.meta.json',
        mime: 'application/json',
        bytes: utf8.encode(jsonEncode({
          'format': 'vincerehandball.published-clip',
          'schema': 1,
          'clipId': 'c$i',
          'title': 'Clip $i',
          'publishedAt': '2026-10-01T10:00:00.000Z',
          'author': {'name': 'Ana', 'role': 'headCoach'},
        })),
      );
    }
    // 2 listings + 2 meta reads = 4 requests.
    final result = await repo(maxCalls: 4).refresh();
    expect(storage.readTextCalls, 2);
    expect(result.truncated, isTrue);
    expect(result.indexed, 6, reason: 'the rest is indexed from the listing, without reading it');
  });

  test('publishAll counts a local I/O failure as failed and still finishes', () async {
    final progress = <int>[];
    final result = await repo().publishAll(
      [request('ok1'), request('missing', path: '${tmp.path}/nope.mp4'), request('ok2')],
      onProgress: (done, total) => progress.add(done),
    );
    expect(result.published, 2);
    expect(result.failed, 1);
    expect(result.firstError, isNotNull);
    expect(progress, [1, 2, 3]);
  });

  test('publishAll survives an unexpected (non Drive) exception from the storage', () async {
    final boom = _ThrowingStorage();
    final r = DriveClubPublishRepository(
      db: db,
      storage: boom,
      clubId: 'club-1',
      rootFolderId: boom.rootId,
      retries: 0,
      retryDelay: Duration.zero,
      thumbnailMaker: (_, _) async => null,
    );
    final result = await r.publishAll([request('a'), request('b')]);
    expect((result.published, result.failed), (0, 2));
    expect(result.firstError?.kind, ClubPublicErrorKind.unknown);
  });

  test('a publish does not wait for a refresh in progress and survives its snapshot', () async {
    final gated = _GatedStorage();
    storage = gated;
    final r = repo();
    final gate = Completer<void>();
    gated.gate = gate;
    final refreshing = r.refresh();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final clip = await r.publish(request('during')).timeout(const Duration(seconds: 5));
    expect(clip.clipId, 'during');
    gate.complete();
    await refreshing;
    expect((await r.list()).map((c) => c.clipId), contains('during'));
  });
}

class _ThrowingStorage extends FakePublicStorage {
  @override
  Future<PublicFile> ensureFolder(String parentId, String name) async => throw StateError('boom');
}

class _GatedStorage extends FakePublicStorage {
  Completer<void>? gate;

  @override
  Future<PublicFile?> findFolder(String parentId, String name) async {
    final result = await super.findFolder(parentId, name);
    final g = gate;
    gate = null;
    if (g != null) await g.future;
    return result;
  }
}
