import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../club/club_providers.dart';
import '../library/data/library_database.dart';
import '../library/library_providers.dart';
import 'team_repository.dart';

/// Team identity shared with the library. It lives in the library database ([TeamRepository]); the
/// player/exercise catalogue remains managed by TeamsPage in SharedPreferences, keyed by [id], and
/// sessions only store the stable team id.
class TeamSummary {
  const TeamSummary({required this.id, required this.name, this.category, this.season, this.clubId, this.gender});
  final String id;
  final String name;
  final String? category;
  final String? season;
  final String? clubId;

  /// `male`, `female` or `mixed` (see TeamGender); null when not set.
  final String? gender;

  @override
  bool operator ==(Object other) =>
      other is TeamSummary && other.id == id && other.name == name && other.category == category && other.season == season && other.gender == gender;

  @override
  int get hashCode => Object.hash(id, name, category, season, gender);
}


class TeamPlayerSummary {
  const TeamPlayerSummary({required this.id, required this.name, required this.number, this.position, this.teamId});
  final String id;
  final String name;
  final int number;

  /// The player's category in TeamsPage, used as the position (Portero, Central, Pivote…).
  final String? position;
  final String? teamId;

  /// "7 · Marcos" style label for dense lists.
  String get shortLabel => '$number · ${name.split(' ').first}';
}

/// A team with its players, read-only.
class TeamRoster {
  const TeamRoster({required this.id, required this.name, required this.players});
  final String id;
  final String name;
  final List<TeamPlayerSummary> players;
}

class TeamCatalog {
  static const teamsKey = 'vincerehandball.teams.v1';
  static const sessionTeamsKey = 'vincerehandball.sessionTeams.v1';

  /// The teams, from [repo] (the library database) or, where there is no library (web), from the
  /// legacy SharedPreferences list.
  static Future<List<TeamSummary>> load({TeamRepository? repo}) async {
    if (repo != null) return repo.all();
    return loadLegacy();
  }

