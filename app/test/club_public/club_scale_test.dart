import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/club_public/data/club_folder_layout.dart';
import 'package:vincere_handball/features/club_public/data/club_links_json.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/data/public_storage.dart';
import 'package:vincere_handball/features/club_public/data/published_meta.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'fake_public_storage.dart';

const _ana = PublishActor(name: 'Ana Ruiz', role: ClubRole.headCoach, deviceId: 'DEV-ANA');
const _mp4 = 'video/mp4';
const _pdf = 'application/pdf';
const _gdoc = 'application/vnd.google-apps.document';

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

  Future<void> addTeam(String id, String name, {String? folderId, String? folderName}) async {
    await db.insertTeam(id: id, name: name, category: 'Juvenil', clubId: 'club-1');
    if (folderId != null || folderName != null) {
      await (db.update(db.teams)..where((t) => t.id.equals(id))).write(
        TeamsCompanion(driveFolderId: Value(folderId), driveFolderName: Value(folderName)),
      );
    }
  }

  ShareRequest share(String clipId, PublishScope scope, {String? teamId}) {
    final f = File('${tmp.path}/$clipId.mp4')..writeAsStringSync('bytes-$clipId');
    return ShareRequest(
      clipId: clipId,
      filePath: f.path,
      title: 'Clip $clipId',
      author: _ana,
      scope: scope,
      teamId: teamId,
      teamName: teamId == null ? null : 'Juvenil A',
    );
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('vh_scale_');
    storage = FakePublicStorage();
    db = LibraryDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  group('PublishedMeta v2', () {
    PublishedMeta meta({PublishScope? scope, String? kind, String? mime, String? teamId}) => PublishedMeta(
          clipId: 'c1',
          teamKey: 'team-a',
          teamId: teamId,
          title: 'T',
          publishedAt: DateTime.utc(2026, 1, 1),
          videoFileName: 'c1.mp4',
          scope: scope,
          kind: kind,
          mime: mime,
        );

    test('writes schema 2 with the additive fields and reads them back', () {
      final m = meta(scope: PublishScope.resource, kind: 'video', mime: _mp4);
      final j = jsonDecode(m.toJsonString()) as Map<String, dynamic>;
      expect(j['schema'], 2);
      expect((j['scope'], j['kind'], j['mime']), ('resource', 'video', _mp4));
      final back = PublishedMeta.tryParse(m.toJsonString(), teamKey: 'x')!;
      expect((back.scope, back.kind, back.mime), (PublishScope.resource, 'video', _mp4));
    });

    test('a v1 meta still parses (no scope, no kind) and a meta without the fields omits them', () {
      final v1 = jsonEncode({'format': PublishedMeta.format, 'schema': 1, 'clipId': 'c1', 'title': 'T'});
      final m = PublishedMeta.tryParse(v1, teamKey: 'team-a')!;
      expect((m.scope, m.kind, m.mime), (null, null, null));
      final out = jsonDecode(meta().toJsonString()) as Map<String, dynamic>;
      expect(out.containsKey('scope'), isFalse);
    });

    test('an app that only knows schema 1 would skip it; a newer schema is skipped by this one', () {
      final v3 = jsonEncode({'format': PublishedMeta.format, 'schema': 3, 'clipId': 'c1', 'title': 'T'});
      expect(PublishedMeta.tryParse(v3, teamKey: 'k'), isNull);
      // The rule older apps apply (schema > theirs -> null) is what makes them fall back to a loose file.
      expect(PublishedMeta.currentSchema > 1, isTrue);
    });

    test('unknown scope/kind values are ignored, not fatal', () {
      final t = jsonEncode({'format': PublishedMeta.format, 'schema': 2, 'clipId': 'c', 'title': 'T', 'scope': 'galaxy', 'kind': 'hologram'});
      final m = PublishedMeta.tryParse(t, teamKey: 'k')!;
      expect((m.scope, m.kind), (null, null));
    });

    test('precedence: meta scope > path > team id > club', () {
      expect(PublishedMeta.resolveScope(meta: PublishScope.resource, path: PublishScope.team, teamId: 't'), PublishScope.resource);
      expect(PublishedMeta.resolveScope(path: PublishScope.club, teamId: 't'), PublishScope.club);
      expect(PublishedMeta.resolveScope(teamId: 't'), PublishScope.team);
      expect(PublishedMeta.resolveScope(teamId: ''), PublishScope.club);
      expect(PublishedMeta.resolveScope(), PublishScope.club);
    });
  });

  group('PublicFile.kind', () {
    test('video, pdf, google doc, image; anything else is not listed', () {
      PublicFile f(String? m, {bool folder = false}) => PublicFile(id: 'i', name: 'n', mimeType: m, isFolder: folder);
      expect(f(_mp4).kind, 'video');
      expect(f('video/quicktime').kind, 'video');
      expect(f(_pdf).kind, 'document');
      expect(f(_gdoc).kind, 'document');
      expect(f('image/png').kind, 'image');
      expect(f('text/plain').kind, isNull);
      expect(f(null).kind, isNull);
      expect(f('application/vnd.google-apps.folder', folder: true).kind, isNull);
      expect(f(_gdoc).isGoogleDoc, isTrue);
    });
  });

  group('recursive index with inherited scope', () {
    test('Equipos/<team> -> team, Compartido_Club -> club, Recursos_y_Metodologia -> resource', () async {
      await addTeam('t-a', 'Juvenil A');
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final teamFolder = storage.addFolder(equipos, 'Juvenil A');
      final partidos = storage.addFolder(teamFolder, 'Partidos');
      final v1 = storage.addFile(partidos, 'final.mp4', mime: _mp4);
      final club = storage.addFolder(storage.rootId, 'Compartido_Club');
      final v2 = storage.addFile(club, 'charla.mp4', mime: _mp4);
      final res = storage.addFolder(storage.rootId, 'Recursos_y_Metodologia');
      final d1 = storage.addFile(res, 'defensa 6-0.pdf', mime: _pdf);
      final other = storage.addFolder(storage.rootId, 'Suelto');
      final v3 = storage.addFile(other, 'x.mp4', mime: _mp4);

      final result = await repo().refresh();
      expect(result.truncated, isFalse);
      final byId = {for (final c in await repo().list()) c.id: c};
      expect(byId['drive:$v1']!.scope, PublishScope.team);
      expect(byId['drive:$v1']!.teamId, 't-a');
      expect(byId['drive:$v1']!.collectionName, 'Partidos');
      expect(byId['drive:$v2']!.scope, PublishScope.club);
      expect(byId['drive:$v2']!.collectionName, isNull);
      expect(byId['drive:$d1']!.scope, PublishScope.resource);
      expect(byId['drive:$v3']!.scope, PublishScope.club);
      expect(storage.downloadCalls, 0);
      expect(storage.readBytesCalls, 0);
    });

    test('team folder matched by driveFolderId even when renamed, and by driveFolderName', () async {
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final renamed = storage.addFolder(equipos, 'Cadete B (nuevo nombre)');
      final byName = storage.addFolder(equipos, 'Infantil_ñ');
      await addTeam('t-b', 'Cadete B', folderId: renamed, folderName: 'Cadete B');
      await addTeam('t-i', 'Infantil Ñ', folderName: 'infantil n');
      final a = storage.addFile(renamed, 'a.mp4', mime: _mp4);
      final b = storage.addFile(byName, 'b.mp4', mime: _mp4);
      await repo().refresh();
      final byId = {for (final c in await repo().list()) c.id: c};
      expect(byId['drive:$a']!.teamId, 't-b');
      expect(byId['drive:$b']!.teamId, 't-i');
    });

    test('documents: pdf and Google Doc listed with link, image too; no download; json and thumbs skipped', () async {
      final res = storage.addFolder(storage.rootId, 'Recursos_y_Metodologia');
      final pdf = storage.addFile(res, 'plan.pdf', mime: _pdf, webViewLink: 'https://drive.google.com/file/d/p/view');
      final doc = storage.addFile(res, 'Ficha rival', mime: _gdoc, webViewLink: 'https://docs.google.com/document/d/g/edit');
      final doc2 = storage.addFile(res, 'Sin enlace', mime: _gdoc);
      final img = storage.addFile(res, 'pizarra.png', mime: 'image/png');
      storage.addFile(res, 'x.thumb.jpg', mime: 'image/jpeg');
      storage.addFile(res, '_links.json', mime: 'application/json', bytes: utf8.encode('{"schema":1,"links":[]}'));
      storage.addFile(res, 'datos.csv', mime: 'text/csv');
      await repo().refresh();
      final byId = {for (final c in await repo().list()) c.id: c};
      expect(byId.keys.toSet(), {'drive:$pdf', 'drive:$doc', 'drive:$doc2', 'drive:$img'});
      expect((byId['drive:$pdf']!.kind, byId['drive:$pdf']!.title), ('document', 'plan'));
      expect(byId['drive:$pdf']!.webViewLink, 'https://drive.google.com/file/d/p/view');
      expect(byId['drive:$doc']!.title, 'Ficha rival');
      expect(byId['drive:$doc']!.mimeType, _gdoc);
      expect(byId['drive:$doc2']!.webViewLink, 'https://docs.google.com/document/d/$doc2/edit');
      expect(byId['drive:$img']!.kind, 'image');
      expect(storage.downloadCalls + storage.readBytesCalls, 0);
      final onlyDocs = await repo().list(const PublicFilter(kind: 'document'));
      expect(onlyDocs.length, 3);
      expect((await repo().list(const PublicFilter(scope: PublishScope.resource))).length, 4);
    });

    test('old rows stay: published/ (with its meta) is still read and keeps its scope', () async {
      final r = repo();
      final clip = share('c1', PublishScope.team, teamId: 't-a');
      // Legacy publication via publish(): goes to published/<team>
      await r.publish(PublishRequest(
        clipId: 'old',
        filePath: clip.filePath,
        title: 'Viejo',
        author: _ana,
        teamId: 't-a',
        teamName: 'Juvenil A',
      ));
      await r.publish(PublishRequest(clipId: 'oldc', filePath: clip.filePath, title: 'Viejo club', author: _ana));
      expect(storage.filesIn('t-a'), contains('old.meta.json'));
      final db2 = LibraryDatabase(NativeDatabase.memory());
      addTearDown(db2.close);
      final other = DriveClubPublishRepository(
        db: db2,
        storage: storage,
        clubId: 'club-1',
        rootFolderId: storage.rootId,
        retries: 0,
        retryDelay: Duration.zero,
      );
      await other.refresh();
      final byId = {for (final c in await other.list()) c.id: c};
      expect(byId['t-a/old']!.scope, PublishScope.team);
      expect(byId['_club/oldc']!.scope, PublishScope.club);
      expect(byId['_club/oldc']!.kind, 'video');
    });

    test('a v1 meta next to a video in Compartido_Club indexes as club with the meta data', () async {
      final club = storage.addFolder(storage.rootId, 'Compartido_Club');
      final v = storage.addFile(club, 'a.mp4', mime: _mp4);
      final meta = jsonEncode({'format': PublishedMeta.format, 'schema': 1, 'clipId': 'a', 'title': 'Titulo meta', 'teamId': 't-z'});
      storage.addFile(club, 'a.meta.json', mime: 'application/json', bytes: utf8.encode(meta));
      await repo().refresh();
      final c = (await repo().list()).single;
      expect(c.id, 'drive:$v');
      expect(c.title, 'Titulo meta');
      // v1 meta has no scope: the path (Compartido_Club) decides before the team id.
      expect(c.scope, PublishScope.club);
    });

    test('a v2 meta scope wins over its folder', () async {
      final club = storage.addFolder(storage.rootId, 'Compartido_Club');
      storage.addFile(club, 'a.mp4', mime: _mp4);
      final m = PublishedMeta(
        clipId: 'a',
        teamKey: 'k',
        title: 'M',
        publishedAt: DateTime.utc(2026),
        videoFileName: 'a.mp4',
        scope: PublishScope.resource,
      );
      storage.addFile(club, 'a.meta.json', mime: 'application/json', bytes: utf8.encode(m.toJsonString()));
      await repo().refresh();
      expect((await repo().list()).single.scope, PublishScope.resource);
    });

    test('shortcut cycles and repeated folders do not loop; pagination is counted', () async {
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final team = storage.addFolder(equipos, 'Juvenil A');
      storage.addFolderShortcut(team, 'volver', equipos);
      storage.addFolderShortcut(team, 'raiz', storage.rootId);
      storage.addFile(team, 'a.mp4', mime: _mp4);
      storage.pageSize = 1;
      final result = await repo().refresh();
      expect(result.indexed, 1);
      expect(result.truncated, isFalse);
      expect(storage.childrenCalls, 3); // root, Equipos, team
      expect(storage.pageCalls, greaterThan(storage.childrenCalls));
    });

    test('depth and call limits are configurable and reported', () async {
      var parent = storage.rootId;
      for (var i = 0; i < 5; i++) {
        parent = storage.addFolder(parent, 'n$i');
        storage.addFile(parent, 'v$i.mp4', mime: _mp4);
      }
      final shallow = DriveClubPublishRepository(
        db: db,
        storage: storage,
        clubId: 'club-1',
        rootFolderId: storage.rootId,
        retries: 0,
        maxDepth: 2,
      );
      final r = await shallow.refresh();
      expect(r.truncated, isTrue);
      expect(r.indexed, 2);
      final few = await repo(maxCalls: 3).refresh();
      expect(few.truncated, isTrue);
    });

    test('a team folder without access is reported, not fatal; the rest is indexed', () async {
      await addTeam('t-a', 'Juvenil A');
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final a = storage.addFolder(equipos, 'Juvenil A');
      final b = storage.addFolder(equipos, 'Senior');
      storage.addFile(a, 'a.mp4', mime: _mp4);
      storage.addFile(b, 'b.mp4', mime: _mp4);
      storage.folderFailures[b] = const ClubPublicException(ClubPublicErrorKind.noPermission, '403');
      final result = await repo().refresh();
      expect(result.noAccess, ['Senior']);
      expect(result.indexed, 1);
    });

    test('the second refresh reuses rows and never reads a meta again', () async {
      final club = storage.addFolder(storage.rootId, 'Compartido_Club');
      storage.addFile(club, 'a.mp4', mime: _mp4);
      final m = PublishedMeta(clipId: 'a', teamKey: 'k', title: 'M', publishedAt: DateTime.utc(2026), videoFileName: 'a.mp4');
      storage.addFile(club, 'a.meta.json', mime: 'application/json', bytes: utf8.encode(m.toJsonString()));
      storage.addFile(club, 'doc.pdf', mime: _pdf, modified: DateTime.utc(2026, 2));
      await repo().refresh();
      expect(storage.readTextCalls, 1);
      await repo().refresh();
      expect(storage.readTextCalls, 1);
      expect((await repo().list()).length, 2);
    });
  });

  group('30 teams', () {
    Future<List<String>> seed() async {
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final club = storage.addFolder(storage.rootId, 'Compartido_Club');
      storage.addFile(club, 'club.mp4', mime: _mp4);
      final res = storage.addFolder(storage.rootId, 'Recursos_y_Metodologia');
      storage.addFile(res, 'guia.pdf', mime: _pdf);
      final teamFolders = <String>[];
      for (var i = 0; i < 30; i++) {
        final name = 'Equipo ${i.toString().padLeft(2, '0')}';
        await addTeam('t$i', name);
        final f = storage.addFolder(equipos, name);
        teamFolders.add(f);
        for (final sub in ['Partidos', 'Entrenamientos', 'Documentos']) {
          final s = storage.addFolder(f, sub);
          storage.addFile(s, '$sub.mp4', mime: _mp4);
        }
      }
      return teamFolders;
    }

    test('initial load stays within the default call budget and finds everything', () async {
      await seed();
      final result = await repo().refresh();
      expect(result.truncated, isFalse);
      expect(result.indexed, 92);
      expect(storage.childrenCalls, lessThanOrEqualTo(400));
      expect(storage.readTextCalls, 0);
      expect(storage.downloadCalls, 0);
    });

    test('with a tight budget the active team, Compartido and Recursos come first', () async {
      final teamFolders = await seed();
      // root + Compartido + Recursos + Equipos + active team (+3 subfolders) = 9 listings
      final result = await repo(maxCalls: 9, priority: () => {'t17'}).refresh();
      expect(result.truncated, isTrue);
      final byId = {for (final c in await repo().list()) c.title: c};
      expect(byId.containsKey('club'), isTrue);
      expect(byId.containsKey('guia'), isTrue);
      final active = (await repo().list()).where((c) => c.teamId == 't17').length;
      expect(active, 3);
      expect(storage.listedOrder.take(4).toList().contains(teamFolders[17]), isFalse); // root, club, res, equipos first
      expect(storage.listedOrder.indexOf(teamFolders[17]), lessThan(storage.listedOrder.indexOf(teamFolders[0])));
    });
  });

  group('share by scope', () {
    test('team -> Equipos/<driveFolderName>, indexed at once, remembered in the team row', () async {
      await addTeam('t-a', 'Juvenil A');
      final clip = await repo().share(share('c1', PublishScope.team, teamId: 't-a'));
      expect(clip.scope, PublishScope.team);
      expect(clip.teamId, 't-a');
      expect(clip.kind, 'video');
      final team = (await db.allTeams()).single;
      expect(team.driveFolderName, 'Juvenil A');
      final equipos = (await storage.findFolder(storage.rootId, 'Equipos'))!;
      final folder = (await storage.findFolder(equipos.id, 'Juvenil A'))!;
      expect(team.driveFolderId, folder.id);
      final names = [for (final f in (await storage.listChildren(folder.id)).children) f.name];
      expect(names, containsAll(['c1.mp4', 'c1.meta.json']));
      expect(await storage.findFolder(storage.rootId, 'published'), isNull);
      expect((await repo().list()).single.id, startsWith('drive:'));
    });

    test('club -> Compartido_Club and resource -> Recursos_y_Metodologia', () async {
      final c = await repo().share(share('c2', PublishScope.club));
      final r = await repo().share(share('c3', PublishScope.resource));
      expect((c.scope, r.scope), (PublishScope.club, PublishScope.resource));
      expect(await storage.findFolder(storage.rootId, ClubFolderLayout.clubFolder), isNotNull);
      final res = (await storage.findFolder(storage.rootId, ClubFolderLayout.resourcesFolder))!;
      expect([for (final f in (await storage.listChildren(res.id)).children) f.name], contains('c3.mp4'));
    });

    test('a refresh afterwards neither duplicates nor changes the shared row; sharing again replaces it', () async {
      await addTeam('t-a', 'Juvenil A');
      final first = await repo().share(share('c1', PublishScope.team, teamId: 't-a'));
      await repo().refresh();
      var all = await repo().list();
      expect(all.length, 1);
      expect(all.single.id, first.id);
      expect(all.single.scope, PublishScope.team);
      await repo().share(share('c1', PublishScope.team, teamId: 't-a'));
      all = await repo().list();
      expect(all.length, 1);
      expect(all.single.id, isNot(first.id));
      await repo().refresh();
      expect((await repo().list()).length, 1);
    });

    test('team scope without a team falls back to the club; unknown team is not found', () async {
      final c = await repo().share(share('c4', PublishScope.team));
      expect(c.scope, PublishScope.club);
      await expectLater(
        repo().share(share('c5', PublishScope.team, teamId: 'ghost')),
        throwsA(isA<ClubPublicException>().having((e) => e.kind, 'kind', ClubPublicErrorKind.notFound)),
      );
    });

    test('no permission inside a team folder names the team', () async {
      await addTeam('t-a', 'Juvenil A');
      final equipos = storage.addFolder(storage.rootId, 'Equipos');
      final f = storage.addFolder(equipos, 'Juvenil A');
      await (db.update(db.teams)..where((t) => t.id.equals('t-a'))).write(
        TeamsCompanion(driveFolderId: Value(f), driveFolderName: const Value('Juvenil A')),
      );
      storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.noPermission, '403');
      await expectLater(
        repo().share(share('c6', PublishScope.team, teamId: 't-a')),
        throwsA(isA<ClubPublicException>()
            .having((e) => e.kind, 'kind', ClubPublicErrorKind.noPermission)
            .having((e) => e.teamName, 'teamName', 'Juvenil A')),
      );
    });
  });

  group('_links.json', () {
    test('parse/encode round trip; damaged input yields nothing; ids are deterministic', () {
      final e = ContentLinkEntry.of(fromId: 'd', toId: 'v', kind: 'video', createdAt: DateTime.utc(2026), authorName: 'Ana');
      final back = ClubLinksFile.parse(ClubLinksFile.encode([e]));
      expect(back.single.id, e.id);
      expect((back.single.fromId, back.single.toId, back.single.kind, back.single.authorName), ('d', 'v', 'video', 'Ana'));
      expect(ClubLinksFile.parse('not json'), isEmpty);
      expect(ClubLinksFile.parse('{"links":[{"fromId":1}]}'), isEmpty);
      expect(ContentLinkEntry.idOf('d', 'v', 'video'), e.id);
    });

    test('the walk reads it (1 call) into ContentLinks and does not read it again', () async {
      final res = storage.addFolder(storage.rootId, 'Recursos_y_Metodologia');
      final link = ContentLinkEntry.of(fromId: 'drive:doc', toId: 'drive:vid', kind: 'video', createdAt: DateTime.utc(2026, 3), authorName: 'Ana');
      storage.addFile(res, '_links.json',
          mime: 'application/json', bytes: utf8.encode(ClubLinksFile.encode([link])), modified: DateTime.utc(2026, 3));
      await repo().refresh();
      expect(storage.readTextCalls, 1);
      final rows = await db.linksOf('drive:vid');
      expect(rows.single.id, link.id);
      expect(rows.single.fromId, 'drive:doc');
      expect((await db.linksOf('drive:doc')).length, 1);
      await repo().refresh();
      expect(storage.readTextCalls, 2); // a new instance has not seen it
      final same = repo();
      await same.refresh();
      await same.refresh();
      expect(storage.readTextCalls, 3);
    });

    test('addLink writes the folder file and the table; adding twice is one link; removeLink undoes both', () async {
      await addTeam('t-a', 'Juvenil A');
      final r = repo();
      final video = await r.share(share('c1', PublishScope.team, teamId: 't-a'));
      final res = await r.share(share('c9', PublishScope.resource));
      await r.addLink(fromId: res.id, toId: video.id, kind: 'video', authorName: 'Ana');
      await r.addLink(fromId: res.id, toId: video.id, kind: 'video', authorName: 'Ana');
      final resFolder = (await storage.findFolder(storage.rootId, ClubFolderLayout.resourcesFolder))!;
      final linksFiles = [for (final f in (await storage.listChildren(resFolder.id)).children) if (f.name == '_links.json') f];
      expect(linksFiles.length, 1);
      final entries = ClubLinksFile.parse(await storage.readText(linksFiles.single.id));
      expect(entries.length, 1);
      expect((entries.single.fromId, entries.single.toId), (res.id, video.id));
      expect((await db.linksOf(video.id)).length, 1);

      await r.removeLink(entries.single.id);
      expect(await db.linksOf(video.id), isEmpty);
      final after = [for (final f in (await storage.listChildren(resFolder.id)).children) if (f.name == '_links.json') f];
      expect(ClubLinksFile.parse(await storage.readText(after.single.id)), isEmpty);
    });
  });

  group('ClubFolderLayout', () {
    ClubFolderLayout layout() =>
        ClubFolderLayout(db: db, storage: storage, rootFolderId: storage.rootId, retries: 0, retryDelay: Duration.zero);

    test('norm and folderNameOf', () {
      expect(ClubFolderLayout.norm('Compartido Club'), ClubFolderLayout.norm('compartido_club'));
      expect(ClubFolderLayout.norm('Recursos y Metodología'), ClubFolderLayout.norm('recursos_y_metodologia'));
      expect(ClubFolderLayout.folderNameOf(' Juvenil / A \n'), 'Juvenil A');
      expect(ClubFolderLayout.folderNameOf('  '), 'Equipo');
    });

    test('prepareStructure creates everything in batches, remembers ids and is repeatable', () async {
      for (var i = 0; i < 9; i++) {
        await addTeam('t$i', 'Equipo $i');
      }
      await addTeam('dup', 'Equipo 1');
      final l = layout();
      final progress = <int>[];
      final res = await l.prepareStructure(await db.allTeams(), batchSize: 4, onProgress: (d, t) => progress.add(d));
      expect(res.prepared, 10);
      expect(res.failed, isEmpty);
      expect(res.error, isNull);
      expect(progress, [4, 8, 10]);
      final equipos = (await storage.findFolder(storage.rootId, 'Equipos'))!;
      final folders = await storage.listFolders(equipos.id);
      expect(folders.length, 10); // the duplicate name got its own folder
      final f0 = folders.firstWhere((f) => f.name == 'Equipo 0');
      expect([for (final f in await storage.listFolders(f0.id)) f.name]..sort(), ['Documentos', 'Entrenamientos', 'Partidos']);
      expect(await storage.findFolder(storage.rootId, 'Compartido_Club'), isNotNull);
      expect(await storage.findFolder(storage.rootId, 'Recursos_y_Metodologia'), isNotNull);
      final teams = await db.allTeams();
      expect(teams.every((t) => t.driveFolderId != null && t.driveFolderName != null), isTrue);
      expect({for (final t in teams) t.driveFolderId}.length, 10);
      final again = await layout().prepareStructure(teams);
      expect(again.prepared, 10);
      expect((await storage.listFolders(equipos.id)).length, 10);
    });

    test('ensureTeamFolder with a remembered id makes no request', () async {
      await addTeam('t-a', 'Juvenil A', folderId: 'known', folderName: 'Juvenil A');
      final before = storage.childrenCalls + storage.listCalls;
      final f = await layout().ensureTeamFolder((await db.allTeams()).single);
      expect(f.id, 'known');
      expect(storage.childrenCalls + storage.listCalls, before);
    });

    test('a failing team is reported and the others go on; losing the connection stops the run', () async {
      await addTeam('t1', 'Uno');
      await addTeam('t2', 'Dos');
      final res = await layout().prepareStructure(await db.allTeams(), batchSize: 1);
      expect(res.prepared, 2);
      storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.notConnected);
      final fail = await layout().prepareStructure(await db.allTeams());
      expect(fail.error?.kind, ClubPublicErrorKind.notConnected);
      expect(fail.prepared, 0);
    });
  });
}
