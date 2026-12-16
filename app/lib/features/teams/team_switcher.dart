import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../club/team_directory_list.dart';
import 'active_team_provider.dart';
import 'team_catalog.dart';

/// Shows the active team and switches it in one tap: tapping a team in the sheet writes
/// [activeTeamIdProvider] and closes it. Lists [myTeamsProvider] (grouped, searchable, lazy).
/// Renders nothing when the coach has no team, and a plain label when they have only one.
class TeamSwitcher extends ConsumerWidget {
  const TeamSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(myTeamsProvider);
    if (teams.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final activeId = ref.watch(activeTeamIdProvider);
    final active = teams.where((t) => t.id == activeId).firstOrNull ?? teams.first;
    final label = Text(
      active.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    );
    if (teams.length == 1) {
      return Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: label);
    }
    return Semantics(
      button: true,
      label: '${l10n.clubTeamSwitchTooltip}: ${active.name}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: Tooltip(
        message: l10n.clubTeamSwitchTooltip,
        child: InkWell(
          key: const ValueKey('team-switcher'),
          borderRadius: BorderRadius.circular(kControlRadius),
          onTap: () => _open(context, ref, teams, active.id),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(child: label),
                const SizedBox(width: 4),
                Icon(Icons.unfold_more, size: 20, color: theme.colorScheme.onSurfaceVariant),
              ]),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref, List<TeamSummary> teams, String activeId) {
    final l10n = AppLocalizations.of(context);
    return showAppSheet<void>(
      context,
      builder: (ctx) => SizedBox(
        height: math.min(MediaQuery.sizeOf(ctx).height * .7, 640),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.clubTeamSwitchTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Expanded(
            child: TeamDirectoryList(
              teams: teams,
              selectedIds: {activeId},
              onTap: (team) {
                HapticFeedback.selectionClick();
                ref.read(activeTeamIdProvider.notifier).select(team.id);
                Navigator.pop(ctx);
              },
            ),
          ),
        ]),
      ),
    );
  }
}
