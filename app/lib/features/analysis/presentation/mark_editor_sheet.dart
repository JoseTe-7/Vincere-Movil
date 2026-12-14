import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../library/data/clip_meta.dart';
import '../../library/data/library_database.dart' show LinkedMomentRow;
import '../../library/library_providers.dart';
import '../../teams/team_catalog.dart';
import '../../viewer/tags/tags.dart';
import '../analysis_providers.dart';
import 'mark_labels.dart';
import 'mark_margins.dart';

/// Bottom sheet to edit (or delete) one mark.
abstract final class MarkEditorSheet {
  static Future<void> show(BuildContext context, LinkedMomentRow mark) =>
      showAppSheet<void>(context, builder: (_) => _Editor(mark));
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.mark);

  final LinkedMomentRow mark;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final _title = TextEditingController(text: widget.mark.title ?? '');
  late final _note = TextEditingController(text: widget.mark.note ?? '');
  late final _tags = markTagIds(widget.mark.tagIdsJson).toList();
  late final _players = markTagIds(widget.mark.playerIdsJson).toList();
  late ClipRating? _rating = markRating(widget.mark.rating);

  /// A mark without an instant is its whole window after it.
  late final _instant = widget.mark.instantMs ?? widget.mark.startMs;
  late int _pre = widget.mark.instantMs == null ? 0 : widget.mark.preMs ?? 0;
  late int _post = widget.mark.instantMs == null ? widget.mark.endMs - widget.mark.startMs : widget.mark.postMs ?? 0;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = ref.read(analysisRepositoryProvider);
    if (repo == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = AppLocalizations.of(context).livetagEditorSaveFailed;
    final navigator = Navigator.of(context);
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    try {
      await repo.upsertMark(widget.mark.copyWith(
        title: Value(text(_title)),
        note: Value(text(_note)),
        tagIdsJson: jsonEncode(_tags),
        playerIdsJson: Value(_players.isEmpty ? null : jsonEncode(_players)),
        rating: Value(_rating?.name),
        instantMs: Value(_instant),
        preMs: Value(_pre),
        postMs: Value(_post),
        updatedAt: DateTime.now(),
      ));
    } catch (e) {
      debugPrint('Could not save the mark: $e');
      messenger?.showSnackBar(SnackBar(content: Text(failed)));
    }
    navigator.pop();
  }

  Future<void> _delete() async {
    final repo = ref.read(analysisRepositoryProvider);
    if (repo == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = AppLocalizations.of(context);
    Navigator.of(context).pop();
    await repo.deleteMark(widget.mark.id);
    messenger?.showSnackBar(SnackBar(
      content: Text(l10n.livetagMarkDeleted),
      action: SnackBarAction(label: l10n.livetagUndo, onPressed: () => repo.upsertMark(widget.mark)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final project = ref.watch(analysisProjectProvider(widget.mark.sessionId)).value;
    final folders = ref.watch(markTagSetsProvider(l10n)).value ?? const <MarkTagSet>[];
    final known = ref.watch(libraryEnabledProvider)
        ? ref.watch(libraryLabelsProvider).value ?? const <String, ViewerTag>{}
        : const <String, ViewerTag>{};
    final offered = <String, ViewerTag>{
      for (final id in _tags) id: ?known[id],
      for (final tag in folders.firstOrNull?.tags ?? const <ViewerTag>[]) tag.id: tag,
    };
    final rosters = ref.watch(teamRostersProvider).value ?? const <TeamRoster>[];
    final roster = rosters.where((r) => r.id == project?.teamId).firstOrNull;

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Text(text, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(l10n.livetagEditorTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        Text(l10n.livetagEditorInstant(markTime(markClockMs(widget.mark, project))),
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        TextField(
          key: const Key('mark-editor-title'),
          controller: _title,
          decoration: InputDecoration(labelText: l10n.livetagEditorName),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('mark-editor-note'),
          controller: _note,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(labelText: l10n.livetagEditorNote),
        ),
        heading(l10n.livetagPadRating),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final r in ClipRating.values)
            ChoiceChip(
              avatar: Icon(markRatingIcon(r), size: 18, color: markRatingColor(context, r)),
              label: Text(ratingName(l10n, r)),
              selected: _rating == r,
              showCheckmark: false,
              onSelected: (on) => setState(() => _rating = on ? r : null),
            ),
        ]),
        if (offered.isNotEmpty) heading(l10n.livetagPadTags),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final tag in offered.values)
            FilterChip(
              label: Text(tag.label(l10n)),
              selected: _tags.contains(tag.id),
              onSelected: (on) => setState(() => on ? _tags.add(tag.id) : _tags.remove(tag.id)),
            ),
        ]),
        if (roster != null && roster.players.isNotEmpty) ...[
          heading(l10n.livetagPadPlayers),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final p in roster.players)
              FilterChip(
                label: Text(p.shortLabel),
                selected: _players.contains(p.id),
                onSelected: (on) => setState(() => on ? _players.add(p.id) : _players.remove(p.id)),
              ),
          ]),
          if (_players.length > 1) Text(l10n.livetagEditorExtraPlayers, style: theme.textTheme.bodySmall),
        ],
        heading(l10n.livetagPadMargins),
        MarginStepper(label: l10n.livetagPadBefore, ms: _pre, onChanged: (v) => setState(() => _pre = v)),
        MarginStepper(label: l10n.livetagPadAfter, ms: _post, onChanged: (v) => setState(() => _post = v)),
        const SizedBox(height: 16),
        FilledButton(key: const Key('mark-editor-save'), onPressed: _save, child: Text(l10n.livetagEditorSave)),
        const SizedBox(height: 8),
        TextButton.icon(
          key: const Key('mark-editor-delete'),
          onPressed: _delete,
          style: TextButton.styleFrom(foregroundColor: VincerePalette.of(context).danger),
          icon: const Icon(Icons.delete_outline),
          label: Text(l10n.livetagEditorDelete),
        ),
      ]),
    );
  }
}
