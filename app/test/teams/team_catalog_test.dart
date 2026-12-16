import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/teams/team_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('stores the first session-team assignment and can remove it', () async {
    await TeamCatalog.setSessionTeam('session-1', 'team-1', db: null);
    expect(await TeamCatalog.assignments(), {'session-1': 'team-1'});

    await TeamCatalog.setSessionTeam('session-1', null, db: null);
    expect(await TeamCatalog.assignments(), isEmpty);
  });

  test('assigning and removing also writes sessions.team_id', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final session = await db.createSession(name: 'Directo', type: SessionType.other);

    await TeamCatalog.setSessionTeam(session.id, 'team-1', db: db);
    expect((await db.session(session.id))!.teamId, 'team-1');
    expect(await TeamCatalog.assignments(), {session.id: 'team-1'});

    await TeamCatalog.setSessionTeam(session.id, null, db: db);
    expect((await db.session(session.id))!.teamId, isNull);
    expect(await TeamCatalog.assignments(), isEmpty);
  });

  test('loads only team id/name pairs from the existing team catalogue', () async {
    SharedPreferences.setMockInitialValues({
      TeamCatalog.teamsKey: '[{"id":"t1","name":"Equipo A","players":[]}, {"name":"Sin ID"}]',
    });
    expect(await TeamCatalog.load(), [const TeamSummary(id: 't1', name: 'Equipo A')]);
  });
}
