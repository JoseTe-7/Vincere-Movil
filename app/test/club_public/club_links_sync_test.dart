import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club_public/data/club_links_json.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/data/published_meta.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'fake_public_storage.dart';

const _mp4 = 'video/mp4';
const _pdf = 'application/pdf';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late FakePublicStorage storage;
  late LibraryDatabase db;

  DriveClubPublishRepository repo({int maxCalls = 400, Set<String> Function()? priority}) => DriveClubPublishRepository(
        db: db,
        storage: storage,
        clubId: 'club-1',
        rootFolderId: storage.rootId,
        retries: 0,
        retryDelay: Duration.zero,
        maxCalls: maxCalls,
        priorityTeamIds: priority,
        now: () => DateTime.utc(2026, 11, 3, 10),
        thumbnailMaker: (_, _) async => null,
      );

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('vh_links_');
    storage = FakePublicStorage();
    db = LibraryDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  ContentLinkEntry entry(String from, String to) =>
      ContentLinkEntry.of(fromId: from, toId: to, kind: 'video', createdAt: DateTime.utc(2026, 3));

  String plant(String folder, List<ContentLinkEntry> links) => storage.addFile(folder, ClubLinksFile.fileName,
      mime: 'application/json', bytes: utf8.encode(ClubLinksFile.encode(links)));

  List<String> idsIn(String folder) => [
        for (final t in storage.textsIn(folder, ClubLinksFile.fileName))
          for (final l in ClubLinksFile.parse(t)) l.id,
      ];

  /// A team video in `Equipos/Juvenil A/Partidos` and a document next to it.
  Future<({String folder, String video, String doc})> seedTeam() async {
    final equipos = storage.addFolder(storage.rootId, 'Equipos');
    final team = storage.addFolder(equipos, 'Juvenil A');
    final folder = storage.addFolder(team, 'Partidos');
    final video = storage.addFile(folder, 'v.mp4', mime: _mp4);
    final doc = storage.addFile(folder, 'd.pdf', mime: _pdf);
    return (folder: folder, video: 'drive:$video', doc: 'drive:$doc');
  }

  Future<void> add(DriveClubPublishRepository r, String from, String to) =>
      r.addLink(fromId: from, toId: to, kind: 'video');

  test('decode tells a damaged file from an empty one', () {
    expect(ClubLinksFile.decode('').damaged, isFalse);
    expect(ClubLinksFile.decode('{"schema":1,"links":[]}').damaged, isFalse);
    expect(ClubLinksFile.decode('{"schema":1,"links":[').damaged, isTrue);
    expect(ClubLinksFile.decode('{"schema":2,"links":[]}').damaged, isTrue);
    expect(ClubLinksFile.decode('{"links":[{"fromId":1}]}').damaged, isTrue);
  });

  test('a damaged _links.json is never overwritten and the failure is visible', () async {
    final s = await seedTeam();
    storage.addFile(s.folder, ClubLinksFile.fileName, bytes: utf8.encode('{"links":['));
    final r = repo();
    await r.refresh();
    await expectLater(add(r, s.doc, s.video), throwsA(isA<ClubPublicException>()));
    expect(storage.textsIn(s.folder, ClubLinksFile.fileName), ['{"links":[']);
    expect(await db.linksOf(s.video), isEmpty);
  });

  test('every _links.json of the folder is read, merged and left as one', () async {
    final s = await seedTeam();
    final a = entry('x', 'y');
    final b = entry('z', 'w');
    plant(s.folder, [a]);
    plant(s.folder, [b]);
    final r = repo();
    await r.refresh();
    expect((await db.linksOf('y')).length, 1);
    expect((await db.linksOf('w')).length, 1);
    await add(r, s.doc, s.video);
    expect(storage.textsIn(s.folder, ClubLinksFile.fileName), hasLength(1));
    expect(idsIn(s.folder).toSet(), {a.id, b.id, ContentLinkEntry.idOf(s.doc, s.video, 'video')});
  });

  test('a copy written by another device while writing is merged, not lost', () async {
    final s = await seedTeam();
    final other = entry('other', 'device');
    final r = repo();
    await r.refresh();
    storage.afterUpload = () => plant(s.folder, [other]);
    await add(r, s.doc, s.video);
    expect(storage.textsIn(s.folder, ClubLinksFile.fileName), hasLength(1));
    expect(idsIn(s.folder).toSet(), {other.id, ContentLinkEntry.idOf(s.doc, s.video, 'video')});
  });

  test('removeLink after a restart finds the subfolder and the removal stays', () async {
    final s = await seedTeam();
    final first = repo();
    await first.refresh();
    await add(first, s.doc, s.video);
    final id = ContentLinkEntry.idOf(s.doc, s.video, 'video');
    expect((await db.linkById(id))!.folderId, s.folder);

    await repo().removeLink(id);
    expect(idsIn(s.folder), isEmpty);
    expect(await db.linkById(id), isNull);
    await repo().refresh();
    expect(await db.linkById(id), isNull);

    final again = repo();
    await again.refresh();
    await add(again, s.doc, s.video);
    await repo().refresh();
    expect(idsIn(s.folder), [id]);
    expect(await db.linkById(id), isNotNull);
  });

  test('a copy that cannot be trashed (not the owner) does not bring a removed link back', () async {
    final s = await seedTeam();
    final r = repo();
    await r.refresh();
    await add(r, s.doc, s.video);
    final id = ContentLinkEntry.idOf(s.doc, s.video, 'video');
    storage.trashFail = const ClubPublicException(ClubPublicErrorKind.noPermission, '403');
    await r.removeLink(id);
    expect(storage.textsIn(s.folder, ClubLinksFile.fileName).length, 2);
    await repo().refresh();
    expect(await db.linkById(id), isNull);
  });

  test('a trash or upload failure is reported and the local link stays', () async {
    final s = await seedTeam();
    final r = repo();
    await r.refresh();
    await add(r, s.doc, s.video);
    final id = ContentLinkEntry.idOf(s.doc, s.video, 'video');
    storage.trashFail = const ClubPublicException(ClubPublicErrorKind.offline);
    await expectLater(r.removeLink(id), throwsA(isA<ClubPublicException>()));
    storage.trashFail = null;
    storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.offline);
    await expectLater(r.removeLink(id), throwsA(isA<ClubPublicException>()));
    expect(await db.linkById(id), isNotNull);
  });

  test('a refresh drops the links no longer in the folder file, only when it was read whole', () async {
    final s = await seedTeam();
    final a = entry('x', 'y');
    final file = plant(s.folder, [a]);
    await repo().refresh();
    expect(await db.linkById(a.id), isNotNull);

    await storage.trash(file);
    final damaged = storage.addFile(s.folder, ClubLinksFile.fileName, bytes: utf8.encode('nope'));
    await repo().refresh();
    expect(await db.linkById(a.id), isNotNull);

    await storage.trash(damaged);
    plant(s.folder, []);
    await repo().refresh();
    expect(await db.linkById(a.id), isNull);
  });

  test('a refresh drops the links of a folder whose _links.json is gone', () async {
    final s = await seedTeam();
    final a = entry('x', 'y');
    final file = plant(s.folder, [a]);
    await repo().refresh();
    await storage.trash(file);
    await repo().refresh();
    expect(await db.linkById(a.id), isNull);
  });

  test('homonymous subfolders of two teams are different collections, the same on every device', () async {
    final equipos = storage.addFolder(storage.rootId, 'Equipos');
    final files = <String, List<String>>{};
    for (final (id, name) in [('t-a', 'Juvenil A'), ('t-b', 'Cadete B')]) {
      await db.insertTeam(id: id, name: name, category: 'Juvenil', clubId: 'club-1');
      final folder = storage.addFolder(storage.addFolder(equipos, name), 'Partidos');
      final v1Meta = jsonEncode({
        'format': PublishedMeta.format,
        'schema': 1,
        'clipId': 'm$id',
        'title': 'Meta',
        'collection': {'name': 'Final', 'kind': 'session'},
      });
      storage.addFile(folder, 'm.meta.json', bytes: utf8.encode(v1Meta));
      files[id] = [
        'drive:${storage.addFile(folder, 'a.mp4', mime: _mp4)}',
        'drive:${storage.addFile(folder, 'd.pdf', mime: _pdf)}',
        'drive:${storage.addFile(folder, 'm.mp4', mime: _mp4)}',
      ];
    }
    Future<Map<String, String?>> collections(DriveClubPublishRepository r) async =>
        {for (final c in await r.list()) c.id: c.collectionId};

    final r = repo();
    await r.refresh();
    final first = await collections(r);
    final [va, da, ma] = files['t-a']!;
    final [vb, db_, mb] = files['t-b']!;
    expect(first[va], isNotNull);
    expect(first[va], first[da]);
    expect(first[vb], first[db_]);
    expect(first[va], isNot(first[vb]));
    expect(first[ma], isNot(first[mb]));

    await r.refresh();
    expect(await collections(r), first);

    // A row cached with the old, name-based id is rewritten.
    await (db.update(db.publishedClips)..where((p) => p.id.equals(va)))
        .write(const PublishedClipsCompanion(collectionId: Value('old')));
    await r.refresh();
    expect((await collections(r))[va], first[va]);

    // Another device, with its own database.
    final db2 = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final other = DriveClubPublishRepository(db: db2, storage: storage, clubId: 'club-1', rootFolderId: storage.rootId, retries: 0);
    await other.refresh();
    expect(await collections(other), first);
  });

  group('team folder without a local team', () {
    test('stays team scoped (also with a v1 meta) and its links never go to the club folder', () async {
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final folder = storage.addFolder(equipos, 'Desconocido');
      storage.addFile(folder, 'a.mp4', mime: _mp4);
      storage.addFile(folder, 'a.meta.json',
          bytes: utf8.encode(jsonEncode({'format': PublishedMeta.format, 'schema': 1, 'clipId': 'a', 'title': 'Meta'})));
      final raw = storage.addFile(folder, 'b.mp4', mime: _mp4);
      await repo().refresh();
      await repo().refresh();
      final all = await repo().list();
      expect(all.length, 2);
      for (final c in all) {
        expect((c.scope, c.teamId, c.teamName), (PublishScope.team, null, 'Desconocido'));
      }
      // A new instance that has not walked the tree: it cannot tell the folder, so it fails.
      await expectLater(add(repo(), 'drive:$raw', 'x'), throwsA(isA<ClubPublicException>()));
      expect(await storage.findFolder(storage.rootId, 'Compartido_Club'), isNull);
    });
  });

  group('incremental indexing', () {
    Future<Set<String>> seed30() async {
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final ids = <String>{};
      for (var i = 0; i < 30; i++) {
        final name = 'Equipo ${i.toString().padLeft(2, '0')}';
        await db.insertTeam(id: 't$i', name: name, category: 'Juvenil', clubId: 'club-1');
        final team = storage.addFolder(equipos, name);
        for (final sub in ['Partidos', 'Entrenamientos', 'Documentos']) {
          ids.add('drive:${storage.addFile(storage.addFolder(team, sub), '$sub.mp4', mime: _mp4)}');
        }
      }
      return ids;
    }

    Future<Set<String>> listed(DriveClubPublishRepository r) async => {for (final c in await r.list()) c.id};

    test('successive refreshes cover what the budget left out and keep what was indexed', () async {
      final ids = await seed30();
      final r = repo(maxCalls: 30);
      var before = <String>{};
      for (var i = 0; i < 8; i++) {
        await r.refresh();
        final now = await listed(r);
        expect(now.containsAll(before), isTrue);
        before = now;
      }
      expect(before, ids);
    });

    test('also when every team is a priority one (administrator)', () async {
      final ids = await seed30();
      final r = repo(maxCalls: 20, priority: () => {for (var i = 0; i < 30; i++) 't$i'});
      for (var i = 0; i < 20; i++) {
        await r.refresh();
      }
      expect(await listed(r), ids);
    });

    test('after a restart the teams with nothing cached go first', () async {
      await seed30();
      for (var i = 0; i < 3; i++) {
        await repo(maxCalls: 70).refresh(); // a new instance every time: no cursor survives
      }
      expect({for (final c in await repo().list()) c.teamId}.length, 30);
    });
  });

  test('upsertPublishedAll updates in one go and keeps the local copy information', () async {
    PublishedClipRow row(String id, String title) => PublishedClipRow(
          id: id,
          clipId: id,
          clubId: 'club-1',
          title: title,
          tagsJson: '[]',
          publishedAt: DateTime.utc(2026),
          videoFileId: id,
          metaFileId: '',
          downloaded: false,
          kind: 'video',
          scope: 'club',
        );
    await db.upsertPublished(row('a', 'A'));
    await db.markPublishedDownloaded('a', localClipId: 'local', localPath: '/x');
    await db.replacePublishedSnapshot('club-1', [row('a', 'A2'), for (var i = 0; i < 1200; i++) row('n$i', 'N')]);
    final a = (await db.publishedById('a'))!;
    expect((a.title, a.downloaded, a.localClipId, a.localPath), ('A2', true, 'local', '/x'));
    expect((await db.publishedOf('club-1')).length, 1201);
  });
}
