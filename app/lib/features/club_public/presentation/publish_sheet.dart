import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';

/// Where and under which category something is published.
class PublishChoice {
  const PublishChoice({this.teamId, this.teamName, this.category});

  /// Null: the whole club.
  final String? teamId;
  final String? teamName;
  final String? category;
}

/// A team the coach may publish for.
class PublishTeamOption {
  const PublishTeamOption({required this.id, required this.name});
  final String id;
  final String name;
}

/// Sheet to choose the team (among those assigned to the coach) and the category of a publication.
/// [wholeClub] adds the "whole club" destination (club administrators). Resolves to null when
/// dismissed.
Future<PublishChoice?> showPublishToClubSheet(
  BuildContext context, {
  required String subject,
  required List<PublishTeamOption> teams,
  required bool wholeClub,
  String? initialTeamId,
  List<String> categories = const [],
}) =>
    showAppSheet<PublishChoice>(
      context,
      builder: (_) => PublishToClubForm(
        subject: subject,
        teams: teams,
        wholeClub: wholeClub,
        initialTeamId: initialTeamId,
        categories: categories,
      ),
    );

class PublishToClubForm extends StatefulWidget {
  const PublishToClubForm({
    super.key,
    required this.subject,
    required this.teams,
    required this.wholeClub,
    this.initialTeamId,
    this.categories = const [],
  });

  final String subject;
  final List<PublishTeamOption> teams;
  final bool wholeClub;
  final String? initialTeamId;
  final List<String> categories;

  @override
  State<PublishToClubForm> createState() => _PublishToClubFormState();
}

class _PublishToClubFormState extends State<PublishToClubForm> {
  static const _clubKey = '__club__';

  late String? _team = _initialTeam();
  String? _category;
  final _custom = TextEditingController();

  String? _initialTeam() {
    final wanted = widget.initialTeamId;
    if (wanted != null && widget.teams.any((t) => t.id == wanted)) return wanted;
    if (widget.teams.isNotEmpty) return widget.teams.first.id;
    return widget.wholeClub ? _clubKey : null;
  }

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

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

  void _submit() {
    final isClub = _team == _clubKey;
    final team = widget.teams.where((t) => t.id == _team).firstOrNull;
    final typed = _custom.text.trim();
    HapticFeedback.lightImpact();
    Navigator.pop(
      context,
      PublishChoice(
        teamId: isClub ? null : team?.id,
        teamName: isClub ? null : team?.name,
        category: typed.isNotEmpty ? typed : _category,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final canPublish = _team != null;
    final options = _categoryOptions(l10n);
    TextStyle? label(BuildContext c) => theme.textTheme.labelLarge?.copyWith(color: muted, fontWeight: FontWeight.w600);

    return FormSheetBody(
      title: l10n.clubPublicPublishAction,
      actionKey: const ValueKey('publish-sheet-confirm'),
      actionLabel: l10n.clubPublicPublishConfirm,
      onSubmit: canPublish ? _submit : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.subject, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        Text(l10n.clubPublicTeamLabel, style: label(context)),
        const SizedBox(height: 8),
        if (widget.teams.isEmpty && !widget.wholeClub)
          Text(l10n.clubPublicNoTeams, key: const ValueKey('publish-sheet-no-teams'), style: theme.textTheme.bodySmall?.copyWith(color: muted))
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in widget.teams)
              ChoiceChip(
                key: ValueKey('publish-team-${t.id}'),
                label: Text(t.name),
                selected: _team == t.id,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => setState(() => _team = t.id),
              ),
            if (widget.wholeClub)
              ChoiceChip(
                key: const ValueKey('publish-team-club'),
                label: Text(l10n.clubPublicWholeClub),
                selected: _team == _clubKey,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => setState(() => _team = _clubKey),
              ),
          ]),
        const SizedBox(height: 16),
        Text(l10n.clubPublicCategoryLabel, style: label(context)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in options)
            ChoiceChip(
              key: ValueKey('publish-category-$c'),
              label: Text(c),
              selected: _category == c && _custom.text.trim().isEmpty,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (on) => setState(() {
                _category = on ? c : null;
                _custom.clear();
              }),
            ),
        ]),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('publish-category-custom'),
          controller: _custom,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 40,
          decoration: InputDecoration(hintText: l10n.clubPublicCategoryHint, counterText: ''),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline, size: 18, color: muted),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.clubPublicPermissionsNote, style: theme.textTheme.bodySmall?.copyWith(color: muted))),
        ]),
      ]),
    );
  }
}
