import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../library/data/library_database.dart';
import '../library/library_providers.dart';
import '../teams/team_catalog.dart';
import '../viewer/tags/tags.dart';
import 'clip_filter.dart';

/// Every clip of the library with its session, team and tag names, for dossiers.
/// Re-read when the sessions list changes (clips added or deleted).
final libraryClipsProvider = FutureProvider.autoDispose<List<LibraryClip>>((ref) async {
  ref.watch(librarySessionsProvider);
  final db = ref.watch(libraryDatabaseProvider);
  final entries = await db.allClipEntries();
  final sessions = {for (final s in await db.watchSessions().first) s.session.id: s.session};
  final assignments = await TeamCatalog.assignments();
  final labels = await ref.watch(libraryLabelsProvider.future);
  return [
    for (final e in entries)
      if (sessions[e.clip.sessionId] case final session?)
        LibraryClip(
          entry: e,
          session: session,
          teamId: assignments[session.id],
          labels: [for (final id in e.tagIds) if (labels[id] case final t?) _name(t)],
        ),
  ];
});

String _name(ViewerTag tag) => tag.name ?? tag.id;

/// Players of every team as saved by the Teams screen: team id → players in squad order.
final teamPlayersProvider = FutureProvider.autoDispose<Map<String, List<TeamPlayerSummary>>>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  try {
    final decoded = jsonDecode(prefs.getString(TeamCatalog.teamsKey) ?? '[]');
    if (decoded is! List) return const {};
    return {
      for (final team in decoded)
        if (team is Map && team['id'] is String)
          team['id'] as String: [
            for (final player in (team['players'] as List? ?? const []))
              if (player is Map && player['id'] is String && player['name'] is String && player['number'] is num)
                TeamPlayerSummary(
                  id: player['id'] as String,
                  name: player['name'] as String,
                  number: (player['number'] as num).toInt(),
                ),
          ],
    };
  } catch (_) {
    return const {};
  }
});
