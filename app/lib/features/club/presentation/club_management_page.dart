import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation_leading.dart';
import '../../../app/ui_kit.dart';
import '../../../core/widgets/text_input_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../../club_public/presentation/club_public_folder_card.dart';
import '../../library/data/library_database.dart';
import '../../teams/team_catalog.dart';
import '../club_labels.dart';
import '../club_providers.dart';
import '../club_repository.dart';
import '../club_role.dart';
import '../team_directory_list.dart';

/// Administrators only: the coaches of the club and the role each has in each team.
class ClubManagementPage extends ConsumerWidget {
  const ClubManagementPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final club = ref.watch(clubProvider).value;
    final coaches = ref.watch(clubCoachesProvider).value ?? const <CoachProfileRow>[];
    final assignments = ref.watch(clubAssignmentsProvider).value ?? const <TeamAssignmentRow>[];
    final teamList = ref.watch(allTeamsProvider).value ?? const <TeamSummary>[];
    final teams = {for (final t in teamList) t.id: t.name};
    final isAdmin = ref.watch(clubScopeProvider.select((s) => s.isClubAdmin));

    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(l10n.clubManageTitle),
      ),
      floatingActionButton: club == null || !isAdmin
          ? null
          : FloatingActionButton.extended(
              key: const ValueKey('club-add-coach'),
              onPressed: () => _addCoach(context, ref, club.id),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: Text(l10n.clubAddCoach),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: !isAdmin
                ? const SizedBox.shrink()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      SectionHeader(l10n.clubPublicFolderTitle),
                      const Padding(padding: EdgeInsets.only(bottom: 12), child: ClubPublicFolderCard()),
                      SectionHeader(l10n.clubCoachesHeader),
                      for (final coach in coaches)
                        _CoachCard(
                          key: ValueKey('club-coach-${coach.id}'),
                          coach: coach,
                          assignments: [for (final a in assignments) if (a.coachId == coach.id) a],
                          teams: teams,
                          teamList: teamList,
                        ),
                      if (teams.isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                          child: Text(l10n.clubNoTeamsYet,
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _addCoach(BuildContext context, WidgetRef ref, String clubId) async {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final name = await showTextInputDialog(
      context: context,
      title: l10n.clubAddCoach,
      label: l10n.clubCoachNameLabel,
      initialValue: '',
      cancelLabel: material.cancelButtonLabel,
      confirmLabel: material.saveButtonLabel,
      textCapitalization: TextCapitalization.words,
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(clubRepositoryProvider).addCoach(clubId: clubId, fullName: name);
    HapticFeedback.lightImpact();
  }
}

class _CoachCard extends ConsumerWidget {
  const _CoachCard({super.key, required this.coach, required this.assignments, required this.teams, required this.teamList});

  final CoachProfileRow coach;
  final List<TeamAssignmentRow> assignments;
  final Map<String, String> teams;
  final List<TeamSummary> teamList;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final repo = ref.read(clubRepositoryProvider);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(
                coach.fullName.trim().isEmpty ? l10n.clubUnnamedCoach : coach.fullName,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: l10n.clubCoachNameLabel,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _rename(context, repo),
            ),
            IconButton(
              key: ValueKey('club-remove-${coach.id}'),
              tooltip: l10n.clubRemoveCoach,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _remove(context, repo),
            ),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in assignments)
              InputChip(
                key: ValueKey('club-assignment-${a.id}'),
                label: Text('${clubRoleName(l10n, a.role)} · ${a.teamId == null ? l10n.clubWholeClub : (teams[a.teamId] ?? '—')}'),
                avatar: CircleAvatar(backgroundColor: clubRoleColor(theme.colorScheme, a.role), radius: 6),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onDeleted: () {
                  HapticFeedback.selectionClick();
                  repo.unassign(a.id);
                },
              ),
            ActionChip(
              key: ValueKey('club-assign-${coach.id}'),
              avatar: const Icon(Icons.add, size: 18),
              label: Text(l10n.clubAssignRole),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onPressed: () => _assign(context, ref),
            ),
          ]),
        ]),
      ),
    );
  }

  Future<void> _rename(BuildContext context, ClubRepository repo) async {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final name = await showTextInputDialog(
      context: context,
      title: l10n.clubCoachNameLabel,
      label: l10n.clubCoachNameLabel,
      initialValue: coach.fullName,
      cancelLabel: material.cancelButtonLabel,
      confirmLabel: material.saveButtonLabel,
      textCapitalization: TextCapitalization.words,
    );
    if (name != null && name.trim().isNotEmpty) await repo.renameCoach(coach.id, name);
  }

  Future<void> _remove(BuildContext context, ClubRepository repo) async {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.clubRemoveCoach),
        content: Text(l10n.clubRemoveCoachConfirm(coach.fullName.trim().isEmpty ? l10n.clubUnnamedCoach : coach.fullName)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(material.cancelButtonLabel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(material.deleteButtonTooltip)),
        ],
      ),
    );
    if (ok == true) await repo.removeCoach(coach.id);
  }

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
    final choice = await showAppSheet<({Set<String> teamIds, ClubRole role})>(
      context,
      builder: (ctx) => _AssignSheet(teams: teamList),
    );
    if (choice == null) return;
    final clubId = ref.read(clubScopeProvider).clubId;
    if (clubId == null) return;
    HapticFeedback.lightImpact();
    final repo = ref.read(clubRepositoryProvider);
    // One assignment per selected team, each with the chosen role: a coach can be first coach of
    // one team and assistant or monitor of others (the assign call is idempotent per team and role).
    if (choice.role == ClubRole.clubAdmin) {
      await repo.assign(clubId: clubId, coachId: coach.id, teamId: null, role: choice.role);
      return;
    }
    for (final teamId in choice.teamIds) {
      await repo.assign(clubId: clubId, coachId: coach.id, teamId: teamId, role: choice.role);
    }
  }
}

