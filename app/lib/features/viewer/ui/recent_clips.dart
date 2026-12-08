import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../library/library_providers.dart';
import 'clip_list.dart';

/// Live, compact list of the latest saved clips for the compact console view. It reuses the
/// classic history's [ClipTile] (preview on tap, tag button) and [liveClipsProvider], so nothing
/// about clips is duplicated here.
class RecentClips extends ConsumerWidget {
  const RecentClips({super.key, this.horizontal = false, this.limit = 8});

  /// A single row of cards (under the thumbnail) instead of a vertical list (side panel).
  final bool horizontal;
  final int limit;

  /// Height of the strip in [horizontal] mode (the tile itself is 72 dp tall).
  static const double stripHeight = 76;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clips = ref.watch(liveClipsProvider);
    final recent = clips.take(limit).toList();
    final palette = VincerePalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final decoration = BoxDecoration(
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: palette.heroBorder.withValues(alpha: .5)),
    );
    if (recent.isEmpty) {
      return Container(
        key: const ValueKey('recent-clips-empty'),
        height: horizontal ? stripHeight : null,
        alignment: Alignment.center,
        decoration: decoration,
        child: Text('Aún no hay clips', style: Theme.of(context).textTheme.bodySmall),
      );
    }
    return Container(
      key: const ValueKey('recent-clips'),
      height: horizontal ? stripHeight : null,
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: horizontal
          ? ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 2),
              itemCount: recent.length,
              itemBuilder: (context, i) => SizedBox(
                width: 290,
                child: ClipTile(key: ValueKey('recent-${recent[i].requestId}'), clip: recent[i], siblingClips: recent),
              ),
            )
          : ListView.builder(
              itemCount: recent.length,
              itemBuilder: (context, i) =>
                  ClipTile(key: ValueKey('recent-${recent[i].requestId}'), clip: recent[i], siblingClips: recent),
            ),
    );
  }
}
