import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/analysis/data/mark_window.dart';
import 'package:vincere_handball/features/analysis/data/project_periods.dart';
import 'package:vincere_handball/features/analysis/domain/analysis_kind.dart';
import 'package:vincere_handball/features/analysis/domain/match_periods.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'generated/schema.dart';

/// Schema migrations of the library (SPEC §5.3).
///
/// After changing the tables: bump `schemaVersion`, add the step to `migration.onUpgrade`, then
/// run from `app/`:
///   dart run drift_dev schema dump lib/features/library/data/library_database.dart drift_schemas/library/
///   dart run drift_dev schema generate drift_schemas/library test/library/generated/
/// and add a test below that fills version N with data and checks it after the upgrade.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('the current schema version has a saved schema', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  test('a fresh install creates exactly the current schema', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.validateDatabaseSchema();
  });

  test('every saved version upgrades to the current schema', () async {
    for (final from in GeneratedHelper.versions) {
      final db = LibraryDatabase((await verifier.schemaAt(from)).newConnection());
      await verifier.migrateAndValidate(db, db.schemaVersion);
      await db.close();
    }
  });

  test('v1 → v2: categories become tags of their template and clips keep their label', () async {
    final schema = await verifier.schemaAt(1);
    final raw = schema.rawDatabase;
    const t = 1761825600; // 2025-10-30, seconds
    raw.execute(
      "INSERT INTO tag_templates (id, name, sport, built_in, schema_version) VALUES "
      "('builtin.football', NULL, 'football', 1, 1), ('mine', 'Mine', 'rugby', 0, 1)",
    );
    raw.execute(
      'INSERT INTO categories (id, template_id, name, color, position) VALUES '
      "('football.cat.attack', 'builtin.football', NULL, 1, 0), "
      "('football.cat.defense', 'builtin.football', NULL, 2, 1), "
      "('m.cat.press', 'mine', 'Press', 3, 0), "
      "('m.cat.attack', 'mine', 'Attack', 4, 1)",
    );
    raw.execute(
      'INSERT INTO tags (id, template_id, name, color, position) VALUES '
      "('football.tag.goal', 'builtin.football', NULL, 5, 0), "
      "('football.tag.shot', 'builtin.football', 'Tiro', 6, 1), "
      "('m.tag.try', 'mine', 'Try', 7, 0), "
      "('m.tag.attack', 'mine', 'attack', 8, 1)",
    );
    raw.execute(
      "INSERT INTO sessions (id, name, type, started_at, template_id) VALUES "
      "('s1', 'Final', 'match', $t, 'builtin.football'), ('s2', 'Training', 'training', $t, 'mine')",
    );
    for (final (id, session, category) in [
      ('c-cat', 's1', 'football.cat.attack'), // category only → it becomes the tag
      ('c-both', 's1', 'football.cat.defense'), // category and tag → keeps the tag
      ('c-none', 's1', null), // nothing
      ('c-press', 's2', 'm.cat.press'), // a user category
      ('c-same', 's2', 'm.cat.attack'), // a user category named like a tag of the template
    ]) {
      raw.execute(
        'INSERT INTO clips (id, session_id, request_id, requested_at, file_path, size_bytes, category_id, '
        'created_at, updated_at) VALUES (?, ?, ?, ?, ?, 10, ?, ?, ?)',
        [id, session, 'req-$id', t, '/f/$id.mp4', category, t, t],
      );
    }
    raw.execute("INSERT INTO clip_tags (clip_id, tag_id) VALUES ('c-both', 'football.tag.shot')");

    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    // Built-in template: the categories first, then the tags, ids, names and colours kept.
    final football = (await db.templateContent('builtin.football'))!;
    expect([for (final t in football.tags) (t.id, t.name, t.color, t.position)], [
      ('football.cat.attack', null, 1, 0),
      ('football.cat.defense', null, 2, 1),
      ('football.tag.goal', null, 5, 2),
      ('football.tag.shot', 'Tiro', 6, 3),
    ]);
    // User template: its categories after its tags; one named like a tag is not repeated.
    final mine = (await db.templateContent('mine'))!;
    expect([for (final t in mine.tags) (t.id, t.name)], [
      ('m.tag.try', 'Try'),
      ('m.tag.attack', 'attack'),
      ('m.cat.press', 'Press'),
    ]);

    Future<List<String>> tagsOf(String session, String clip) async =>
        (await db.watchSessionClips(session).first).firstWhere((e) => e.clip.id == clip).tagIds;
    expect(await tagsOf('s1', 'c-cat'), ['football.cat.attack']);
    expect(await tagsOf('s1', 'c-both'), ['football.tag.shot']);
    expect(await tagsOf('s1', 'c-none'), isEmpty);
    expect(await tagsOf('s2', 'c-press'), ['m.cat.press']);
    expect(await tagsOf('s2', 'c-same'), ['m.tag.attack']);

    // Every clip and its other fields survive the rebuilt table; the old table and column are gone.
    final clip = (await db.clip('c-both'))!;
    expect((clip.sessionId, clip.requestId, clip.filePath, clip.sizeBytes), ('s1', 'req-c-both', '/f/c-both.mp4', 10));
    expect(await db.usage(), (50, 5));
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table'").get();
    expect([for (final r in tables) r.read<String>('name')], isNot(contains('categories')));
    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.data.values.single, 1);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('foreign keys are enforced after opening', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(row.data.values.single, 1);
  });

  test('v5 → v6: club, owner and session teams are created; quick notes are dropped', () async {
    final schema = await verifier.schemaAt(5);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s1', 'S1', 'match', 1761825600)");
    raw.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s2', 'S2', 'training', 1761825700)");
    raw.execute(
      'INSERT INTO clips (id, session_id, request_id, requested_at, file_path, size_bytes, notes, created_at, updated_at) '
      "VALUES ('c1', 's1', 'r1', 1761825600, '/f/c1.mp4', 10, 'texto del clip', 1761825600, 1761825600)",
    );
    raw.execute("INSERT INTO clip_tags (clip_id, tag_id) VALUES ('c1', 't1')");
    raw.execute(
      'INSERT INTO clip_quick_notes (id, clip_id, kind, body, created_at) '
      "VALUES ('n1', 'c1', 'text', 'Buen bloqueo', 1761825600)",
    );
    final db = LibraryDatabase(
      schema.newConnection(),
      clubSeed: const ClubSeed(
        clubName: 'CB Norte',
        ownerName: 'Ana Ruiz',
        ownerAnalystId: 'ABC123XYZ456',
        teamBySession: {'s1': 'team-a'},
      ),
    );
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    final club = (await db.select(db.clubs).get()).single;
    expect(club.name, 'CB Norte');
    final coach = (await db.select(db.coachProfiles).get()).single;
    expect((coach.clubId, coach.fullName, coach.analystId), (club.id, 'Ana Ruiz', 'ABC123XYZ456'));
    final assignment = (await db.select(db.teamAssignments).get()).single;
    expect((assignment.coachId, assignment.teamId, assignment.role), (coach.id, null, ClubRole.clubAdmin));

    final s1 = (await db.session('s1'))!;
    final s2 = (await db.session('s2'))!;
    expect((s1.clubId, s1.teamId), (club.id, 'team-a'));
    expect((s2.clubId, s2.teamId), (club.id, null));

    // Existing clips keep their text notes and tags; authorship starts empty.
    final clip = (await db.clip('c1'))!;
    expect((clip.filePath, clip.notes, clip.authorName, clip.authorRole), ('/f/c1.mp4', 'texto del clip', null, null));
    expect((await db.select(db.clipTags).get()).single.eventId, isNull);
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table'").get();
    expect([for (final r in tables) r.read<String>('name')], isNot(contains('clip_quick_notes')));
  });

  test('v5 → v6 without a seed still creates a default club', () async {
    final schema = await verifier.schemaAt(5);
    schema.rawDatabase.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s1', 'S', 'match', 1761825600)");
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    final club = (await db.select(db.clubs).get()).single;
    expect(club.name, 'Mi club');
    expect((await db.session('s1'))!.clubId, club.id);
  });

  const legacyTeams = '[{"id":"t-1","name":"Senior","players":[{"id":"p1","name":"Ana","number":7}]},'
      '{"id":"1731000000000000","name":"Juvenil","category":"Sub-18"},{"name":"Sin id"},{"id":"t-1","name":"Duplicado"}]';

  test('v6 → v7: teams move from preferences to the table keeping ids, and nothing else changes', () async {
    final schema = await verifier.schemaAt(6);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO clubs (id, name, created_at) VALUES ('club-1', 'CB Norte', 1761825600)");
    raw.execute(
      "INSERT INTO sessions (id, name, type, started_at, club_id, team_id) VALUES "
      "('s1', 'S1', 'match', 1761825600, 'club-1', 't-1'), ('s2', 'S2', 'match', 1761825700, 'club-1', NULL)",
    );
    raw.execute(
      "INSERT INTO team_assignments (id, club_id, coach_id, team_id, role) VALUES "
      "('a1', 'club-1', 'coach-1', 't-1', 'headCoach'), ('a2', 'club-1', 'coach-1', NULL, 'clubAdmin')",
    );
    final db = LibraryDatabase(schema.newConnection(), legacyTeamsJson: legacyTeams);
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    final teams = await db.allTeams();
    expect([for (final t in teams) (t.id, t.name, t.category, t.clubId)], [
      ('t-1', 'Senior', null, 'club-1'),
      ('1731000000000000', 'Juvenil', 'Sub-18', 'club-1'),
    ]);
    // Sessions and assignments still point at the same ids.
    expect((await db.session('s1'))!.teamId, 't-1');
    expect((await db.select(db.teamAssignments).get()).map((a) => a.teamId).toSet(), {'t-1', null});
    // Running the import again (same JSON, edited names) adds nothing and renames nothing.
    await db.updateTeam('t-1', name: 'Senior A');
    expect(await db.importLegacyTeams(legacyTeams), 0);
    expect((await db.allTeams()).first.name, 'Senior A');
  });

  test('v6 → v7 without legacy teams just creates the empty table', () async {
    final schema = await verifier.schemaAt(6);
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    expect(await db.allTeams(), isEmpty);
  });

  test('v6 → v7 with unreadable legacy JSON does not fail the upgrade', () async {
    final schema = await verifier.schemaAt(6);
    final db = LibraryDatabase(schema.newConnection(), legacyTeamsJson: '{not json');
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    expect(await db.allTeams(), isEmpty);
  });

  test('v5 → v7 in one step creates the club first and then adopts the teams into it', () async {
    final schema = await verifier.schemaAt(5);
    schema.rawDatabase.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s1', 'S', 'match', 1761825600)");
    final db = LibraryDatabase(
      schema.newConnection(),
      legacyTeamsJson: legacyTeams,
      clubSeed: const ClubSeed(clubName: 'CB Norte', teamBySession: {'s1': 't-1'}),
    );
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    final club = (await db.select(db.clubs).get()).single;
    expect({for (final t in await db.allTeams()) t.clubId}, {club.id});
    expect((await db.session('s1'))!.teamId, 't-1');
  });

  test('a fresh install imports the preferences teams (the sample team) with the current schema', () async {
    final db = LibraryDatabase(NativeDatabase.memory(), legacyTeamsJson: legacyTeams);
    addTearDown(db.close);
    expect([for (final t in await db.allTeams()) t.id], ['t-1', '1731000000000000']);
    await db.validateDatabaseSchema();
  });

  test('v7 → v9: the public library is added and every existing row survives untouched', () async {
    final schema = await verifier.schemaAt(7);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO clubs (id, name, created_at) VALUES ('club-1', 'CB Norte', 1761825600)");
    raw.execute(
      "INSERT INTO sessions (id, name, type, started_at, club_id, team_id, author) VALUES "
      "('s1', 'S1', 'match', 1761825600, 'club-1', 't-1', 'Ana')",
    );
    raw.execute(
      'INSERT INTO clips (id, session_id, request_id, requested_at, file_path, size_bytes, author_name, author_role, '
      "created_at, updated_at) VALUES ('c1', 's1', 'r1', 1761825600, '/f/c1.mp4', 10, 'Ana', 'headCoach', 1761825600, 1761825600)",
    );
    raw.execute("INSERT INTO teams (id, club_id, name, created_at) VALUES ('t-1', 'club-1', 'Senior', 1761825600)");
    raw.execute(
      "INSERT INTO team_assignments (id, club_id, coach_id, team_id, role) VALUES ('a1', 'club-1', 'coach-1', 't-1', 'headCoach')",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    final club = (await db.select(db.clubs).get()).single;
    expect((club.id, club.name, club.publicFolderId, club.publicFolderName), ('club-1', 'CB Norte', null, null));
    expect((await db.session('s1'))!.teamId, 't-1');
    final clip = (await db.clip('c1'))!;
    expect((clip.filePath, clip.authorName, clip.authorRole), ('/f/c1.mp4', 'Ana', ClubRole.headCoach));
    expect((await db.allTeams()).single.name, 'Senior');
    expect(await db.select(db.teamAssignments).get(), hasLength(1));
    expect(await db.publishedOf('club-1'), isEmpty);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

    // The new table and columns work.
    await db.setPublicFolder('club-1', folderId: 'folder-1', folderName: 'Club público');
    expect((await db.select(db.clubs).get()).single.publicFolderId, 'folder-1');
  });

  test('v5 → v9 in one step does not add the public-folder columns twice', () async {
    final schema = await verifier.schemaAt(5);
    schema.rawDatabase.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s1', 'S', 'match', 1761825600)");
    final db = LibraryDatabase(schema.newConnection(), clubSeed: const ClubSeed(clubName: 'CB Norte'));
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    expect((await db.select(db.clubs).get()).single.name, 'CB Norte');
    expect(await db.publishedOf(null), isEmpty);
  });

  test('v8 → v9: published clips gain thumbnail and collection id, existing rows survive untouched', () async {
    final schema = await verifier.schemaAt(8);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO clubs (id, name, created_at, public_folder_id) VALUES ('club-1', 'CB Norte', 1761825600, 'folder-1')");
    raw.execute(
      'INSERT INTO published_clips (id, clip_id, club_id, team_id, title, collection_name, collection_kind, author_name, '
      'published_at, video_file_id, meta_file_id, size_bytes, downloaded, local_clip_id, local_path) VALUES '
      "('team-a/c1', 'c1', 'club-1', 'team-a', 'Gol', 'Partido', 'session', 'Ana', 1761825600, 'vid-1', 'meta-1', 99, 1, 'l1', '/lib/l1.mp4')",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    final row = (await db.publishedOf('club-1')).single;
    expect((row.id, row.title, row.videoFileId, row.metaFileId, row.sizeBytes), ('team-a/c1', 'Gol', 'vid-1', 'meta-1', 99));
    expect((row.collectionName, row.authorName, row.downloaded, row.localClipId, row.localPath), ('Partido', 'Ana', true, 'l1', '/lib/l1.mp4'));
    expect((row.thumbFileId, row.collectionId), (null, null));
    expect((await db.select(db.clubs).get()).single.publicFolderId, 'folder-1');
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

    // The new columns are writable and keep their value through the cache upsert.
    await db.upsertPublished(row.copyWith(thumbFileId: const Value('th-1'), collectionId: const Value('c1:abc')));
    final updated = (await db.publishedById('team-a/c1'))!;
    expect((updated.thumbFileId, updated.collectionId, updated.localClipId), ('th-1', 'c1:abc', 'l1'));
  });

  test('v9 migration is idempotent: columns that already exist are not added twice', () async {
    // v7 → v9 creates the table (already with the new columns) in the v8 step, then reaches v9.
    final schema = await verifier.schemaAt(7);
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    final columns = {
      for (final r in await db.customSelect('PRAGMA table_info(published_clips)').get()) r.read<String>('name'),
    };
    expect(columns, containsAll(['thumb_file_id', 'collection_id']));
  });

  test('v9 → v10: scope is filled, data intact, new columns and links table exist', () async {
    final schema = await verifier.schemaAt(9);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO clubs (id, name, created_at, public_folder_id) VALUES ('club-1', 'CB Norte', 1761825600, 'folder-1')");
    raw.execute(
      'INSERT INTO published_clips (id, clip_id, club_id, team_id, title, published_at, video_file_id, meta_file_id, downloaded) VALUES '
      "('team-a/c1', 'c1', 'club-1', 'team-a', 'Gol', 1761825600, 'vid-1', 'meta-1', 1), "
      "('_club/c2', 'c2', 'club-1', NULL, 'Charla', 1761825600, 'vid-2', 'meta-2', 0)",
    );
    raw.execute("INSERT INTO teams (id, club_id, name, created_at) VALUES ('team-a', 'club-1', 'Alevin', 1761825600)");
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 10);

    final rows = {for (final r in await db.publishedOf('club-1')) r.id: r};
    expect((rows['team-a/c1']!.scope, rows['team-a/c1']!.kind, rows['team-a/c1']!.videoFileId), ('team', 'video', 'vid-1'));
    expect(rows['team-a/c1']!.downloaded, isTrue);
    expect((rows['_club/c2']!.scope, rows['_club/c2']!.mimeType, rows['_club/c2']!.webViewLink), ('club', null, null));
    final team = (await db.select(db.teams).get()).single;
    expect((team.name, team.gender, team.driveFolderId, team.driveFolderName), ('Alevin', null, null, null));
    expect((await db.select(db.contentLinks).get()), isEmpty);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('v7 → v10 in one step is idempotent (tables created in the v8 step already have the columns)', () async {
    final schema = await verifier.schemaAt(7);
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 10);
  });

  test('v10 → v11: the sync tables are added empty and existing rows survive untouched', () async {
    final schema = await verifier.schemaAt(10);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO clubs (id, name, created_at) VALUES ('club-1', 'CB Norte', 1761825600)");
    raw.execute("INSERT INTO sessions (id, name, type, started_at, club_id) VALUES ('s1', 'S1', 'match', 1761825600, 'club-1')");
    raw.execute(
      'INSERT INTO clips (id, session_id, requested_at, file_path, size_bytes, created_at, updated_at) '
      "VALUES ('c1', 's1', 1761825600, '/f/c1.mp4', 10, 1761825600, 1761825600)",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    expect((await db.clip('c1'))!.filePath, '/f/c1.mp4');
    expect((await db.session('s1'))!.clubId, 'club-1');
    expect(await db.select(db.syncEntries).get(), isEmpty);
    expect(await db.select(db.syncRemoteState).get(), isEmpty);
    expect(await db.select(db.mediaAssets).get(), isEmpty);
    expect(await db.select(db.linkedMoments).get(), isEmpty);
    final indexes = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get();
    expect([for (final r in indexes) r.read<String>('name')], contains('linked_moments_source'));
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('v1 → v11 in one step keeps the clips and creates the sync tables', () async {
    final schema = await verifier.schemaAt(1);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s1', 'S', 'match', 1761825600)");
    raw.execute(
      'INSERT INTO clips (id, session_id, requested_at, file_path, size_bytes, created_at, updated_at) '
      "VALUES ('c1', 's1', 1761825600, '/f/c1.mp4', 10, 1761825600, 1761825600)",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    expect((await db.clip('c1'))!.filePath, '/f/c1.mp4');
    expect(await db.select(db.linkedMoments).get(), isEmpty);
  });

  test('v11 is idempotent: tables that already exist are not created twice and keep their rows', () async {
    final schema = await verifier.schemaAt(10);
    schema.rawDatabase.execute(
      'CREATE TABLE linked_moments (id TEXT NOT NULL, session_id TEXT NOT NULL, source_type TEXT NOT NULL, '
      'source_ref TEXT NOT NULL, start_ms INTEGER NOT NULL, end_ms INTEGER NOT NULL, title TEXT NULL, '
      "tag_ids_json TEXT NOT NULL DEFAULT '[]', author_name TEXT NULL, created_at INTEGER NOT NULL, "
      'updated_at INTEGER NOT NULL, PRIMARY KEY (id))',
    );
    schema.rawDatabase.execute(
      'INSERT INTO linked_moments (id, session_id, source_type, source_ref, start_ms, end_ms, created_at, updated_at) '
      "VALUES ('m1', 'yt:v', 'youtube', 'v', 0, 1, 1761825600, 1761825600)",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    expect((await db.select(db.linkedMoments).get()).single.id, 'm1');
  });

  test('v11 → v12: one project per marked video, marks untouched', () async {
    final schema = await verifier.schemaAt(11);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO linked_moments (id, session_id, source_type, source_ref, start_ms, end_ms, title, tag_ids_json, '
      'created_at, updated_at) VALUES '
      "('m1', 'yt:abc', 'youtube', 'abc', 1000, 6000, 'Gol', '[\"t1\"]', 100, 200), "
      "('m2', 'yt:abc', 'youtube', 'abc', 9000, 12000, NULL, '[]', 50, 900), "
      "('m3', 'yt:xyz', 'youtube', 'xyz', 0, 1000, NULL, '[]', 300, 300)",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    final projects = {for (final p in await db.select(db.analysisProjects).get()) p.id: p};
    expect(projects.keys, unorderedEquals(['yt:abc', 'yt:xyz']));
    final p = projects['yt:abc']!;
    expect((p.kind, p.title, p.videoId, p.url, p.isMatchActive), (AnalysisKind.youtube, 'abc', 'abc', 'https://youtu.be/abc', false));
    expect(p.createdAt, DateTime.fromMillisecondsSinceEpoch(50000));
    expect(p.updatedAt, DateTime.fromMillisecondsSinceEpoch(900000));

    final marks = {for (final m in await db.select(db.linkedMoments).get()) m.id: m};
    expect(marks, hasLength(3));
    final m1 = marks['m1']!;
    expect((m1.sessionId, m1.startMs, m1.endMs, m1.title, m1.tagIdsJson), ('yt:abc', 1000, 6000, 'Gol', '["t1"]'));
    expect((m1.instantMs, m1.preMs, m1.adjustMs, m1.period, m1.rating), (null, null, null, null, null));
    // Running the step again adds nothing.
    expect(await db.insertMissingAnalysisProjects(), 0);
  });

  test('v1 → v12 in one step keeps the clips and creates the analysis tables', () async {
    final schema = await verifier.schemaAt(1);
    final raw = schema.rawDatabase;
    raw.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s1', 'S', 'match', 1761825600)");
    raw.execute(
      'INSERT INTO clips (id, session_id, requested_at, file_path, size_bytes, created_at, updated_at) '
      "VALUES ('c1', 's1', 1761825600, '/f/c1.mp4', 10, 1761825600, 1761825600)",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    expect((await db.clip('c1'))!.filePath, '/f/c1.mp4');
    expect(await db.select(db.analysisProjects).get(), isEmpty);
    expect(await db.select(db.linkedMoments).get(), isEmpty);
  });

  test('v12 → v13: projects keep their data, the new columns are empty and the windows identical', () async {
    final schema = await verifier.schemaAt(12);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO analysis_projects (id, kind, title, kickoff_epoch_ms, first_half_end_epoch_ms, '
      'second_half_kickoff_epoch_ms, match_end_epoch_ms, half_duration_ms, anchor_first_ms, anchor_second_ms, '
      'is_match_active, created_at, updated_at) VALUES '
      "('live:1', 'live', 'Final', 1000000, 2800000, 3400000, 5200000, 1800000, 120000, 2700000, 0, 100, 200)",
    );
    raw.execute(
      'INSERT INTO linked_moments (id, session_id, source_type, source_ref, start_ms, end_ms, tag_ids_json, '
      'instant_ms, pre_ms, post_ms, period, created_at, updated_at) VALUES '
      "('a', 'live:1', 'live', 'live:1', 170000, 183000, '[]', 60000, 10000, 3000, 1, 100, 200), "
      "('b', 'live:1', 'live', 'live:1', 2790000, 2803000, '[]', 2500000, 10000, 3000, 2, 100, 200)",
    );
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);

    final p = (await db.select(db.analysisProjects).get()).single;
    expect((p.title, p.kickoffEpochMs, p.halfDurationMs, p.anchorFirstMs, p.anchorSecondMs),
        ('Final', 1000000, 1800000, 120000, 2700000));
    expect((p.periodCount, p.extraPeriodsJson, p.extraAnchorsJson, p.syncMode), (null, null, null, null));
    expect(matchFormatOf(p), MatchFormat.twoByThirty);
    for (final mark in await db.select(db.linkedMoments).get()) {
      expect(resolveMarkWindow(mark, p), (startMs: mark.startMs, endMs: mark.endMs), reason: mark.id);
    }
  });

  test('v1 → v13 in one step creates the projects table once, with every column', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute("INSERT INTO sessions (id, name, type, started_at) VALUES ('s1', 'S', 'match', 1761825600)");
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 13);
    expect((await db.session('s1'))!.name, 'S');
    expect(await db.select(db.analysisProjects).get(), isEmpty);
    final columns = {
      for (final r in await db.customSelect('PRAGMA table_info(analysis_projects)').get()) r.read<String>('name'),
    };
    expect(columns, containsAll(['period_count', 'extra_periods_json', 'extra_anchors_json', 'sync_mode']));
  });

  test('v13 is idempotent: a column that already exists is not added twice', () async {
    final schema = await verifier.schemaAt(12);
    schema.rawDatabase.execute('ALTER TABLE analysis_projects ADD COLUMN period_count INTEGER NULL');
    final db = LibraryDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 13);
  });

  test('linked moments: ordered by start, upserted and deleted', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    LinkedMomentRow moment(String id, int start, {String video = 'abc'}) => LinkedMomentRow(
          id: id,
          sessionId: 'yt:$video',
          sourceType: 'youtube',
          sourceRef: video,
          startMs: start,
          endMs: start + 1000,
          tagIdsJson: '[]',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
    await db.upsertLinkedMoment(moment('b', 5000));
    await db.upsertLinkedMoment(moment('a', 1000));
    await db.upsertLinkedMoment(moment('x', 0, video: 'other'));
    await db.upsertLinkedMoment(moment('b', 500));
    expect([for (final m in await db.watchLinkedMoments('abc').first) m.id], ['b', 'a']);
    await db.deleteLinkedMoment('b');
    expect([for (final m in await db.watchLinkedMoments('abc').first) m.id], ['a']);
  });

  test('content links: linksOf in both directions, upsert, delete and watch', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    ContentLinkRow link(String id, String from, String to, int day) => ContentLinkRow(
          id: id,
          clubId: 'club-1',
          fromId: from,
          toId: to,
          kind: 'document',
          createdAt: DateTime(2026, 1, day),
          authorName: 'Ana',
        );
    await db.upsertLink(link('l1', 'doc', 'vid', 1));
    await db.upsertLink(link('l2', 'other', 'doc', 2));
    await db.upsertLink(link('l3', 'x', 'y', 3));
    expect([for (final l in await db.linksOf('doc')) l.id], ['l2', 'l1']);
    expect([for (final l in await db.linksOf('vid')) l.id], ['l1']);

    final emissions = <List<String>>[];
    final sub = db.watchLinksOf('vid').listen((ls) => emissions.add([for (final l in ls) l.id]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await db.upsertLink(link('l4', 'vid', 'z', 4));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await db.upsertLink(link('l1', 'doc', 'vid', 1)); // upsert: no duplicate
    await db.deleteLink('l1');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await sub.cancel();
    expect(emissions.first, ['l1']);
    expect(emissions.last, ['l4']);
    expect([for (final l in await db.linksOf('doc')) l.id], ['l2']);
  });

  test('a fresh install has the public library tables', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.publishedOf(null), isEmpty);
    await db.validateDatabaseSchema();
  });

  test('clip tag event ids are unique when present', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final s = await db.createSession(name: 'S', type: SessionType.match);
    final now = DateTime(2026, 1, 1);
    for (final id in ['c1', 'c2']) {
      await db.addClip(ClipsCompanion.insert(
          id: id, sessionId: s.id, requestedAt: now, filePath: '/f/$id', sizeBytes: 1, createdAt: now, updatedAt: now));
    }
    Future<void> tag(String clip, String tagId, String? event) => db.into(db.clipTags).insert(
        ClipTagsCompanion.insert(clipId: clip, tagId: tagId, eventId: Value(event), hostSeq: const Value(1)));
    await tag('c1', 'a', null);
    await tag('c1', 'b', null);
    await tag('c1', 'c', 'e1');
    await expectLater(tag('c2', 'c', 'e1'), throwsA(anything));
  });
}
