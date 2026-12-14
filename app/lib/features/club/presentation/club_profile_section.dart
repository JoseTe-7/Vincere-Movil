import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/ui_kit.dart';
import '../../../core/widgets/text_input_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../../library/data/library_database.dart';
import '../../profile/analyst_profile.dart';
import '../../teams/team_catalog.dart';
import '../club_labels.dart';
import '../club_providers.dart';
import '../club_scope.dart';
import 'club_management_page.dart';

/// «Club» block of the profile screen: club name, the active profile and its teams and roles, and
/// (for club administrators only) the entry to the assignments screen.
class ClubProfileSection extends ConsumerWidget {
  const ClubProfileSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final club = ref.watch(clubProvider).value;
    if (club == null) return const SizedBox.shrink();
    final scope = ref.watch(clubScopeProvider);
    final coach = ref.watch(activeCoachProvider);
    final coaches = ref.watch(clubCoachesProvider).value ?? const <CoachProfileRow>[];
    final teams = {for (final t in ref.watch(allTeamsProvider).value ?? const <TeamSummary>[]) t.id: t.name};
    final mine = _assignmentLabels(l10n, scope, teams);

    return GroupedSection(
      header: l10n.clubSectionHeader,
      footer: l10n.clubSectionFooter,
      children: [
        GroupedTile(
          key: const ValueKey('club-name-tile'),
          icon: Icons.shield_outlined,
          title: l10n.clubNameLabel,
          subtitle: club.name == kDefaultClubName ? l10n.clubNameDefault : club.name,
          chevron: scope.isClubAdmin,
          onTap: scope.isClubAdmin ? () => _rename(context, ref, club) : null,
        ),
        GroupedTile(
          key: const ValueKey('club-active-profile-tile'),
          icon: Icons.switch_account_outlined,
          title: l10n.clubActiveProfile,
          subtitle: _displayName(l10n, coach?.fullName ?? ''),
          chevron: coaches.length > 1,
          onTap: coaches.length > 1 ? () => _pickProfile(context, ref, coaches, coach?.id) : null,
        ),
        GroupedTile(
          key: const ValueKey('club-my-teams-tile'),
          icon: Icons.groups_2_outlined,
          title: l10n.clubMyTeams,
          subtitle: mine.isEmpty ? l10n.clubNoAssignments : mine.join('\n'),
        ),
        if (scope.isClubAdmin)
          GroupedTile(
            key: const ValueKey('club-manage-tile'),
            icon: Icons.admin_panel_settings_outlined,
            title: l10n.clubManage,
            chevron: true,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ClubManagementPage())),
          ),
      ],
    );
  }

  static String _displayName(AppLocalizations l10n, String name) => name.trim().isEmpty ? l10n.clubUnnamedCoach : name;

  /// «Role · Team» lines of a scope's assignments.
  static List<String> _assignmentLabels(AppLocalizations l10n, ClubScope scope, Map<String, String> teams) => [
        for (final a in scope.assignments)
          '${clubRoleName(l10n, a.role)} · ${a.teamId == null ? l10n.clubWholeClub : (teams[a.teamId] ?? '—')}',
      ];

  Future<void> _rename(BuildContext context, WidgetRef ref, ClubRow club) async {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final name = await showTextInputDialog(
      context: context,
      title: l10n.clubNameLabel,
      label: l10n.clubNameLabel,
      initialValue: club.name,
      cancelLabel: materialL10n.cancelButtonLabel,
      confirmLabel: materialL10n.saveButtonLabel,
      textCapitalization: TextCapitalization.words,
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(clubRepositoryProvider).renameClub(club.id, name);
    // The device profile keeps the club name too (it is shown next to the role).
    final profile = ref.read(analystProfileProvider);
    await ref.read(analystProfileProvider.notifier).save(fullName: profile.fullName, club: name, role: profile.role);
    HapticFeedback.lightImpact();
  }

  Future<void> _pickProfile(BuildContext context, WidgetRef ref, List<CoachProfileRow> coaches, String? activeId) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showAppSheet<String>(context, builder: (ctx) {
      final theme = Theme.of(ctx);
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(l10n.clubActiveProfileTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        ),
        for (final c in coaches)
          ListTile(
            key: ValueKey('club-profile-${c.id}'),
            minTileHeight: 56,
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: Text(nameInitials(c.fullName), style: theme.textTheme.labelMedium),
            ),
            title: Text(_displayName(l10n, c.fullName)),
            trailing: c.id == activeId ? Icon(Icons.check_rounded, color: theme.colorScheme.primary) : null,
            onTap: () => Navigator.pop(ctx, c.id),
          ),
      ]);
    });
    if (picked == null) return;
    HapticFeedback.selectionClick();
    await ref.read(activeCoachIdProvider.notifier).select(picked);
  }
}
