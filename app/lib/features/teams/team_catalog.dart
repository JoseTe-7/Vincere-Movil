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

final teamCatalogProvider = FutureProvider<List<TeamSummary>>((ref) => TeamCatalog.load());
final sessionTeamAssignmentsProvider = FutureProvider<Map<String, String>>((ref) => TeamCatalog.assignments());
