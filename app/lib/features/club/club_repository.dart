import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../library/data/library_database.dart';
import 'club_role.dart';

/// Reads and writes the club tables of the library database (clubs, coach profiles and team
/// assignments). Team ids are opaque strings: teams live in the team catalogue, not here.
class ClubRepository {
  ClubRepository(this._db, {String Function()? newId}) : _newId = newId ?? const Uuid().v4;

  final LibraryDatabase _db;
  final String Function() _newId;

  /// The club of this install, created with its owner as administrator when there is none yet.
  /// [seed] fills the names of that first club (the device profile).
  Future<ClubRow> ensureClub({ClubSeed? seed}) => _db.transaction(() async {
        final existing = await (_db.select(_db.clubs)
              ..orderBy([(c) => OrderingTerm.asc(c.createdAt)])
              ..limit(1))
            .getSingleOrNull();
        final club = existing ?? await _db.seedDefaultClub(seed);
        if (existing == null) {
          // New club: everything created before it (sessions of a fresh install) belongs to it.
          await _db.customStatement('UPDATE sessions SET club_id = ? WHERE club_id IS NULL', [club.id]);
        }
        await _db.adoptOrphanTeams(club.id);
        final ownerId = seed?.ownerAnalystId;
        if (ownerId != null) await _ensureOwner(club.id, ownerId, seed?.ownerName ?? '');
        return club;
      });

  /// A coach profile carries the device's analyst id: adopt a nameless one or create it.
  Future<void> _ensureOwner(String clubId, String analystId, String name) async {
    final coaches = await _db.select(_db.coachProfiles).get();
    if (coaches.any((c) => c.analystId == analystId)) return;
    final free = coaches.where((c) => c.analystId == null).firstOrNull;
    if (free != null && coaches.length == 1) {
      await (_db.update(_db.coachProfiles)..where((c) => c.id.equals(free.id)))
          .write(CoachProfilesCompanion(analystId: Value(analystId)));
      return;
    }
    final coach = await addCoach(clubId: clubId, fullName: name, analystId: analystId);
    final anyAssignment = await (_db.select(_db.teamAssignments)..limit(1)).get();
    if (anyAssignment.isEmpty) await assign(clubId: clubId, coachId: coach.id, teamId: null, role: ClubRole.clubAdmin);
  }

  Stream<ClubRow?> watchClub() => (_db.select(_db.clubs)
        ..orderBy([(c) => OrderingTerm.asc(c.createdAt), (c) => OrderingTerm.asc(c.id)])
        ..limit(1))
      .watchSingleOrNull();

  Future<void> renameClub(String id, String name) {
    final clean = name.trim();
    if (clean.isEmpty) return Future.value();
    return (_db.update(_db.clubs)..where((c) => c.id.equals(id))).write(ClubsCompanion(name: Value(clean)));
  }

  /// Every coach: two clubs with names of their own can reach one install through sync, and none
  /// of their people may disappear from the app.
  Stream<List<CoachProfileRow>> watchCoaches() => (_db.select(_db.coachProfiles)
        ..orderBy([(c) => OrderingTerm.asc(c.createdAt), (c) => OrderingTerm.asc(c.id)]))
      .watch();

  Future<CoachProfileRow> addCoach({required String clubId, required String fullName, String? analystId}) async {
    final row = CoachProfileRow(
      id: _newId(),
      clubId: clubId,
      fullName: fullName.trim(),
      analystId: analystId,
      createdAt: DateTime.now(),
    );
    await _db.into(_db.coachProfiles).insert(row);
    return row;
  }

  Future<void> renameCoach(String id, String fullName) => (_db.update(_db.coachProfiles)..where((c) => c.id.equals(id)))
      .write(CoachProfilesCompanion(fullName: Value(fullName.trim())));

  /// Mirrors the device profile's name into the coach that carries its [analystId].
  Future<void> syncOwnerName(String analystId, String fullName) => (_db.update(_db.coachProfiles)
        ..where((c) => c.analystId.equals(analystId) & c.fullName.equals(fullName.trim()).not()))
      .write(CoachProfilesCompanion(fullName: Value(fullName.trim())));

  /// Removes a coach and their assignments.
  Future<void> removeCoach(String id) => _db.transaction(() async {
        await (_db.delete(_db.teamAssignments)..where((a) => a.coachId.equals(id))).go();
        await (_db.delete(_db.coachProfiles)..where((c) => c.id.equals(id))).go();
      });

  Stream<List<TeamAssignmentRow>> watchAssignments() => (_db.select(_db.teamAssignments)
        ..orderBy([(a) => OrderingTerm.asc(a.id)]))
      .watch();

  /// Gives [coachId] [role] in [teamId] (null: the whole club). Repeating an assignment is a no-op.
  Future<void> assign({
    required String clubId,
    required String coachId,
    required String? teamId,
    required ClubRole role,
  }) async {
    final duplicate = await (_db.select(_db.teamAssignments)
          ..where((a) =>
              a.coachId.equals(coachId) &
              a.role.equalsValue(role) &
              (teamId == null ? a.teamId.isNull() : a.teamId.equals(teamId))))
        .getSingleOrNull();
    if (duplicate != null) return;
    await _db.into(_db.teamAssignments).insert(
          TeamAssignmentRow(id: _newId(), clubId: clubId, coachId: coachId, teamId: teamId, role: role),
        );
  }

  Future<void> unassign(String assignmentId) =>
      (_db.delete(_db.teamAssignments)..where((a) => a.id.equals(assignmentId))).go();
}
