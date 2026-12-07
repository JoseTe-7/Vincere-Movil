import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Read-only team identity shared with the library. The complete player/exercise catalogue
/// remains managed by TeamsPage in SharedPreferences; sessions only store the stable team id.
class TeamSummary {
  const TeamSummary({required this.id, required this.name});
  final String id;
  final String name;
}


class TeamPlayerSummary {
  const TeamPlayerSummary({required this.id, required this.name, required this.number});
  final String id;
  final String name;
  final int number;
}

class TeamCatalog {
  static const teamsKey = 'vincerehandball.teams.v1';
  static const sessionTeamsKey = 'vincerehandball.sessionTeams.v1';

  static Future<List<TeamSummary>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(teamsKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [
        for (final value in decoded)
          if (value is Map && value['id'] is String && value['name'] is String)
            TeamSummary(id: value['id'] as String, name: value['name'] as String),
      ];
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

  static Future<void> setSessionTeam(String sessionId, String? teamId) async {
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

final teamCatalogProvider = FutureProvider.autoDispose<List<TeamSummary>>((ref) => TeamCatalog.load());
final sessionTeamAssignmentsProvider = FutureProvider<Map<String, String>>((ref) => TeamCatalog.assignments());
