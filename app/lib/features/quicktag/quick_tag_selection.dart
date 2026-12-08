import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../library/data/clip_meta.dart';
import '../viewer/tags/tags.dart';

/// What the coach has lined up on the console for the next clip: a player and a rating.
///
/// The player and the action are combined in two taps: touch the player, then touch the action
/// button; the clip is saved with the action's tag, the player and the rating. A player touched
/// with a long press (or while [pinned]) stays selected for the following clips; otherwise the
/// selection is used once and cleared. The rating always applies to one clip only.
@immutable
class QuickTagSelection {
  const QuickTagSelection({this.teamId, this.playerId, this.pinned = false, this.rating});

  /// Team whose players the console lists; null follows the session's team (or the first team).
  final String? teamId;
  final String? playerId;

  /// Keep [playerId] selected after a clip is saved.
  final bool pinned;
  final ClipRating? rating;

  QuickTagSelection copyWith({
    String? teamId,
    bool clearTeam = false,
    String? playerId,
    bool clearPlayer = false,
    bool? pinned,
    ClipRating? rating,
    bool clearRating = false,
  }) =>
      QuickTagSelection(
        teamId: clearTeam ? null : (teamId ?? this.teamId),
        playerId: clearPlayer ? null : (playerId ?? this.playerId),
        pinned: pinned ?? this.pinned,
        rating: clearRating ? null : (rating ?? this.rating),
      );

  ClipMeta get meta => ClipMeta(rating: rating, playerId: playerId);
}

class QuickTagSelectionNotifier extends Notifier<QuickTagSelection> {
  @override
  QuickTagSelection build() => const QuickTagSelection();

  /// Touching the selected player again deselects it (and unpins).
  void togglePlayer(String id) => state = state.playerId == id
      ? state.copyWith(clearPlayer: true, pinned: false)
      : state.copyWith(playerId: id);

  /// Long press: select the player and keep it for the next clips.
  void pinPlayer(String id) => state = state.copyWith(playerId: id, pinned: true);

  void setPinned(bool value) => state = state.copyWith(pinned: value);

  void clearPlayer() => state = state.copyWith(clearPlayer: true, pinned: false);

  /// Touching the selected rating again clears it.
  void toggleRating(ClipRating rating) =>
      state = state.rating == rating ? state.copyWith(clearRating: true) : state.copyWith(rating: rating);

  void setTeam(String? id) => state = id == null
      ? state.copyWith(clearTeam: true, clearPlayer: true, pinned: false)
      : state.copyWith(teamId: id, clearPlayer: true, pinned: false);

  /// Takes what is lined up for a clip being saved and clears the single-use parts.
  ClipMeta consume() {
    final meta = state.meta;
    if (meta.isEmpty) return meta;
    state = state.copyWith(clearRating: true, clearPlayer: !state.pinned);
    return meta;
  }
}

final quickTagSelectionProvider =
    NotifierProvider<QuickTagSelectionNotifier, QuickTagSelection>(QuickTagSelectionNotifier.new);

/// Gives the clip saved by request [requestId] the player and rating lined up on the console.
/// Calling it twice for one save is harmless: the second call adds nothing the first did not.
void applyQuickTagSelection(WidgetRef ref, String requestId) {
  final taken = ref.read(quickTagSelectionProvider.notifier).consume();
  if (taken.isEmpty) return;
  final meta = ref.read(clipMetaProvider.notifier);
  final current = ref.read(clipMetaProvider)[requestId] ?? ClipMeta.none;
  meta.set(requestId, current.merge(taken));
}
