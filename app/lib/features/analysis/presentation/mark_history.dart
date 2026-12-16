import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../library/data/library_database.dart' show LinkedMomentRow;
import '../../library/library_providers.dart';
import '../../teams/team_catalog.dart';
import '../../viewer/tags/tags.dart';
import '../analysis_providers.dart';
import 'mark_editor_sheet.dart';
import 'mark_labels.dart';

/// The marks of a project, newest first while its match is being played, else in playing order.
/// Lays out at its own height (place it inside a scroll view). A tap calls [onTap], or opens the
/// editor without one; the pencil always opens the editor.
class MarkHistory extends ConsumerWidget {
  const MarkHistory({super.key, required this.projectId, this.onTap});

  final String projectId;
  final ValueChanged<LinkedMomentRow>? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final project = ref.watch(analysisProjectProvider(projectId)).value;
    var marks = ref.watch(projectMarksProvider(projectId)).value ?? const <LinkedMomentRow>[];
    if (marks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(l10n.livetagHistoryEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }
    if (project?.isMatchActive ?? false) {
      marks = [...marks]..sort((a, b) => (b.taggedAtEpochMs ?? 0).compareTo(a.taggedAtEpochMs ?? 0));
    }
    final tags = ref.watch(libraryEnabledProvider)
        ? ref.watch(libraryLabelsProvider).value ?? const <String, ViewerTag>{}
        : const <String, ViewerTag>{};
    final players = ref.watch(playerDirectoryProvider);

    Widget row(LinkedMomentRow mark) {
      final rating = markRating(mark.rating);
      return FlatListRow(
        key: Key('mark-row-${mark.id}'),
        title: markName(l10n, mark, tags),
        meta: [
          markTime(markClockMs(mark, project)),
          if (markPeriod(mark) case final period?) l10n.livetagPeriodName(period),
          ...markPlayerLabels(mark, players),
          mark.note?.trim() ?? '',
        ],
        leading: rating == null
            ? null
            : Icon(markRatingIcon(rating),
                size: 20, color: markRatingColor(context, rating), semanticLabel: ratingName(l10n, rating)),
        trailing: IconButton(
          key: Key('mark-edit-${mark.id}'),
          tooltip: l10n.livetagEditorTitle,
          icon: const Icon(Icons.edit_note_rounded),
          onPressed: () => MarkEditorSheet.show(context, mark),
        ),
        onTap: () => onTap == null ? MarkEditorSheet.show(context, mark) : onTap!(mark),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      for (final (i, mark) in marks.indexed) ...[
        if (i > 0) const FlatDivider(indent: 16),
        row(mark),
      ],
    ]);
  }
}
