import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/club_public/data/club_thumbnail_cache.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/data/published_meta.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'fake_public_storage.dart';

const _ana = PublishActor(
  name: 'Ana Ruiz',
  role: ClubRole.headCoach,
  deviceId: 'DEV-ANA',
);
const _luis = PublishActor(
  name: 'Luis Gómez',
  role: ClubRole.assistantCoach,
  deviceId: 'DEV-LUIS',
);
final _jpeg = [0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 0xFF, 0xD9];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late FakePublicStorage storage;
  late LibraryDatabase db;
  late ClubThumbnailCache cache;
  var thumbnailCalls = 0;

  /// A thumbnailer that "decodes" every video into [_jpeg]; null makes it fail like a missing codec.
  Future<String?> Function(String, String)? maker;

  DriveClubPublishRepository repoFor(
    LibraryDatabase database, {
    String club = 'club-1',
  }) => DriveClubPublishRepository(
    db: database,
    storage: storage,
    clubId: club,
    rootFolderId: storage.rootId,
    retryDelay: Duration.zero,
    thumbnails: cache,
    thumbnailMaker: (video, out) {
      thumbnailCalls++;
      return maker == null ? Future.value(null) : maker!(video, out);
    },
    now: () => DateTime.utc(2026, 11, 3, 10),
  );

  Future<String?> writeJpeg(String video, String out) async {
    await File(out).writeAsBytes(_jpeg);
    return out;
  }

  PublishRequest request(
    String clipId, {
    PublishActor author = _ana,
    String? teamId = 'team-a',
    String? collection,
    String? kind,
  }) {
    final f = File('${tmp.path}/$clipId.mp4')
      ..writeAsStringSync('video-$clipId');
    return PublishRequest(
      clipId: clipId,
      filePath: f.path,
      title: 'Clip $clipId',
      author: author,
      teamId: teamId,
      teamName: 'Senior',
      collectionName: collection,
      collectionKind: kind,
    );
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('vh_cloud_test_');
    storage = FakePublicStorage();
    db = LibraryDatabase(NativeDatabase.memory());
    cache = ClubThumbnailCache(
      tempRoot: () async =>
          Directory('${tmp.path}/tmp')..createSync(recursive: true),
    );
    maker = writeJpeg;
    thumbnailCalls = 0;
  });

  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  group('thumbnail at publish', () {
    test(
      'publishes <key>.thumb.jpg next to the video and names it in the meta',
      () async {
        final clip = await repoFor(db).publish(request('c1'));
        expect(storage.filesIn('team-a'), [
          'c1.meta.json',
          'c1.mp4',
          'c1.thumb.jpg',
        ]);
        final meta =
            jsonDecode(storage.textOf('team-a', 'c1.meta.json')!)
                as Map<String, dynamic>;
        expect(meta['thumb'], 'c1.thumb.jpg');
        expect(meta['schema'], PublishedMeta.currentSchema);
        expect(
          PublishedMeta.currentSchema,
          2,
          reason: "schema 2 is additive; apps that only know 1 list the video as a loose file",
        );
        expect(clip.thumbnailRef, storage.idOf('team-a', 'c1.thumb.jpg'));
        expect(thumbnailCalls, 1);
      },
    );

    test(
      'without a decoder the clip is still published, with no thumb',
      () async {
        maker = (_, _) async => null;
        final clip = await repoFor(db).publish(request('c1'));
        expect(storage.filesIn('team-a'), ['c1.meta.json', 'c1.mp4']);
        expect(
          (jsonDecode(storage.textOf('team-a', 'c1.meta.json')!) as Map)
              .containsKey('thumb'),
          isFalse,
        );
        expect(clip.thumbnailRef, isNull);
      },
    );

    test('a thumbnailer that throws never blocks publishing', () async {
      maker = (_, _) async => throw StateError('codec');
      await repoFor(db).publish(request('c1'));
      expect(storage.filesIn('team-a'), ['c1.meta.json', 'c1.mp4']);
    });

    test(
      'publishing again replaces the thumbnail too, leaving no duplicates',
      () async {
        final repo = repoFor(db);
        await repo.publish(request('c1'));
        await repo.publish(request('c1'));
        expect(storage.filesIn('team-a'), [
          'c1.meta.json',
          'c1.mp4',
          'c1.thumb.jpg',
        ]);
      },
    );

    test('a publish that fails at the start leaves nothing in the folder', () async {
      storage.failures.add(
        const ClubPublicException(ClubPublicErrorKind.noPermission),
      ); // consumed by ensureFolder(published)
      final repo = repoFor(db);
      await expectLater(
        repo.publish(request('c1')),
        throwsA(isA<ClubPublicException>()),
      );
      expect(storage.allLiveFiles(), isEmpty);
    });
  });

  group('collectionId', () {
    test(
      'is stable for the same collection and differs by team, author or kind',
      () async {
        final repo = repoFor(db);
        final a = await repo.publish(
          request('c1', collection: 'Partido vs Norte', kind: 'session'),
        );
        final b = await repo.publish(
          request('c2', collection: 'partido vs norte ', kind: 'session'),
        );
        final otherTeam = await repo.publish(
          request(
            'c3',
            teamId: 'team-b',
            collection: 'Partido vs Norte',
            kind: 'session',
          ),
        );
        final otherAuthor = await repo.publish(
          request(
            'c4',
            author: _luis,
            collection: 'Partido vs Norte',
            kind: 'session',
          ),
        );
        final otherKind = await repo.publish(
          request('c5', collection: 'Partido vs Norte', kind: 'compilation'),
        );
        final alone = await repo.publish(request('c6'));

        expect(a.collectionId, isNotNull);
        expect(b.collectionId, a.collectionId);
        expect({
          otherTeam.collectionId,
          otherAuthor.collectionId,
          otherKind.collectionId,
          a.collectionId,
        }, hasLength(4));
        expect(alone.collectionId, isNull);
      },
    );

    test(
      'an explicit id from the caller wins and is written to the meta',
      () async {
        final f = File('${tmp.path}/c1.mp4')..writeAsStringSync('v');
        final clip = await repoFor(db).publish(
          PublishRequest(
            clipId: 'c1',
            filePath: f.path,
            title: 'T',
            author: _ana,
            teamId: 'team-a',
            collectionName: 'Sesión',
            collectionKind: 'session',
            collectionId: 'session-42',
          ),
        );
        expect(clip.collectionId, 'session-42');
        final meta =
            jsonDecode(storage.textOf('team-a', 'c1.meta.json')!)
                as Map<String, dynamic>;
        expect((meta['collection'] as Map)['id'], 'session-42');
      },
    );

    test('another device reads the same id back through a refresh', () async {
      final a = await repoFor(
        db,
      ).publish(request('c1', collection: 'Sesión', kind: 'session'));
      final other = LibraryDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final repo = repoFor(other, club: 'club-2');
      await repo.refresh();
      expect((await repo.list()).single.collectionId, a.collectionId);
    });
  });

  group('metas written by older versions', () {
    String metaV1({String? collection}) => jsonEncode({
      'format': PublishedMeta.format,
      'schema': 1,
      'clipId': 'old1',
      'teamId': 'team-a',
      'teamName': 'Senior',
      'title': 'Antiguo',
      'author': {
        'name': 'Ana Ruiz',
        'role': 'headCoach',
        'deviceId': 'DEV-ANA',
      },
      'tags': <Object>[],
      if (collection != null)
        'collection': {'name': collection, 'kind': 'session'},
      'publishedAt': '2026-10-01T10:00:00Z',
      'video': 'old1.mp4',
    });

    test('stay readable: no thumb, no collection id in the file', () async {
      storage.plantFile('team-a', 'old1.meta.json', utf8.encode(metaV1()));
      storage.plantFile('team-a', 'old1.mp4', [1, 2, 3]);
      final repo = repoFor(db);
      expect((await repo.refresh()).count, 1);
      final clip = (await repo.list()).single;
      expect(
        (clip.title, clip.thumbnailRef, clip.collectionId),
        ('Antiguo', null, null),
      );
    });

    test('a collection without id gets the deterministic one on read', () async {
      storage.plantFile(
        'team-a',
        'old1.meta.json',
        utf8.encode(metaV1(collection: 'Sesión')),
      );
      storage.plantFile('team-a', 'old1.mp4', [1, 2, 3]);
      final repo = repoFor(db);
      await repo.refresh();
      final id = (await repo.list()).single.collectionId;
      expect(id, startsWith('c1:'));
      // Publishing the same collection from the same device now yields the very same id.
      final again = await repo.publish(
        PublishRequest(
          clipId: 'new',
          filePath: (File('${tmp.path}/n.mp4')..writeAsStringSync('v')).path,
          title: 'N',
          author: _ana,
          teamId: 'team-a',
          collectionName: 'Sesión',
          collectionKind: 'session',
        ),
      );
      expect(again.collectionId, id);
    });

    test(
      'a refresh picks up a thumbnail that appears later (cached row without one is not reused)',
      () async {
        storage.plantFile('team-a', 'old1.meta.json', utf8.encode(metaV1()));
        storage.plantFile('team-a', 'old1.mp4', [1, 2, 3]);
        final repo = repoFor(db);
        await repo.refresh();
        expect((await repo.list()).single.thumbnailRef, isNull);

        storage.plantFile('team-a', 'old1.thumb.jpg', _jpeg);
        await repo.refresh();
        expect(
          (await repo.list()).single.thumbnailRef,
          storage.idOf('team-a', 'old1.thumb.jpg'),
        );
      },
    );

    test('unchanged entries are still not read again', () async {
      await repoFor(db).publish(request('c1'));
      final repo = repoFor(db);
      await repo.refresh();
      final reads = storage.readBytesCalls;
      await repo.refresh();
      expect(storage.readBytesCalls, reads);
      expect((await repo.list()).single.thumbnailRef, isNotNull);
    });
  });

  group('thumbnail on demand', () {
    test(
      'downloads the small jpg once into the cache, then serves it from disk',
      () async {
        final repo = repoFor(db);
        final clip = await repo.publish(request('c1'));
        final first = await repo.thumbnail(clip.id);
        expect(await first!.readAsBytes(), _jpeg);
        final second = await repo.thumbnail(clip.id);
        expect(second!.path, first.path);
        expect(storage.readBytesCalls, 1);
        expect(first.path, contains(ClubThumbnailCache.folderName));
      },
    );

    test(
      'a clip without its own thumbnail falls back to the preview of the storage',
      () async {
        storage.plantFile(
          'team-a',
          'old.meta.json',
          utf8.encode(
            jsonEncode({
              'format': PublishedMeta.format,
              'schema': 1,
              'clipId': 'old',
              'title': 'Antiguo',
              'publishedAt': '2026-10-01T10:00:00Z',
            }),
          ),
        );
        storage.plantFile('team-a', 'old.mp4', [1]);
        final repo = repoFor(db);
        await repo.refresh();
        final id = (await repo.list()).single.id;
        expect(
          await repo.thumbnail(id),
          isNull,
          reason: 'no preview generated yet',
        );
        storage.previews[storage.idOf('team-a', 'old.mp4')!] = _jpeg;
        final file = await repo.thumbnail(id);
        expect(await file!.readAsBytes(), _jpeg);
      },
    );

    test('offline: no thumbnail and no crash', () async {
      final repo = repoFor(db);
      final clip = await repo.publish(request('c1'));
      await cache.clear();
      storage.alwaysFail = const ClubPublicException(
        ClubPublicErrorKind.offline,
      );
      expect(await repo.thumbnail(clip.id), isNull);
    });

    test('a refresh clears the old whole-video downloads', () async {
      final legacy = Directory(
        '${tmp.path}/tmp/${ClubThumbnailCache.legacyVideoFolder}',
      )..createSync(recursive: true);
      File('${legacy.path}/x.mp4').writeAsBytesSync([1, 2, 3]);
      await repoFor(db).publish(request('c1'));
      await repoFor(db).refresh();
      // Housekeeping runs in the background of the refresh.
      for (var i = 0; i < 50 && legacy.existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(legacy.existsSync(), isFalse);
    });
  });

  group('zero local storage when playing', () {
    test(
      'playing streams: no download, no video file written anywhere',
      () async {
        final repo = repoFor(db);
        final clip = await repo.publish(request('c1'));
        final snapshot = _filesUnder(tmp);

        final source = await repo.playbackSource(clip.id);
        expect(source, isA<RemotePlayback>());
        final remote = source as RemotePlayback;
        expect(
          remote.uri.toString(),
          contains(storage.idOf('team-a', 'c1.mp4')!),
        );
        expect(await remote.headers(), {
          'Authorization': startsWith('Bearer '),
        });
        await remote.headers(forceRefresh: true);
        expect(storage.forcedAuthCalls, 1);

        expect(storage.downloadCalls, 0);
        expect(_filesUnder(tmp), snapshot);
        expect(
          _filesUnder(
            tmp,
          ).where((f) => f.endsWith(".mp4") && !f.contains("c1.mp4")),
          isEmpty,
        );
      },
    );

    test(
      'a clip saved to the library plays from there, offline included',
      () async {
        final repo = repoFor(db);
        final clip = await repo.publish(request('c1'));
        final local = File('${tmp.path}/saved.mp4')..writeAsStringSync('v');
        await repo.markDownloaded(
          clip.id,
          localClipId: 'l1',
          localPath: local.path,
        );
        storage.alwaysFail = const ClubPublicException(
          ClubPublicErrorKind.offline,
        );

        final source = await repo.playbackSource(clip.id);
        expect((source as LocalPlayback).path, local.path);
        expect(storage.downloadCalls, 0);
      },
    );

    test('a saved copy that was deleted falls back to streaming', () async {
      final repo = repoFor(db);
      final clip = await repo.publish(request('c1'));
      await repo.markDownloaded(
        clip.id,
        localClipId: 'l1',
        localPath: '${tmp.path}/gone.mp4',
      );
      expect(await repo.playbackSource(clip.id), isA<RemotePlayback>());
    });

    test('an unknown clip is not found', () async {
      await expectLater(
        repoFor(db).playbackSource('team-a/zzz'),
        throwsA(
          isA<ClubPublicException>().having(
            (e) => e.kind,
            'kind',
            ClubPublicErrorKind.notFound,
          ),
        ),
      );
    });
  });
}

List<String> _filesUnder(Directory d) => [
  for (final e in d.listSync(recursive: true))
    if (e is File) e.path,
]..sort();
