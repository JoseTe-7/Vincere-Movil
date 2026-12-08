import 'package:meta/meta.dart';

/// Quick rating of a play (Once-style): good, bad or highlighted.
enum ClipRating {
  positive('Positivo', 'Bien'),
  negative('Negativo', 'Mal'),
  favorite('Favorito', 'Destacado');

  const ClipRating(this.label, this.shortLabel);

  /// Name shown in filters and statistics.
  final String label;

  /// Name shown on the live console buttons.
  final String shortLabel;
}

/// Prefix of the `clip_tags.tag_id` values that are not tags: the clip's rating and its player.
/// The library schema is untouched (`clip_tags` has no foreign key on `tag_id`), so a rating or a
/// player is stored as one more link row, `meta:rating:positive` or `meta:player:<playerId>`, and
/// the database layer keeps those rows apart from the real tags.
const clipMetaPrefix = 'meta:';
const _ratingPrefix = '${clipMetaPrefix}rating:';
const _playerPrefix = '${clipMetaPrefix}player:';

/// What a clip carries besides its tags: a rating and the player it is about.
@immutable
class ClipMeta {
  const ClipMeta({this.rating, this.playerId});

  static const none = ClipMeta();

  final ClipRating? rating;

  /// Id of the player in the team catalogue (`TeamsPage`), if the coach picked one.
  final String? playerId;

  bool get isEmpty => rating == null && playerId == null;

  /// This meta with the fields [other] sets laid over it (a null field of [other] keeps ours).
  ClipMeta merge(ClipMeta other) => ClipMeta(rating: other.rating ?? rating, playerId: other.playerId ?? playerId);

  ClipMeta copyWith({ClipRating? rating, bool clearRating = false, String? playerId, bool clearPlayer = false}) =>
      ClipMeta(
        rating: clearRating ? null : (rating ?? this.rating),
        playerId: clearPlayer ? null : (playerId ?? this.playerId),
      );

  /// The `clip_tags.tag_id` values that store this meta.
  List<String> toLinkIds() => [
        if (rating != null) '$_ratingPrefix${rating!.name}',
        if (playerId != null) '$_playerPrefix$playerId',
      ];

  static bool isMetaId(String id) => id.startsWith(clipMetaPrefix);

  /// Reads the meta out of a clip's link ids (ids that are plain tags are ignored).
  static ClipMeta fromLinkIds(Iterable<String> ids) {
    ClipRating? rating;
    String? player;
    for (final id in ids) {
      if (id.startsWith(_ratingPrefix)) {
        rating = ClipRating.values.asNameMap()[id.substring(_ratingPrefix.length)] ?? rating;
      } else if (id.startsWith(_playerPrefix)) {
        final value = id.substring(_playerPrefix.length);
        if (value.isNotEmpty) player = value;
      }
    }
    return ClipMeta(rating: rating, playerId: player);
  }

  @override
  bool operator ==(Object other) => other is ClipMeta && other.rating == rating && other.playerId == playerId;

  @override
  int get hashCode => Object.hash(rating, playerId);
}
