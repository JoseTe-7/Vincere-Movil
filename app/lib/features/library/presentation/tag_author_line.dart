import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../club/club_labels.dart';
import '../data/tag_authors.dart';

/// Discreet «Tag · Author» line under a clip row: one small entry per tag with a known author,
/// the author's role colouring a dot. The caller passes only authors worth showing
/// ([visibleTagAuthors]); with none, nothing is drawn.
class TagAuthorLine extends StatelessWidget {
  const TagAuthorLine({super.key, required this.entries});

  /// Tag label and its author, in tag order.
  final List<({String tag, TagAuthorLabel author})> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      children: [
        for (final e in entries)
          Semantics(
            label: l10n.tagAuthorSemantics(e.tag, e.author.name),
            child: ExcludeSemantics(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: clubRoleColor(theme.colorScheme, e.author.role), shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text('${e.tag} · ${e.author.name}', maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
