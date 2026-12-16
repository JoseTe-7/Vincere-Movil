import 'package:drift/drift.dart' show Value;

import '../library/data/library_database.dart';
import '../club/team_directory.dart' show TeamGender;
import 'team_catalog.dart';

/// Reads and writes the identity of the teams (the [Teams] table of the library database). Players,
/// player categories and exercises are not here: they stay in the team catalogue keyed by team id.
class TeamRepository {
  const TeamRepository(this._db);

  final LibraryDatabase _db;

  static TeamSummary summary(TeamRow r) =>
      TeamSummary(id: r.id, name: r.name, category: r.category, season: r.season, clubId: r.clubId, gender: r.gender);

  Future<List<TeamSummary>> all() async => [for (final r in await _db.allTeams()) summary(r)];

  Stream<List<TeamSummary>> watch() => _db.watchTeams().map((rows) => [for (final r in rows) summary(r)]);

  Future<void> create({
    required String id,
    required String name,
    String? category,
    String? season,
    String? clubId,
    String? gender,
  }) =>
      _db.insertTeam(id: id, name: name, category: category, season: season, clubId: clubId).then((_) => gender == null ? null : _setGender(id, gender));

  Future<void> update(String id, {required String name, String? category, String? season, String? gender}) =>
      _db.updateTeam(id, name: name, category: category, season: season).then((_) => _setGender(id, gender));

  /// Writes the gender column (`male`, `female`, `mixed`; null clears it).
  Future<void> _setGender(String id, String? gender) =>
      (_db.update(_db.teams)..where((t) => t.id.equals(id))).write(TeamsCompanion(gender: Value(TeamGender.parse(gender))));

  Future<void> delete(String id) => _db.deleteTeam(id);

  /// Adds the teams that are not stored yet (by id), never touching the ones that are.
  Future<void> importMissing(Iterable<TeamSummary> teams) async {
    for (final t in teams) {
      await _db.insertTeam(id: t.id, name: t.name, category: t.category, season: t.season, clubId: t.clubId);
      if (t.gender != null) await _setGender(t.id, t.gender);
    }
  }
}
