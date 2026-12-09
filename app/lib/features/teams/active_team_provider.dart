import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences.dart';
import '../club/club_providers.dart';
import 'team_catalog.dart';

/// The team the app is currently working on, persisted per coach in SharedPreferences.
///
/// The stored id is validated against [visibleTeamIdsProvider]: when the active coach cannot see it
/// (or nothing is stored) the first visible team id is used. While the club is still loading the
/// scope is open (every team visible), so nothing is hidden. Builds without any Drift access.
class ActiveTeamNotifier extends Notifier<String?> {
  static const keyPrefix = 'team.activeId';

  String _key() {
    final coachId = ref.read(clubScopeProvider).coachId;
    return coachId == null ? keyPrefix : '$keyPrefix.$coachId';
  }

  @override
  String? build() {
    // Rebuild (and re-validate) when the coach or their visible teams change.
    final coachId = ref.watch(clubScopeProvider.select((s) => s.coachId));
    final visible = ref.watch(visibleTeamIdsProvider);
    final stored = ref
        .read(sharedPreferencesProvider)
        .getString(coachId == null ? keyPrefix : '$keyPrefix.$coachId');
    if (stored != null && (visible == null || visible.contains(stored))) return stored;
    if (visible != null && visible.isNotEmpty) return visible.first;
    return null;
  }

  Future<void> select(String? teamId) async {
    state = teamId;
    final prefs = ref.read(sharedPreferencesProvider);
    if (teamId == null) {
      await prefs.remove(_key());
    } else {
      await prefs.setString(_key(), teamId);
    }
  }
}

final activeTeamIdProvider = NotifierProvider<ActiveTeamNotifier, String?>(ActiveTeamNotifier.new);

/// The active team resolved against the visible catalogue: the stored one when it exists, else the
/// first visible team; null while loading or when there are no teams.
final activeTeamProvider = Provider.autoDispose<TeamSummary?>((ref) {
  final teams = ref.watch(teamCatalogProvider).value;
  if (teams == null || teams.isEmpty) return null;
  final id = ref.watch(activeTeamIdProvider);
  for (final t in teams) {
    if (t.id == id) return t;
  }
  return teams.first;
});
