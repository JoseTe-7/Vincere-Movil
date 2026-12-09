import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/data/public_clip_importer.dart';
import 'package:vincere_handball/features/club_public/data/public_folder_service.dart';
import 'package:vincere_handball/features/club_public/data/public_storage.dart';
import 'package:vincere_handball/features/club_public/data/published_meta.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'fake_public_storage.dart';

const _ana = PublishActor(name: 'Ana Ruiz', role: ClubRole.headCoach, deviceId: 'DEV-ANA');
const _luis = PublishActor(name: 'Luis Gómez', role: ClubRole.assistantCoach, deviceId: 'DEV-LUIS');
const _admin = PublishActor(name: 'Marta', role: ClubRole.clubAdmin, deviceId: 'DEV-MARTA', isClubAdmin: true);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late FakePublicStorage storage;
  late LibraryDatabase dbAna;
  late DriveClubPublishRepository repoAna;

  DriveClubPublishRepository repoFor(LibraryDatabase db, {int retries = 2}) => DriveClubPublishRepository(
        db: db,
        storage: storage,
        clubId: 'club-1',
        rootFolderId: storage.rootId,
        retries: retries,
        retryDelay: Duration.zero,
        now: () => DateTime.utc(2026, 11, 3, 10),
      );

  File video(String name, {String content = 'video-bytes'}) {
    final f = File('${tmp.path}/$name.mp4')..writeAsStringSync('$content-$name');
    return f;
  }

  PublishRequest request(String clipId, {PublishActor author = _ana, String? teamId = 'team-a', String? category = 'Ataque'}) =>
      PublishRequest(
        clipId: clipId,
        filePath: video(clipId).path,
        title: 'Clip $clipId',
        author: author,
        teamId: teamId,
        teamName: teamId == null ? null : 'Senior',
        category: category,
        notes: 'Notas privadas del clip',
        durationMs: 12000,
        trimStartMs: 1000,
        tags: const [PublishedTag(name: 'Gol', color: 0xFF00FF00, authorName: 'Ana Ruiz', authorRole: ClubRole.headCoach)],
      );

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('vh_pub_test_');
    storage = FakePublicStorage();
    dbAna = LibraryDatabase(NativeDatabase.memory());
    repoAna = repoFor(dbAna);
  });

  tearDown(() async {
    await dbAna.close();
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  group('publish', () {
    test('writes published/<team>/<clip>.mp4 and .meta.json and caches the publication', () async {
      final clip = await repoAna.publish(request('c1'));
      expect(storage.filesIn('team-a'), ['c1.meta.json', 'c1.mp4']);
      expect(clip.id, 'team-a/c1');
      expect((clip.authorName, clip.authorRole, clip.teamName, clip.category), ('Ana Ruiz', ClubRole.headCoach, 'Senior', 'Ataque'));
      expect((await repoAna.list()).map((c) => c.id), ['team-a/c1']);

      final meta = jsonDecode(storage.textOf('team-a', 'c1.meta.json')!) as Map<String, dynamic>;
      expect(meta['format'], 'vincerehandball.published-clip');
      expect(meta['schema'], 1);
      // The raw device id is never published: an opaque, stable id travels instead.
      final opaque = PublishedMeta.opaqueAuthorId('DEV-ANA')!;
      expect(opaque, startsWith('h1:'));
      expect(opaque, isNot(contains('DEV-ANA')));
      expect(meta['author'], {'name': 'Ana Ruiz', 'role': 'headCoach', 'deviceId': opaque});
      expect(clip.authorDeviceId, opaque);
      expect(meta['tags'], [
        {'name': 'Gol', 'color': 0xFF00FF00, 'authorName': 'Ana Ruiz', 'authorRole': 'headCoach'},
      ]);
      expect(meta['sha256'], isNotEmpty);
    });

    test('publishes only what was asked: no session, no path, no other clip', () async {
      // The library has a session with three clips; only c2 is published.
      final session = await dbAna.createSession(name: 'Sesión privada', type: SessionType.training);
      for (final id in ['c1', 'c2', 'c3']) {
        await dbAna.addClip(ClipsCompanion.insert(
          id: id,
          sessionId: session.id,
          requestedAt: DateTime(2026),
          filePath: video(id).path,
          sizeBytes: 5,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ));
      }
      await repoAna.publish(request('c2'));

      expect(storage.allLiveFiles(), ['c2.meta.json', 'c2.mp4']);
      final metaText = storage.textOf('team-a', 'c2.meta.json')!;
      expect(metaText, isNot(contains(session.id)));
      expect(metaText, isNot(contains('Sesión privada')));
      expect(metaText, isNot(contains(tmp.path.replaceAll(r'\', r'\\'))));
      final meta = jsonDecode(metaText) as Map<String, dynamic>;
      expect(meta.keys, isNot(contains('sessionId')));
      expect(meta.keys, isNot(contains('filePath')));
    });

    test('a coach of another team sees only the published metadata, nothing private', () async {
      final session = await dbAna.createSession(name: 'Sesión privada', type: SessionType.training);
      await dbAna.addClip(ClipsCompanion.insert(
        id: 'private',
        sessionId: session.id,
        requestedAt: DateTime(2026),
        filePath: video('private').path,
        sizeBytes: 5,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ));
      await repoAna.publish(request('c1'));

      // Luis, on another device, pulls the shared folder.
      final dbLuis = LibraryDatabase(NativeDatabase.memory());
      addTearDown(dbLuis.close);
      final repoLuis = repoFor(dbLuis);
      final result = await repoLuis.refresh();
      expect(result.count, 1);
      final list = await repoLuis.list();
      expect(list.single.id, 'team-a/c1');
      expect(list.single.title, 'Clip c1');
      // His own private library is untouched and knows nothing of Ana's.
      expect(await dbLuis.allClipEntries(), isEmpty);
      expect(await dbLuis.watchSessions().first, isEmpty);
      expect(list.any((c) => c.title == 'private'), isFalse);
    });

    test('publishing again replaces the previous publication instead of duplicating it', () async {
      await repoAna.publish(request('c1', category: 'Ataque'));
      await repoAna.publish(request('c1', category: 'Defensa'));
      expect(storage.filesIn('team-a'), ['c1.meta.json', 'c1.mp4']);
      final list = await repoAna.list();
      expect(list.single.category, 'Defensa');
    });

    test('a failing metadata upload leaves no orphan video', () async {
      // Upload #1 (video) works, #2 (metadata) fails for good.
      final failing = _FailingAfter(okUploads: 1);
      final repo = DriveClubPublishRepository(
        db: dbAna,
        storage: failing,
        clubId: 'club-1',
        rootFolderId: failing.rootId,
        retries: 0,
        retryDelay: Duration.zero,
      );
      await expectLater(repo.publish(request('c1')), throwsA(isA<ClubPublicException>()));
      expect(failing.allLiveFiles(), isEmpty);
      expect(await repo.list(), isEmpty);
    });

    test('a missing local video is reported, not crashed on', () async {
      final r = PublishRequest(clipId: 'x', filePath: '${tmp.path}/nope.mp4', title: 'x', author: _ana);
      await expectLater(
        repoAna.publish(r),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.notFound)),
      );
    });

    test('whole-club publications live under _club', () async {
      await repoAna.publish(request('c1', teamId: null));
      expect(storage.filesIn('_club'), ['c1.meta.json', 'c1.mp4']);
      expect((await repoAna.list()).single.id, '_club/c1');
    });
  });

  group('errors and retries', () {
    test('transient offline errors are retried', () async {
      storage.failures.addAll([
        const ClubPublicException(ClubPublicErrorKind.offline),
        const ClubPublicException(ClubPublicErrorKind.offline),
      ]);
      final clip = await repoAna.publish(request('c1'));
      expect(clip.id, 'team-a/c1');
    });

    test('still offline after the retries: a clear offline error', () async {
      storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.offline);
      await expectLater(
        repoAna.publish(request('c1')),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.offline)),
      );
      await expectLater(
        repoAna.refresh(),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.offline)),
      );
    });

    test('permission errors are not retried', () async {
      storage.failures.addAll([const ClubPublicException(ClubPublicErrorKind.noPermission)]);
      await expectLater(
        repoAna.publish(request('c1')),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.noPermission)),
      );
      expect(storage.failures, isEmpty); // exactly one call reached the medium
    });

    test('publishAll counts failures and stops when there is no permission', () async {
      final ok = await repoAna.publishAll([request('a'), request('b')]);
      expect((ok.published, ok.failed), (2, 0));

      storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.noPermission);
      final progress = <int>[];
      final bad = await repoAna.publishAll([request('c'), request('d'), request('e')], onProgress: (d, t) => progress.add(d));
      expect((bad.published, bad.failed), (0, 3));
      expect(bad.firstError?.kind, ClubPublicErrorKind.noPermission);
    });
  });

  group('list and filters', () {
    setUp(() async {
      await repoAna.publish(request('c1', author: _ana, teamId: 'team-a', category: 'Ataque'));
      await repoAna.publish(request('c2', author: _luis, teamId: 'team-b', category: 'Defensa'));
      await repoAna.publish(request('c3', author: _luis, teamId: null, category: 'ataque'));
    });

    Future<List<String>> ids(PublicFilter f) async => [for (final c in await repoAna.list(f)) c.id]..sort();

    test('no filter lists everything', () async => expect(await ids(PublicFilter.none), ['_club/c3', 'team-a/c1', 'team-b/c2']));
    test('by author', () async => expect(await ids(const PublicFilter(author: 'luis gómez')), ['_club/c3', 'team-b/c2']));
    test('by team', () async => expect(await ids(const PublicFilter(teamId: 'team-a')), ['team-a/c1']));
    test('by whole club', () async => expect(await ids(const PublicFilter(teamId: PublicFilter.clubWide)), ['_club/c3']));
    test('by category, case-insensitive', () async => expect(await ids(const PublicFilter(category: 'Ataque')), ['_club/c3', 'team-a/c1']));
    test('filters combine', () async {
      expect(await ids(const PublicFilter(author: 'Luis Gómez', category: 'Ataque')), ['_club/c3']);
      expect(await ids(const PublicFilter(author: 'Ana Ruiz', teamId: 'team-b')), isEmpty);
    });

    test('watch follows the cache', () async {
      final stream = repoAna.watch(const PublicFilter(teamId: 'team-a'));
      final first = await stream.first;
      expect(first.map((c) => c.id), ['team-a/c1']);
    });
  });

  group('refresh', () {
    test('pulls what other devices published and drops what was removed', () async {
      await repoAna.publish(request('c1'));
      final dbLuis = LibraryDatabase(NativeDatabase.memory());
      addTearDown(dbLuis.close);
      final repoLuis = repoFor(dbLuis);
      await repoLuis.refresh();
      expect((await repoLuis.list()).map((c) => c.id), ['team-a/c1']);

      await repoAna.unpublish('team-a/c1', actor: _ana);
      final again = await repoLuis.refresh();
      expect(again.count, 0);
      expect(await repoLuis.list(), isEmpty);
    });

    test('a refresh with nothing published empties a stale cache', () async {
      await repoAna.publish(request('c1'));
      final emptyStorage = FakePublicStorage(rootId: 'other');
      final repo = DriveClubPublishRepository(
        db: dbAna,
        storage: emptyStorage,
        clubId: 'club-1',
        rootFolderId: 'other',
        retryDelay: Duration.zero,
      );
      expect((await repo.refresh()).count, 0);
      expect(await repo.list(), isEmpty);
    });

    test('a video without metadata is not listed; unreadable metadata is skipped and counted', () async {
      await repoAna.publish(request('good'));
      storage.plantFile('team-a', 'orphan.mp4', [1, 2, 3]);
      storage.plantFile('team-a', 'bad.mp4', [1]);
      storage.plantFile('team-a', 'bad.meta.json', utf8.encode('{not json'));
      storage.plantFile(
        'team-a',
        'future.meta.json',
        utf8.encode(jsonEncode({'format': 'vincerehandball.published-clip', 'schema': 99, 'clipId': 'f', 'title': 'f'})),
      );
      storage.plantFile('team-a', 'future.mp4', [1]);

      final result = await repoAna.refresh();
      expect(result.count, 1);
      expect(result.skipped, 2);
      expect((await repoAna.list()).map((c) => c.id), ['team-a/good']);
    });

    test('unchanged entries are not downloaded again', () async {
      await repoAna.publish(request('c1'));
      final dbLuis = LibraryDatabase(NativeDatabase.memory());
      addTearDown(dbLuis.close);
      final repoLuis = repoFor(dbLuis);
      await repoLuis.refresh();
      final reads = storage.listCalls;
      await repoLuis.refresh();
      expect(storage.listCalls, greaterThan(reads)); // listing again is cheap...
      // ...but the cached row (same file ids) is reused.
      expect((await repoLuis.list()).single.id, 'team-a/c1');
    });
  });

  group('unpublish permissions', () {
    setUp(() async => repoAna.publish(request('c1', author: _ana)));

    test('the author can remove it', () async {
      expect(repoAna.canUnpublish((await repoAna.list()).single, _ana), isTrue);
      await repoAna.unpublish('team-a/c1', actor: _ana);
      expect(storage.allLiveFiles(), isEmpty);
      expect(await repoAna.list(), isEmpty);
    });

    test('another coach cannot, and nothing is removed', () async {
      final clip = (await repoAna.list()).single;
      expect(repoAna.canUnpublish(clip, _luis), isFalse);
      await expectLater(
        repoAna.unpublish('team-a/c1', actor: _luis),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.notAllowed)),
      );
      expect(storage.filesIn('team-a'), ['c1.meta.json', 'c1.mp4']);
      expect(await repoAna.list(), hasLength(1));
    });

    test('a club administrator can remove what others published', () async {
      expect(repoAna.canUnpublish((await repoAna.list()).single, _admin), isTrue);
      await repoAna.unpublish('team-a/c1', actor: _admin);
      expect(storage.allLiveFiles(), isEmpty);
    });

    test('same name on another device is not the author', () async {
      const impostor = PublishActor(name: 'Ana Ruiz', deviceId: 'OTHER-DEVICE');
      expect(repoAna.canUnpublish((await repoAna.list()).single, impostor), isFalse);
    });

    test('removing something already gone from Drive still cleans the cache', () async {
      final dbLuis = LibraryDatabase(NativeDatabase.memory());
      addTearDown(dbLuis.close);
      final repoLuis = repoFor(dbLuis);
      await repoLuis.refresh();
      await repoAna.unpublish('team-a/c1', actor: _ana); // Ana removes it first
      await repoLuis.unpublish('team-a/c1', actor: _admin); // Luis' cache still has it
      expect(await repoLuis.list(), isEmpty);
    });
  });

  group('download', () {
    test('downloads the video and verifies its checksum', () async {
      await repoAna.publish(request('c1'));
      final dest = '${tmp.path}/out/c1.mp4';
      final clip = await repoAna.download('team-a/c1', destinationPath: dest);
      expect(clip.title, 'Clip c1');
      expect(File(dest).readAsStringSync(), 'video-bytes-c1');
    });

    test('a corrupted download is rejected and deleted', () async {
      await repoAna.publish(request('c1'));
      storage.corrupt('team-a', 'c1.mp4');
      final dest = '${tmp.path}/out/c1.mp4';
      await expectLater(
        repoAna.download('team-a/c1', destinationPath: dest),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.corrupted)),
      );
      expect(File(dest).existsSync(), isFalse);
    });

    test('an unknown id is not found', () async {
      await expectLater(
        repoAna.download('team-a/nope', destinationPath: '${tmp.path}/x.mp4'),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.notFound)),
      );
    });
  });

  group('import into the local library', () {
    test('creates a session, a tagged clip with the original author, and marks it downloaded', () async {
      await repoAna.publish(request('c1'));
      final dbLuis = LibraryDatabase(NativeDatabase.memory());
      addTearDown(dbLuis.close);
      final repoLuis = repoFor(dbLuis);
      await repoLuis.refresh();
      final importer = PublicClipImporter(
        db: dbLuis,
        repository: repoLuis,
        libraryRoot: () async => '${tmp.path}/luis-library',
      );
      final clip = (await repoLuis.list()).single;
      final localId = await importer.import(
        clip,
        sessionName: 'Pública del club · Senior',
        templateName: 'Biblioteca pública del club',
        clubId: 'club-1',
        teamId: 'team-b',
      );

      final local = (await dbLuis.clip(localId))!;
      expect((local.title, local.authorName, local.authorRole, local.trimStartMs), ('Clip c1', 'Ana Ruiz', ClubRole.headCoach, 1000));
      expect(File(local.filePath).existsSync(), isTrue);
      final session = (await dbLuis.session(local.sessionId))!;
      expect((session.name, session.clubId, session.teamId), ('Pública del club · Senior', 'club-1', 'team-b'));
      final entry = (await dbLuis.watchSessionClips(session.id).first).single;
      expect(entry.tagIds, hasLength(1));
      final link = (await dbLuis.select(dbLuis.clipTags).get()).single;
      expect((link.authorName, link.authorRole), ('Ana Ruiz', ClubRole.headCoach));
      expect((await repoLuis.list()).single.downloaded, isTrue);

      // Importing again does not download or duplicate it.
      final downloads = storage.downloadCalls;
      final again = await importer.import(
        (await repoLuis.list()).single,
        sessionName: 'x',
        templateName: 'y',
        clubId: 'club-1',
      );
      expect(again, localId);
      expect(storage.downloadCalls, downloads);
      expect(await dbLuis.allClipEntries(), hasLength(1));
    });
  });

  group('refresh vs publish race', () {
    test('a refresh that listed before the upload does not drop the new publication', () async {
      final gated = _GatedStorage();
      storage = gated;
      final repo = repoFor(dbAna);
      final gate = Completer<void>();
      gated.gate = gate;
      final refresh = repo.refresh(); // lists an empty folder, then waits
      final publish = repo.publish(request('c1'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      gate.complete();
      await Future.wait([refresh, publish]);
      expect((await repo.list()).map((c) => c.id), ['team-a/c1']);
      await repo.refresh();
      expect((await repo.list()).map((c) => c.id), ['team-a/c1']);
    });
  });

  group('author id', () {
    test('metas v1 with a raw device id stay readable and never expose it', () async {
      await repoAna.publish(request('c1'));
      final meta = jsonDecode(storage.textOf('team-a', 'c1.meta.json')!) as Map<String, dynamic>;
      meta['author'] = {'name': 'Ana Ruiz', 'role': 'headCoach', 'deviceId': 'DEV-ANA'}; // v1 shape
      storage.plantFile('team-b', 'old.mp4', [1, 2, 3]);
      storage.plantFile('team-b', 'old.meta.json', utf8.encode(jsonEncode({...meta, 'clipId': 'old'})));
      final dbLuis = LibraryDatabase(NativeDatabase.memory());
      addTearDown(dbLuis.close);
      final repoLuis = repoFor(dbLuis);
      await repoLuis.refresh();
      final old = (await repoLuis.list()).firstWhere((c) => c.id == 'team-b/old');
      expect(old.authorDeviceId, PublishedMeta.opaqueAuthorId('DEV-ANA'));
      expect(old.authorDeviceId, isNot('DEV-ANA'));
      expect(repoLuis.canUnpublish(old, _ana), isTrue);
      expect(repoLuis.canUnpublish(old, _luis), isFalse);
    });
  });

  group('import guards', () {
    test('does not reuse an own session with the same name, and a double tap imports once', () async {
      await repoAna.publish(request('c1'));
      final dbLuis = LibraryDatabase(NativeDatabase.memory());
      addTearDown(dbLuis.close);
      final repoLuis = repoFor(dbLuis);
      await repoLuis.refresh();
      final own = await dbLuis.createSession(name: 'Pública', type: SessionType.training, clubId: 'club-1');
      final importer = PublicClipImporter(db: dbLuis, repository: repoLuis, libraryRoot: () async => '${tmp.path}/lib');
      final clip = (await repoLuis.list()).single;
      Future<String> go() => importer.import(clip, sessionName: 'Pública', templateName: 't', clubId: 'club-1');
      final ids = await Future.wait([go(), go()]);
      expect(ids[0], ids[1]);
      expect(storage.downloadCalls, 1);
      final entries = await dbLuis.allClipEntries();
      expect(entries, hasLength(1));
      expect(entries.single.clip.sessionId, isNot(own.id));
      expect(entries.single.clip.sessionId, PublicClipImporter.sessionIdFor(clip, 'Pública', 'club-1'));
    });
  });

  group('folder link', () {
    test('parses links and codes', () {
      expect(PublicFolderService.parseFolderId('https://drive.google.com/drive/folders/1AbC_dEf-ghIJKlmn?usp=sharing'), '1AbC_dEf-ghIJKlmn');
      expect(PublicFolderService.parseFolderId('https://drive.google.com/drive/u/0/folders/1AbC_dEf-ghIJKlmn'), '1AbC_dEf-ghIJKlmn');
      expect(PublicFolderService.parseFolderId('https://drive.google.com/open?id=1AbC_dEf-ghIJKlmn'), '1AbC_dEf-ghIJKlmn');
      expect(PublicFolderService.parseFolderId('  1AbC_dEf-ghIJKlmn '), '1AbC_dEf-ghIJKlmn');
      expect(PublicFolderService.parseFolderId('hola'), isNull);
      expect(PublicFolderService.parseFolderId(''), isNull);
    });

    test('links a reachable folder, refuses an unreachable one, and unlinks', () async {
      final club = await dbAna.seedDefaultClub(const ClubSeed(clubName: 'CB Norte'));
      final service = PublicFolderService(db: dbAna, storage: storage);
      await service.linkExisting(club.id, storage.rootId);
      var row = (await dbAna.select(dbAna.clubs).get()).single;
      expect((row.publicFolderId, row.publicFolderName), (storage.rootId, 'Club público'));

      await expectLater(
        service.linkFromInput(club.id, 'AAAAAAAAAAAAAAAAAA'),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.notFound)),
      );
      await expectLater(service.linkFromInput(club.id, 'no es un enlace'), throwsA(isA<ClubPublicException>()));
      row = (await dbAna.select(dbAna.clubs).get()).single;
      expect(row.publicFolderId, storage.rootId, reason: 'a failed link keeps the current one');

      await service.unlink(club.id);
      row = (await dbAna.select(dbAna.clubs).get()).single;
      expect(row.publicFolderId, isNull);
    });

    test('switching folder forgets the cached publications of the old one', () async {
      final club = await dbAna.seedDefaultClub(const ClubSeed(clubName: 'CB Norte'));
      final service = PublicFolderService(db: dbAna, storage: storage);
      await service.linkExisting(club.id, storage.rootId);
      final repo = DriveClubPublishRepository(
        db: dbAna,
        storage: storage,
        clubId: club.id,
        rootFolderId: storage.rootId,
        retryDelay: Duration.zero,
      );
      await repo.publish(request('c1'));
      expect(await repo.list(), hasLength(1));
      final other = await storage.createRootFolder('Otra');
      await service.linkExisting(club.id, other.id);
      expect(await repo.list(), isEmpty);
    });
  });
}

/// A storage whose uploads fail after [okUploads] successes.
class _FailingAfter extends FakePublicStorage {
  _FailingAfter({required this.okUploads});
  int okUploads;

  @override
  Future<String> upload({required String path, required String name, required String mimeType, required String parentId}) {
    if (okUploads-- <= 0) throw const ClubPublicException(ClubPublicErrorKind.unknown, 'boom');
    return super.upload(path: path, name: name, mimeType: mimeType, parentId: parentId);
  }
}

/// Storage whose first folder lookup waits on [gate] after computing its answer (a slow listing).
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