/// Pick a role and one or more teams: the coach gets that role in each of them.
class _AssignSheet extends StatefulWidget {
  const _AssignSheet({required this.teams});

  final List<TeamSummary> teams;

  @override
  State<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends State<_AssignSheet> {
  final Set<String> _teamIds = {};
  ClubRole _role = ClubRole.headCoach;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // The club-wide scope only makes sense for administrators.
    final wholeClub = _role == ClubRole.clubAdmin;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(l10n.clubAssignRole, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(l10n.clubRoleLabel,
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in ClubRole.values)
              ChoiceChip(
                key: ValueKey('club-role-${r.name}'),
                label: Text(clubRoleName(l10n, r)),
                selected: _role == r,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => setState(() {
                  _role = r;
                  if (r == ClubRole.clubAdmin) _teamIds.clear();
                }),
              ),
          ]),
        ),
        if (!wholeClub) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(l10n.clubAssignPickTeams,
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 8),
          if (widget.teams.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(l10n.clubNoTeamsYet, style: theme.textTheme.bodySmall),
            )
          else
            SizedBox(
              height: 320,
              child: TeamDirectoryList(
                teams: widget.teams,
                multiSelect: true,
                selectedIds: _teamIds,
                onTap: (t) => setState(() {
                  if (!_teamIds.remove(t.id)) _teamIds.add(t.id);
                }),
              ),
            ),
        ],
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilledButton(
            key: const ValueKey('club-assign-confirm'),
            onPressed: wholeClub || _teamIds.isNotEmpty
                ? () => Navigator.pop(context, (teamIds: {..._teamIds}, role: _role))
                : null,
            child: Text(wholeClub ? MaterialLocalizations.of(context).saveButtonLabel : l10n.clubAssignSelectedCount(_teamIds.length)),
          ),
        ),
      ]),
    );
  }
}