  /// The team list as stored in SharedPreferences (source of the v7 migration).
  static Future<List<TeamSummary>> loadLegacy() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(teamsKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [
        for (final value in decoded)
          if (value is Map && value['id'] is String && value['name'] is String)
            TeamSummary(
              id: value['id'] as String,
              name: value['name'] as String,
              category: value['category'] is String ? value['category'] as String : null,
            ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Every team with its players sorted by number. Positions come from the player categories.
  static Future<List<TeamRoster>> loadRosters({TeamRepository? repo}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(teamsKey);
      final decoded = raw == null ? const <dynamic>[] : jsonDecode(raw) as List<dynamic>;
      final blobs = <String, Map>{
        for (final v in decoded)
          if (v is Map && v['id'] is String && v['name'] is String) v['id'] as String: v,
      };
      // With a library the stored teams decide which teams exist and how they are named.
      final stored = repo == null ? null : await repo.all();
      final rosters = <TeamRoster>[];
      for (final team in stored ?? [for (final b in blobs.values) TeamSummary(id: b['id'] as String, name: b['name'] as String)]) {
        final value = blobs[team.id] ?? const <String, dynamic>{};
        final teamId = team.id;
        final categories = <String, String>{
          for (final c in (value['categories'] as List<dynamic>? ?? const []))
            if (c is Map && c['id'] is String && c['name'] is String) c['id'] as String: c['name'] as String,
        };
        final players = <TeamPlayerSummary>[
          for (final p in (value['players'] as List<dynamic>? ?? const []))
            if (p is Map && p['id'] is String && p['name'] is String && p['number'] is num)
              TeamPlayerSummary(
                id: p['id'] as String,
                name: p['name'] as String,
                number: (p['number'] as num).toInt(),
                position: categories[p['categoryId']],
                teamId: teamId,
              ),
        ]..sort((a, b) => a.number.compareTo(b.number));
        rosters.add(TeamRoster(id: teamId, name: team.name, players: players));
      }
      return rosters;
    } catch (_) {
      return const [];
    }
  }

  static Future<Map<String, String>> assignments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(sessionTeamsKey);
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries)
          if (entry.value is String) entry.key: entry.value as String,
      };
    } catch (_) {
      return const {};
    }
  }

  /// Matches clip labels to a team player using the stable player ID stored by TeamsPage.
  /// Matching is deliberately exact to avoid assigning an intro to the wrong athlete.
  static Future<TeamPlayerSummary?> playerForLabels(String? teamId, Iterable<String> labels) async {
    if (teamId == null) return null;
    final wanted = labels.map((value) => value.trim().toLowerCase()).where((value) => value.isNotEmpty).toSet();
    if (wanted.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    try {
      final decoded = jsonDecode(prefs.getString(teamsKey) ?? '[]');
      if (decoded is! List) return null;
      for (final value in decoded) {
        if (value is! Map || value['id'] != teamId || value['players'] is! List) continue;
        for (final rawPlayer in value['players'] as List) {
          if (rawPlayer is! Map) continue;
          final id = rawPlayer['id'];
          final name = rawPlayer['name'];
          final number = rawPlayer['number'];
          if (id is String && name is String && number is num && wanted.contains(name.trim().toLowerCase())) {
            return TeamPlayerSummary(id: id, name: name, number: number.toInt());
          }
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// The only way to assign (or, with a null [teamId], remove) the team of a session: it writes
  /// `sessions.team_id` in [db] (null where there is no library) and the preferences map.
  static Future<void> setSessionTeam(String sessionId, String? teamId, {required LibraryDatabase? db}) async {
    await db?.updateSessionTeam(sessionId, teamId);
    final prefs = await SharedPreferences.getInstance();
    // `assignments()` returns a const empty map before the first association; copy it
    // before adding/removing so the initial assignment is writable.
    final values = Map<String, String>.from(await assignments());
    if (teamId == null || teamId.isEmpty) {
      values.remove(sessionId);
    } else {
      values[sessionId] = teamId;
    }
    await prefs.setString(sessionTeamsKey, jsonEncode(values));
  }
}

/// The team store: the library database, or null where there is no library (web keeps the legacy
/// SharedPreferences list).
final teamRepositoryProvider = Provider<TeamRepository?>((ref) {
  if (!ref.watch(libraryEnabledProvider)) return null;
  return TeamRepository(ref.watch(libraryDatabaseProvider));
});

/// Every team as stored, kept up to date while something listens (rename, create, delete).
final _storedTeamsProvider = StreamProvider.autoDispose<List<TeamSummary>>((ref) {
  final repo = ref.watch(teamRepositoryProvider);
  return repo == null ? Stream.fromFuture(TeamCatalog.load()) : repo.watch();
});

/// Teams with their players. Re-read each time a screen that needs it opens.
final teamRostersProvider = FutureProvider.autoDispose<List<TeamRoster>>((ref) async {
  await ref.watch(_storedTeamsProvider.future);
  final rosters = await TeamCatalog.loadRosters(repo: ref.read(teamRepositoryProvider));
  final visible = ref.watch(visibleTeamIdsProvider);
  return visible == null ? rosters : [for (final r in rosters) if (visible.contains(r.id)) r];
});

/// Every player of every team by id, to name the player of a clip.
final playerDirectoryProvider = Provider.autoDispose<Map<String, TeamPlayerSummary>>((ref) {
  final rosters = ref.watch(teamRostersProvider).value ?? const <TeamRoster>[];
  return {
    for (final team in rosters)
      for (final player in team.players) player.id: player,
  };
});

/// The teams the active coach may see (see [visibleTeamIdsProvider]).
final teamCatalogProvider = FutureProvider.autoDispose<List<TeamSummary>>((ref) async {
  final teams = await ref.watch(_storedTeamsProvider.future);
  final visible = ref.watch(visibleTeamIdsProvider);
  return visible == null ? teams : [for (final t in teams) if (visible.contains(t.id)) t];
});
final sessionTeamAssignmentsProvider = FutureProvider<Map<String, String>>((ref) => TeamCatalog.assignments());

/// Every team of the catalogue, unfiltered: for naming teams and for the club administration,
/// which must see all of them. Screens that list teams for use read [teamCatalogProvider].
final allTeamsProvider = FutureProvider.autoDispose<List<TeamSummary>>((ref) => ref.watch(_storedTeamsProvider.future));

/// "My teams": only the teams the active coach is assigned to; a club administrator (or an install
/// without a club yet) sees all of them. Empty while the catalogue loads. Interface visibility only.
final myTeamsProvider = Provider<List<TeamSummary>>((ref) {
  final teams = ref.watch(allTeamsProvider).value ?? const <TeamSummary>[];
  final visible = ref.watch(visibleTeamIdsProvider);
  return visible == null ? teams : [for (final t in teams) if (visible.contains(t.id)) t];
});
