import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences.dart';
import '../library/data/author_stamp.dart';
import '../library/data/library_database.dart';
import '../library/library_providers.dart';
import '../profile/analyst_profile.dart';
import 'club_repository.dart';
import 'club_role.dart';
import 'club_scope.dart';

final clubRepositoryProvider = Provider<ClubRepository>((ref) => ClubRepository(ref.read(libraryDatabaseProvider)));

/// The club of this install. Creates the default one on a fresh install (upgrades get it from the
/// database migration) and keeps the owner coach's name in step with the device profile.
/// Null where there is no library (web).
final clubProvider = StreamProvider<ClubRow?>((ref) async* {
  if (!ref.watch(libraryEnabledProvider)) {
    yield null;
    return;
  }
  final repo = ref.watch(clubRepositoryProvider);
  final profile = ref.read(analystProfileProvider);
  await repo.ensureClub(
    seed: ClubSeed(clubName: profile.club, ownerName: profile.fullName, ownerAnalystId: profile.analystId),
  );
  ref.listen<(String, String)>(
    analystProfileProvider.select((p) => (p.analystId, p.fullName)),
    (_, v) => unawaited(repo.syncOwnerName(v.$1, v.$2)),
  );
  yield* repo.watchClub();
});

final clubCoachesProvider = StreamProvider<List<CoachProfileRow>>((ref) {
  final club = ref.watch(clubProvider).value;
  if (club == null) return Stream.value(const []);
  return ref.watch(clubRepositoryProvider).watchCoaches(club.id);
});

final clubAssignmentsProvider = StreamProvider<List<TeamAssignmentRow>>((ref) {
  final club = ref.watch(clubProvider).value;
  if (club == null) return Stream.value(const []);
  return ref.watch(clubRepositoryProvider).watchAssignments(club.id);
});

/// The coach profile the app is used as. Null: the owner of this device's profile.
class ActiveCoachNotifier extends Notifier<String?> {
  static const key = 'club.activeCoachId';

  @override
  String? build() => ref.read(sharedPreferencesProvider).getString(key);

  Future<void> select(String? coachId) async {
    state = coachId;
    final prefs = ref.read(sharedPreferencesProvider);
    if (coachId == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, coachId);
    }
  }
}

final activeCoachIdProvider = NotifierProvider<ActiveCoachNotifier, String?>(ActiveCoachNotifier.new);

/// The active coach row (falls back to the device owner, then to the first coach).
final activeCoachProvider = Provider<CoachProfileRow?>((ref) {
  final coaches = ref.watch(clubCoachesProvider).value ?? const <CoachProfileRow>[];
  if (coaches.isEmpty) return null;
  final activeId = ref.watch(activeCoachIdProvider);
  final device = ref.watch(analystProfileProvider.select((p) => p.analystId));
  return coaches.where((c) => c.id == activeId).firstOrNull ??
      coaches.where((c) => c.analystId == device).firstOrNull ??
      coaches.first;
});

/// What the active coach may see.
///
/// Fail-closed: while the club or its coaches load (with a coach already chosen on this device)
/// and when reading them fails, the scope is [ClubScope.closed]. It is [ClubScope.open] only where
/// there is no club to apply (no library) or no coach profile exists yet (fresh install).
final clubScopeProvider = Provider<ClubScope>((ref) {
  final clubAsync = ref.watch(clubProvider);
  final coachesAsync = ref.watch(clubCoachesProvider);
  if (clubAsync.hasError || coachesAsync.hasError) return ClubScope.closed;
  final club = clubAsync.value;
  final coach = ref.watch(activeCoachProvider);
  if (club == null || coach == null) {
    final loading = clubAsync.isLoading || coachesAsync.isLoading;
    final knownCoach = ref.watch(activeCoachIdProvider) != null;
    return loading && knownCoach ? ClubScope.closed : ClubScope.open;
  }
  final device = ref.watch(analystProfileProvider.select((p) => p.analystId));
  final all = ref.watch(clubAssignmentsProvider).value ?? const <TeamAssignmentRow>[];
  return ClubScope(
    clubId: club.id,
    coachId: coach.id,
    coachName: coach.fullName,
    isOwner: coach.analystId == device,
    assignments: [
      for (final a in all)
        if (a.coachId == coach.id) a,
    ],
    restricted: true,
  );
});

/// The single place that says which teams the active coach sees: null when all of them (club
/// administrator, or no club yet), else the ids of the teams they are assigned to. Sessions, the
/// team catalogue and the clip lists all read it; screens do not filter on their own.
///
/// Interface visibility, not security: the data is not encrypted or separated on disk.
final visibleTeamIdsProvider = Provider<Set<String>?>((ref) => ref.watch(clubScopeProvider).visibleTeamIds);

/// Whether sessions without a team are listed (device owner and club administrators).
final seesUnassignedSessionsProvider = Provider<bool>((ref) => ref.watch(clubScopeProvider).seesUnassigned);

/// Who the app is being used as, stamped on the clips and tags it writes: the active coach with
/// their club role (else the device profile's own role). Null while nobody has a name yet.
///
/// Read at write time (autoDispose, so always fresh). It only looks at the club when something
/// already loads it: stamping a tag must never be what opens the club tables.
final authorStampProvider = Provider.autoDispose<AuthorStamp?>((ref) {
  final profile = ref.watch(analystProfileProvider);
  final clubLoaded = ref.exists(clubCoachesProvider);
  final coach = clubLoaded ? ref.watch(activeCoachProvider) : null;
  final scope = clubLoaded ? ref.watch(clubScopeProvider) : ClubScope.open;
  final name = (coach?.fullName ?? profile.fullName).trim();
  if (name.isEmpty) return null;
  final role = (scope.restricted ? scope.primaryRole : null) ?? (profile.role == null ? null : ClubRole.fromStaff(profile.role!));
  return AuthorStamp(name: name, role: role, deviceId: profile.analystId);
});
