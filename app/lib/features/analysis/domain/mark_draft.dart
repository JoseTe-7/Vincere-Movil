import 'package:flutter/foundation.dart';

/// What the marking pad reports for one tap. The instant is not part of it: whoever owns the clock
/// (video position or match time) reads it at the moment of the callback.
@immutable
class MarkDraft {
  const MarkDraft({
    this.tagIds = const [],
    this.playerIds = const [],
    this.rating,
    this.title,
    this.preMs,
    this.postMs,
  });

  final List<String> tagIds;

  /// The first one is the player of the clip.
  final List<String> playerIds;

  /// A `ClipRating` name.
  final String? rating;
  final String? title;

  /// Margins of this mark; null: the caller's defaults.
  final int? preMs;
  final int? postMs;
}

/// How much of the match each clip takes around the tap.
typedef MarkMargins = ({int preMs, int postMs});
