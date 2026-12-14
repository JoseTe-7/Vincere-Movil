import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../library/data/clip_meta.dart';
import '../../library/data/library_database.dart' show AnalysisProjectRow, LinkedMomentRow;
import '../../teams/team_catalog.dart';
import '../../viewer/tags/tags.dart';
import '../domain/analysis_kind.dart';
import '../domain/mark_format.dart';

/// The time shown for a mark: the match clock for a live one (the second half starts at the half
/// duration), else the video position.
int markClockMs(LinkedMomentRow mark, AnalysisProjectRow? project) {
  final instant = mark.instantMs ?? mark.startMs;
  final kickoff = project?.kickoffEpochMs;
  final second = project?.secondHalfKickoffEpochMs;
  final half = project?.halfDurationMs;
  if (mark.sourceType != liveSourceType || mark.period != 2 || kickoff == null || second == null || half == null) {
    return instant;
  }
  return half + instant - (second - kickoff);
}

/// Title, else its tags, else a generic "mark".
String markName(AppLocalizations l10n, LinkedMomentRow mark, Map<String, ViewerTag> tags) {
  final title = mark.title?.trim() ?? '';
  if (title.isNotEmpty) return title;
  final names = [
    for (final id in markTagIds(mark.tagIdsJson))
      if (tags[id] case final tag?) tag.label(l10n),
  ];
  return names.isEmpty ? l10n.livetagPadMark : names.join(', ');
}

/// "7 · Ana" for each known player of the mark.
List<String> markPlayerLabels(LinkedMomentRow mark, Map<String, TeamPlayerSummary> players) =>
    [for (final id in markTagIds(mark.playerIdsJson)) ?players[id]?.shortLabel];

ClipRating? markRating(String? name) => ClipRating.values.where((r) => r.name == name).firstOrNull;

String ratingName(AppLocalizations l10n, ClipRating rating) => switch (rating) {
      ClipRating.positive => l10n.livetagRatingPositive,
      ClipRating.negative => l10n.livetagRatingNegative,
      ClipRating.favorite => l10n.livetagRatingFavorite,
    };

IconData markRatingIcon(ClipRating rating) => switch (rating) {
      ClipRating.positive => Icons.thumb_up_alt_rounded,
      ClipRating.negative => Icons.thumb_down_alt_rounded,
      ClipRating.favorite => Icons.star_rounded,
    };

Color markRatingColor(BuildContext context, ClipRating rating) {
  final palette = VincerePalette.of(context);
  return switch (rating) {
    ClipRating.positive => palette.success,
    ClipRating.negative => palette.danger,
    ClipRating.favorite => palette.favorite,
  };
}
