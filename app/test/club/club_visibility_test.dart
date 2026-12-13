import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club/club_providers.dart';
import 'package:vincere_handball/features/club/club_repository.dart';
import 'package:vincere_handball/features/club/club_scope.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/profile/staff_role.dart';

void main() {
  late LibraryDatabase db;
  late ProviderContainer container;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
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
    // Providers nobody listens to are paused: keep the club ones alive, as the app's screens do.
    container
      ..listen(clubProvider, (_, _) {})
      ..listen(clubCoachesProvider, (_, _) {})
      ..listen(clubAssignmentsProvider, (_, _) {})
      ..listen(clubScopeProvider, (_, _) {});
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    // Three sessions: team A, team B and an old one without a team.
    await db.createSession(name: 'A', type: SessionType.match, teamId: 'team-a');
    await db.createSession(name: 'B', type: SessionType.match, teamId: 'team-b');
    await db.createSession(name: 'Vieja', type: SessionType.match);
  });

  Future<List<String>> visibleSessions() async {
    // Let the scope settle, then read the (autoDispose) stream's first value.
    await container.read(clubProvider.future);
    final list = await db
        .watchSessions(
          teamIds: container.read(visibleTeamIdsProvider),
          includeUnassigned: container.read(seesUnassignedSessionsProvider),
        )
        .first;
    return [for (final s in list) s.session.name]..sort();
  }

  test('the first club has the device owner as administrator and sees everything', () async {
    await container.read(clubProvider.future);
    await container.read(clubCoachesProvider.future);
    await container.read(clubAssignmentsProvider.future);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final scope = container.read(clubScopeProvider);
    expect(scope.isClubAdmin, isTrue);
    expect(container.read(visibleTeamIdsProvider), isNull);
    expect(await visibleSessions(), ['A', 'B', 'Vieja']);
    expect((await db.select(db.clubs).get()).single.name, 'CB Norte');
    expect((await db.select(db.coachProfiles).get()).single.fullName, 'Ana Ruiz');
  });

  test('an assistant coach sees only the teams they are assigned to', () async {
    final club = await container.read(clubProvider.future);
    final repo = container.read(clubRepositoryProvider);
    final luis = await repo.addCoach(clubId: club!.id, fullName: 'Luis Gil');
    await repo.assign(clubId: club.id, coachId: luis.id, teamId: 'team-a', role: ClubRole.fromStaff(StaffRole.fitnessCoach));
    await repo.assign(clubId: club.id, coachId: luis.id, teamId: 'team-a', role: ClubRole.assistantCoach); // duplicate: ignored
    await container.read(activeCoachIdProvider.notifier).select(luis.id);
    await container.read(clubCoachesProvider.future);
    await container.read(clubAssignmentsProvider.future);
    // Streams may need a tick after the writes.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final scope = container.read(clubScopeProvider);
    expect(scope.isClubAdmin, isFalse);
    expect(scope.isOwner, isFalse);
    expect(scope.assignments, hasLength(1));
    expect(container.read(visibleTeamIdsProvider), {'team-a'});
    expect(container.read(seesUnassignedSessionsProvider), isFalse);
    expect(await visibleSessions(), ['A']);
    // The library's own provider applies the same scope.
    container.listen(librarySessionsProvider, (_, _) {});
    final listed = await container.read(librarySessionsProvider.future);
    expect([for (final s in listed) s.session.name], ['A']);
    expect(scope.canSeeTeam('team-b'), isFalse);
    expect(scope.canSeeTeam('team-a'), isTrue);
  });

  test('the device owner without admin role still sees old sessions without a team', () async {
    final club = await container.read(clubProvider.future);
    final repo = container.read(clubRepositoryProvider);
    final assignments = await container.read(clubAssignmentsProvider.future);
    await repo.unassign(assignments.single.id);
    final owner = (await db.select(db.coachProfiles).get()).single;
    await repo.assign(clubId: club!.id, coachId: owner.id, teamId: 'team-b', role: ClubRole.analyst);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await container.read(clubAssignmentsProvider.future);

    expect(container.read(clubScopeProvider).isClubAdmin, isFalse);
    expect(container.read(visibleTeamIdsProvider), {'team-b'});
    expect(await visibleSessions(), ['B', 'Vieja']);
  });

  group('fail-closed scope', () {
    Future<ProviderContainer> build({
      required Map<String, Object> prefs,
      required Stream<ClubRow?> Function() club,
    }) async {
      SharedPreferences.setMockInitialValues({'profile.analystId': 'OWNER1234567', 'profile.name': 'Ana Ruiz', ...prefs});
      final sp = await SharedPreferences.getInstance();
      return ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        libraryDatabaseProvider.overrideWithValue(db),
        capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
        clubProvider.overrideWith((ref) => club()),
      ]);
    }

    test('loading shows nothing, with or without a chosen coach; open only once the club is null', () async {
      final never = StreamController<ClubRow?>.broadcast();
      addTearDown(never.close);
      final withCoach = await build(prefs: {'club.activeCoachId': 'c1'}, club: () => never.stream);
      addTearDown(withCoach.dispose);
      withCoach.listen(clubScopeProvider, (_, _) {});
      expect(withCoach.read(clubScopeProvider), ClubScope.closed);
      expect(withCoach.read(visibleTeamIdsProvider), isEmpty);
      expect(withCoach.read(seesUnassignedSessionsProvider), isFalse);

      final fresh = await build(prefs: {}, club: () => never.stream);
      addTearDown(fresh.dispose);
      fresh.listen(clubScopeProvider, (_, _) {});
      expect(fresh.read(clubScopeProvider), ClubScope.closed);
      expect(fresh.read(visibleTeamIdsProvider), isEmpty);

      final none = await build(prefs: {}, club: () => Stream<ClubRow?>.value(null));
      addTearDown(none.dispose);
      none.listen(clubScopeProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(none.read(clubScopeProvider), ClubScope.open);
      expect(none.read(visibleTeamIdsProvider), isNull);
    });

    test('a read error is closed', () async {
      final c = await build(prefs: {}, club: () => Stream<ClubRow?>.error(StateError('boom')));
      addTearDown(c.dispose);
      c.listen(clubScopeProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.read(clubScopeProvider), ClubScope.closed);
    });

    test('once loaded the administrator sees everything again', () async {
      final c = await build(prefs: {'club.activeCoachId': 'ghost'}, club: () => ClubRepository(db).watchClub());
      addTearDown(c.dispose);
      c
        ..listen(clubCoachesProvider, (_, _) {})
        ..listen(clubAssignmentsProvider, (_, _) {})
        ..listen(clubScopeProvider, (_, _) {});
      await c.read(clubProvider.future);
      await c.read(clubCoachesProvider.future);
      await c.read(clubAssignmentsProvider.future);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(c.read(clubScopeProvider).isClubAdmin, isTrue);
      expect(c.read(visibleTeamIdsProvider), isNull);
    });
  });

  test('fitness coach maps to assistant coach', () {
    expect(ClubRole.fromStaff(StaffRole.fitnessCoach), ClubRole.assistantCoach);
    expect(ClubRole.fromStaff(StaffRole.tacticalAnalyst), ClubRole.analyst);
    expect(ClubRole.parse('headCoach'), ClubRole.headCoach);
  });
}
