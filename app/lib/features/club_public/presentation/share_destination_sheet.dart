import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/club_publish_repository.dart';

/// Where something is shared, and under which (optional) category.
class ShareChoice {
  const ShareChoice({required this.scope, this.teamId, this.teamName, this.category});

  final PublishScope scope;

  /// Only for [PublishScope.team].
  final String? teamId;
  final String? teamName;
  final String? category;
}

/// A team the coach may share with.
class ShareTeamOption {
  const ShareTeamOption({required this.id, required this.name});
  final String id;
  final String name;
}

/// One tap shares: each row is a destination. The active team comes first and is marked as the
/// default. Resolves to null when dismissed.
Future<ShareChoice?> showShareDestinationSheet(
  BuildContext context, {
  required String subject,
  required List<ShareTeamOption> teams,
  String? activeTeamId,
  List<String> categories = const [],
}) =>
    showAppSheet<ShareChoice>(
      context,
      builder: (_) => ShareDestinationSheet(
        subject: subject,
        teams: teams,
        activeTeamId: activeTeamId,
        categories: categories,
      ),
    );

class ShareDestinationSheet extends StatefulWidget {
  const ShareDestinationSheet({
    super.key,
    required this.subject,
    required this.teams,
    this.activeTeamId,
    this.categories = const [],
  });

  final String subject;
  final List<ShareTeamOption> teams;
  final String? activeTeamId;

  /// Categories already used in the club, offered next to the standard ones.
  final List<String> categories;

  @override
  State<ShareDestinationSheet> createState() => _ShareDestinationSheetState();
}

class _ShareDestinationSheetState extends State<ShareDestinationSheet> {
  String? _category;

  ShareTeamOption? get _mine =>
      widget.teams.where((t) => t.id == widget.activeTeamId).firstOrNull ?? widget.teams.firstOrNull;

  List<String> _categoryOptions(AppLocalizations l10n) {
    final seen = <String>{};
    return [
      for (final c in [
        l10n.clubPublicCatAttack,
        l10n.clubPublicCatDefense,
        l10n.clubPublicCatTransition,
        l10n.clubPublicCatGoalkeepers,
        l10n.clubPublicCatSetPieces,
        l10n.clubPublicCatTraining,
        ...widget.categories,
      ])
        if (c.trim().isNotEmpty && seen.add(c.trim().toLowerCase())) c.trim(),
    ];
  }

  void _send(PublishScope scope, [ShareTeamOption? team]) {
    HapticFeedback.lightImpact();
    Navigator.pop(context, ShareChoice(scope: scope, teamId: team?.id, teamName: team?.name, category: _category));
  }

  Future<void> _otherTeam(AppLocalizations l10n) async {
    final picked = await showAppPicker<String>(
      context,
      title: l10n.clubShareOtherTeam,
      searchHint: l10n.clubTeamsSearch,
      emptyLabel: l10n.clubTeamsNoResults,
      items: [for (final t in widget.teams) PickerItem(value: t.id, label: t.name)],
      selected: _mine?.id,
    );
    final team = widget.teams.where((t) => t.id == picked?.value).firstOrNull;
    if (team != null && mounted) _send(PublishScope.team, team);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    final mine = _mine;

    Widget row(String key, IconData icon, String title, VoidCallback onTap, {bool preselected = false}) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlatListRow(
              key: ValueKey(key),
              leading: Icon(icon, color: preselected ? scheme.primary : muted),
              title: title,
              titleMaxLines: 3,
              trailing: preselected ? Icon(Icons.check_rounded, color: scheme.primary) : null,
              onTap: onTap,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            ),
            const FlatDivider(indent: 24),
          ],
        );

    return Column(
      key: const ValueKey('share-destination-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.clubShareTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(widget.subject, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('share-category'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const Icon(Icons.sell_outlined),
                label: Text(_category ?? l10n.clubShareCategory),
                onPressed: () async {
                  final r = await showAppPicker<String>(
                    context,
                    title: l10n.clubShareCategory,
                    items: [for (final c in _categoryOptions(l10n)) PickerItem(value: c, label: c)],
                    selected: _category,
                    noneLabel: l10n.clubShareNoCategory,
                    searchable: true,
                    createLabel: l10n.clubPublicCategoryLabel,
                    onCreate: (q) async => q.isEmpty ? null : q,
                  );
                  if (r != null && mounted) setState(() => _category = r.value);
                },
              ),
            ),
          ]),
        ),
        if (mine != null)
          row('share-my-team', Icons.groups_rounded, l10n.clubShareMyTeam(mine.name), () => _send(PublishScope.team, mine), preselected: true)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(l10n.clubPublicNoTeams, key: const ValueKey('share-no-teams'), style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          ),
        if (widget.teams.length > 1)
          row('share-other-team', Icons.swap_horiz_rounded, l10n.clubShareOtherTeam, () => _otherTeam(l10n)),
        row('share-club', Icons.apartment_rounded, l10n.clubShareWholeClub, () => _send(PublishScope.club)),
        row('share-resources', Icons.menu_book_outlined, l10n.clubShareResources, () => _send(PublishScope.resource)),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: Text(l10n.clubShareVideosOnly, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
        ),
      ],
    );
  }
}
