import 'dart:convert';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../library/library_providers.dart';
import '../settings/settings_providers.dart';
import '../teams/team_catalog.dart';
import 'clip_filter.dart';

/// Every clip of the library with its session, team and tag names, for dossiers.
/// Re-read when the sessions list changes (clips added or deleted).
final libraryClipsProvider = FutureProvider.autoDispose<List<LibraryClip>>((ref) async {
  ref.watch(librarySessionsProvider);
  final db = ref.watch(libraryDatabaseProvider);
  final entries = await db.allClipEntries();
  // Only the sessions (and so the clips) the active coach may see; see [visibleTeamIdsProvider].
  final sessions = {
    for (final s in await ref.watch(librarySessionsProvider.future)) s.session.id: s.session,
  };
  final assignments = await TeamCatalog.assignments();
  final labels = await ref.watch(libraryLabelsProvider.future);
  final players = ref.watch(playerDirectoryProvider);
  final l10n = _l10n(ref.watch(localeProvider));
  return [
    for (final e in entries)
      if (sessions[e.clip.sessionId] case final session?)
        () {
          final tags = [for (final id in e.tagIds) ?labels[id]];
          final player = players[e.meta.playerId];
          return LibraryClip(
            entry: e,
            session: session,
            teamId: session.teamId ?? assignments[session.id],
            labels: [for (final t in tags) t.label(l10n)],
            tags: tags,
            playerName: player?.name,
            playerNumber: player?.number,
          );
        }(),
  ];
});

/// Localizations outside the widget tree, so tag names never fall back to internal ids.
AppLocalizations _l10n(Locale? locale) {
  final l = locale ?? PlatformDispatcher.instance.locale;
  return lookupAppLocalizations(l.languageCode == 'en' ? const Locale('en') : const Locale('es'));
}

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
