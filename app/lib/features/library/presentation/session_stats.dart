import 'package:flutter/material.dart';
import 'package:vincere_handball/app/ui_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../quicktag/quick_tag_pad.dart' show ratingColor, ratingIcon;
import '../../teams/team_catalog.dart';
import '../../viewer/tags/tags.dart';
import '../data/clip_meta.dart';
import '../data/library_database.dart';
import '../labels.dart';

/// How a session's clips split by tag, by player and by rating.
@immutable
class SessionStats {
  const SessionStats({
    required this.total,
    required this.byTag,
    required this.byPlayer,
    required this.byRating,
    required this.untagged,
    required this.withoutPlayer,
    required this.unrated,
  });

  final int total;

  /// Clips per tag id (a clip with two tags counts once in each).
  final Map<String, int> byTag;

  /// Clips per player id.
  final Map<String, int> byPlayer;
  final Map<ClipRating, int> byRating;
  final int untagged;
  final int withoutPlayer;
  final int unrated;

  int get positive => byRating[ClipRating.positive] ?? 0;
  int get negative => byRating[ClipRating.negative] ?? 0;
  int get favorite => byRating[ClipRating.favorite] ?? 0;
}

/// Pure counting step (testable): the breakdown of [entries].
SessionStats computeSessionStats(Iterable<ClipEntry> entries) {
  final byTag = <String, int>{};
  final byPlayer = <String, int>{};
  final byRating = <ClipRating, int>{};
  var total = 0;
  var untagged = 0;
  var withoutPlayer = 0;
  var unrated = 0;
  for (final e in entries) {
    total++;
    if (e.tagIds.isEmpty) untagged++;
    for (final id in e.tagIds.toSet()) {
      byTag[id] = (byTag[id] ?? 0) + 1;
    }
    final player = e.meta.playerId;
    if (player == null) {
      withoutPlayer++;
    } else {
      byPlayer[player] = (byPlayer[player] ?? 0) + 1;
    }
    final rating = e.meta.rating;
    if (rating == null) {
      unrated++;
    } else {
      byRating[rating] = (byRating[rating] ?? 0) + 1;
    }
  }
  return SessionStats(
    total: total,
    byTag: byTag,
    byPlayer: byPlayer,
    byRating: byRating,
    untagged: untagged,
    withoutPlayer: withoutPlayer,
    unrated: unrated,
  );
}

/// Collapsible header of a session with the visual breakdown of its clips: counters and bars per
/// tag (goals, turnovers, saves…), per player and per rating (positive against negative).
class SessionStatsPanel extends ConsumerStatefulWidget {
  const SessionStatsPanel({super.key, required this.entries, required this.labels});

  final List<ClipEntry> entries;
  final Map<String, ViewerTag> labels;

  @override
  ConsumerState<SessionStatsPanel> createState() => _SessionStatsPanelState();
}

class _SessionStatsPanelState extends ConsumerState<SessionStatsPanel> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stats = computeSessionStats(widget.entries);
    final summary = [
      l10n.librarySessionClips(stats.total),
      if (stats.positive + stats.negative > 0) l10n.libraryStatsRatingSummary(stats.positive, stats.negative),
    ].join('  ·  ');
    return Padding(
      key: const ValueKey('session-stats'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kControlRadius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            key: const ValueKey('session-stats-toggle'),
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  Icon(Icons.bar_chart_rounded, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(l10n.libraryStatsTitle, style: theme.textTheme.titleSmall),
                  ),
                  Flexible(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  Icon(_open ? Icons.expand_less : Icons.expand_more),
                ]),
              ),
            ),
          ),
          if (_open)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42),
              child: SingleChildScrollView(
                key: const ValueKey('session-stats-body'),
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: stats.total == 0
                    ? Text(l10n.libraryStatsEmpty)
                    : _StatsBody(stats: stats, labels: widget.labels),
              ),
            ),
        ]),
      ),
    );
  }
}

class _StatsBody extends ConsumerWidget {
  const _StatsBody({required this.stats, required this.labels});

  final SessionStats stats;
  final Map<String, ViewerTag> labels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final players = ref.watch(playerDirectoryProvider);

    final tagRows = [
      for (final e in stats.byTag.entries)
        if (labels[e.key] case final tag?) _Bar(label: tag.label(l10n), count: e.value, color: tag.colour),
    ]..sort((a, b) => b.count.compareTo(a.count));
    final playerRows = [
      for (final e in stats.byPlayer.entries)
        _Bar(
          label: players[e.key] == null ? l10n.libraryStatsDeletedPlayer : '${players[e.key]!.number} · ${players[e.key]!.name}',
          count: e.value,
          color: scheme.primary,
        ),
    ]..sort((a, b) => b.count.compareTo(a.count));
    final ratingRows = [
      for (final rating in ClipRating.values)
        _Bar(
          label: ratingLabel(l10n, rating),
          count: stats.byRating[rating] ?? 0,
          color: ratingColor(context, rating),
          icon: ratingIcon(rating),
        ),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Section(l10n.libraryStatsByTag, note: stats.untagged == 0 ? null : l10n.libraryStatsUntagged(stats.untagged), rows: tagRows),
      _Section(l10n.libraryStatsByPlayer, note: stats.withoutPlayer == 0 ? null : l10n.libraryStatsWithoutPlayer(stats.withoutPlayer), rows: playerRows),
      _Section(
        l10n.libraryClipRating,
        note: stats.unrated == 0 ? null : l10n.libraryStatsUnrated(stats.unrated),
        rows: stats.unrated == stats.total ? const [] : ratingRows,
        emptyText: l10n.libraryStatsNoRated,
      ),
    ]);
  }
}

class _Bar {
  const _Bar({required this.label, required this.count, required this.color, this.icon});

  final String label;
  final int count;
  final Color color;
  final IconData? icon;
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.rows, this.note, this.emptyText});

  final String title;
  final List<_Bar> rows;
  final String? note;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final most = rows.fold<int>(1, (m, r) => r.count > m ? r.count : m);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(title.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: .8, color: scheme.onSurfaceVariant))),
          if (note != null) Text(note!, style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
        ]),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          Text(emptyText ?? AppLocalizations.of(context).libraryStatsNoData, style: theme.textTheme.bodySmall)
        else
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                SizedBox(
                  width: 124,
                  child: Row(children: [
                    if (r.icon != null) ...[Icon(r.icon, size: 15, color: r.color), const SizedBox(width: 4)],
                    Expanded(child: Text(r.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall)),
                  ]),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(kChipRadius),
                    child: Stack(children: [
                      Container(height: 14, color: scheme.surfaceContainerHighest),
                      FractionallySizedBox(
                        widthFactor: r.count == 0 ? 0 : (r.count / most).clamp(0.04, 1.0).toDouble(),
                        child: Container(height: 14, color: r.color),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 28,
                  child: Text('${r.count}', textAlign: TextAlign.end, style: theme.textTheme.labelLarge),
                ),
              ]),
            ),
      ]),
    );
  }
}
