import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club/club_providers.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/teams/team_catalog.dart';
import 'package:vincere_handball/features/teams/team_repository.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('TeamRepository', () {
    late LibraryDatabase db;
    late TeamRepository repo;

    setUp(() {
      db = LibraryDatabase(NativeDatabase.memory());
      repo = TeamRepository(db);
      addTearDown(db.close);
    });

    test('creates, edits and deletes a team', () async {
      await repo.create(id: 'a', name: '  Senior ', category: ' ');
      await repo.create(id: 'b', name: 'Juvenil', category: 'Sub-18');
      expect(await repo.all(), [
        const TeamSummary(id: 'a', name: 'Senior'),
        const TeamSummary(id: 'b', name: 'Juvenil', category: 'Sub-18'),
      ]);

      await repo.update('a', name: 'Senior A', category: 'Senior');
      expect((await repo.all()).first, const TeamSummary(id: 'a', name: 'Senior A', category: 'Senior'));

      await repo.delete('a');
      expect([for (final t in await repo.all()) t.id], ['b']);
    });

    test('creating an existing id does not overwrite it, and the order is the creation order', () async {
      for (final id in ['z', 'y', 'x']) {
        await repo.create(id: id, name: 'Team $id');
      }
      await repo.create(id: 'y', name: 'Other');
      expect([for (final t in await repo.all()) t.name], ['Team z', 'Team y', 'Team x']);
    });

    test('deleting a team keeps its sessions and assignments untouched', () async {
      await repo.create(id: 'a', name: 'A');
      final s = await db.createSession(name: 'S', type: SessionType.match, teamId: 'a');
      await repo.delete('a');
      expect((await db.session(s.id))!.teamId, 'a');
    });

    test('a team made before the club exists is adopted by it', () async {
      await repo.create(id: 'a', name: 'A');
      expect((await db.allTeams()).single.clubId, isNull);
      final club = await db.seedDefaultClub(null);
      await db.adoptOrphanTeams(club.id);
      expect((await db.allTeams()).single.clubId, club.id);
    });

    test('the stream follows every change', () async {
      final seen = <int>[];
      final sub = repo.watch().listen((l) => seen.add(l.length));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await repo.create(id: 'a', name: 'A');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await repo.delete('a');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();
      expect(seen, [0, 1, 0]);
    });

    test('importMissing adds only what is not stored', () async {
      await repo.create(id: 'a', name: 'Edited');
      await repo.importMissing(const [TeamSummary(id: 'a', name: 'Old'), TeamSummary(id: 'b', name: 'B')]);
      expect([for (final t in await repo.all()) t.name], ['Edited', 'B']);
    });
  });

  group('catalog with a library', () {
    const prefsTeams =
        '[{"id":"t1","name":"Prefs name","players":[{"id":"p1","name":"Ana","number":7,"categoryId":"c1"}],'
        '"categories":[{"id":"c1","name":"Portero"}]}]';

    test('rosters use the stored name and the players of the preferences list', () async {
      SharedPreferences.setMockInitialValues({TeamCatalog.teamsKey: prefsTeams});
      final db = LibraryDatabase(NativeDatabase.memory(), legacyTeamsJson: prefsTeams);
      addTearDown(db.close);
      final repo = TeamRepository(db);
      await repo.update('t1', name: 'Renamed');
      await repo.create(id: 't2', name: 'Only stored');

      final rosters = await TeamCatalog.loadRosters(repo: repo);
      expect([for (final r in rosters) r.name], ['Renamed', 'Only stored']);
      expect(rosters.first.players.single.position, 'Portero');
      expect(rosters.last.players, isEmpty);
      expect((await TeamCatalog.load(repo: repo)).map((t) => t.id), ['t1', 't2']);
    });

    test('without a library the legacy preferences list is still used', () async {
      SharedPreferences.setMockInitialValues({TeamCatalog.teamsKey: prefsTeams});
      expect((await TeamCatalog.load()).single.name, 'Prefs name');
      expect((await TeamCatalog.loadRosters()).single.players, hasLength(1));
    });
  });

  group('club scope over stored teams', () {
    late LibraryDatabase db;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'profile.analystId': 'OWNER1234567',
        'profile.name': 'Ana Ruiz',
        'profile.club': 'CB Norte',
      });
      final prefs = await SharedPreferences.getInstance();
      db = LibraryDatabase(NativeDatabase.memory());
      container = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        libraryDatabaseProvider.overrideWithValue(db),
        capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
      ]);
      container
        ..listen(clubProvider, (_, _) {})
        ..listen(clubCoachesProvider, (_, _) {})
        ..listen(clubAssignmentsProvider, (_, _) {})
        ..listen(clubScopeProvider, (_, _) {})
        ..listen(teamCatalogProvider, (_, _) {})
        ..listen(allTeamsProvider, (_, _) {});
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
    });

    Future<List<TeamSummary>> settled(FutureProvider<List<TeamSummary>> p) async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      return container.read(p).value ?? const [];
    }

    test('the administrator sees every team; an assigned coach only theirs', () async {
      final club = (await container.read(clubProvider.future))!;
      final repo = container.read(teamRepositoryProvider)!;
      await repo.create(id: 'team-a', name: 'A');
      await repo.create(id: 'team-b', name: 'B');
      // The team was created inside the club of this install.
      expect({for (final t in await db.allTeams()) t.clubId}, {club.id});

      await container.read(clubAssignmentsProvider.future);
      expect([for (final t in (await settled(teamCatalogProvider))) t.id], ['team-a', 'team-b']);

      final clubRepo = container.read(clubRepositoryProvider);
      final luis = await clubRepo.addCoach(clubId: club.id, fullName: 'Luis Gil');
      await clubRepo.assign(clubId: club.id, coachId: luis.id, teamId: 'team-a', role: ClubRole.assistantCoach);
      await container.read(activeCoachIdProvider.notifier).select(luis.id);
      await container.read(clubCoachesProvider.future);
      await container.read(clubAssignmentsProvider.future);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(visibleTeamIdsProvider), {'team-a'});
      expect([for (final t in (await settled(teamCatalogProvider))) t.id], ['team-a']);
      // The unfiltered list (club administration, naming) still has both.
      expect([for (final t in (await settled(allTeamsProvider))) t.id], ['team-a', 'team-b']);
    });

    test('a rename reaches the providers without reopening anything', () async {
      await container.read(clubProvider.future);
      final repo = container.read(teamRepositoryProvider)!;
      await repo.create(id: 'team-a', name: 'A');
      expect(((await settled(allTeamsProvider))).single.name, 'A');
      await repo.update('team-a', name: 'A2');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(container.read(teamCatalogProvider).value!.single.name, 'A2');
    });
  });
}
