import 'package:flutter/foundation.dart';

import '../club/club_author.dart';
import '../library/data/clip_meta.dart';
import '../library/data/library_database.dart';
import '../viewer/tags/tags.dart';

/// A library clip with what the dossier filters need: its session, team, folder and tag names.
@immutable
class LibraryClip {
  const LibraryClip({
    required this.entry,
    required this.session,
    required this.teamId,
    required this.labels,
    this.tags = const [],
    this.playerName,
    this.playerNumber,
  });

  final ClipEntry entry;
  final SessionRow session;
  final String? teamId;

  /// Readable (localized) names of the clip's tags (lower-case comparison is done by the filter).
  final List<String> labels;

  /// The clip's tags with their colour, in the same order as [labels] when both come from the library.
  final List<ViewerTag> tags;

  /// The player the clip is about (name and shirt number), if the coach picked one.
  final String? playerName;
  final int? playerNumber;

  String get id => entry.clip.id;

  /// The tag folder (template) of the clip's session.
  String? get templateId => session.templateId;

  ClipRating? get rating => entry.meta.rating;

  /// Who captured or tagged the clip (the person's name only), falling back to the session's author.
  String? get authorName {
    final a = clipAuthorOf(
      clipAuthor: entry.clip.authorName,
      clipRole: entry.clip.authorRole,
      sessionAuthor: session.author,
    );
    return a == null ? null : authorKey(a.name);
  }
}

/// Combinable filters: choices inside a group are alternatives (OR), groups add up (AND).
@immutable
class ClipFilter {
  const ClipFilter({
    this.teamIds = const {},
    this.players = const {},
    this.tags = const {},
    this.sessionIds = const {},
    this.templateIds = const {},
    this.ratings = const {},
    this.authors = const {},
    this.text = '',
  });

  final Set<String> teamIds;

  /// Player names, matched against the clip's player and tag names like the intro assignment does.
  final Set<String> players;
  final Set<String> tags;
  final Set<String> sessionIds;

  /// Tag folders (templates) of the clip's session.
  final Set<String> templateIds;
  final Set<ClipRating> ratings;

  /// Author names (see [LibraryClip.authorName]).
  final Set<String> authors;

  /// Instant search: clip name, notes, player name or number, tags and session name.
  final String text;

  bool get isEmpty =>
      teamIds.isEmpty &&
      players.isEmpty &&
      tags.isEmpty &&
      sessionIds.isEmpty &&
      templateIds.isEmpty &&
      ratings.isEmpty &&
      authors.isEmpty &&
      text.trim().isEmpty;

  /// How many filter groups are active (the search text counts as one).
  int get activeCount => [
        teamIds,
        players,
        tags,
        sessionIds,
        templateIds,
        ratings,
        authors,
        if (text.trim().isNotEmpty) {text},
      ].where((s) => s.isNotEmpty).length;

  ClipFilter copyWith({
    Set<String>? teamIds,
    Set<String>? players,
    Set<String>? tags,
    Set<String>? sessionIds,
    Set<String>? templateIds,
    Set<ClipRating>? ratings,
    Set<String>? authors,
    String? text,
  }) =>
      ClipFilter(
        teamIds: teamIds ?? this.teamIds,
        players: players ?? this.players,
        tags: tags ?? this.tags,
        sessionIds: sessionIds ?? this.sessionIds,
        templateIds: templateIds ?? this.templateIds,
        ratings: ratings ?? this.ratings,
        authors: authors ?? this.authors,
        text: text ?? this.text,
      );

  bool matches(LibraryClip clip) {
    final labels = {for (final l in clip.labels) l.trim().toLowerCase()};
    if (teamIds.isNotEmpty && !(clip.teamId != null && teamIds.contains(clip.teamId))) return false;
    if (sessionIds.isNotEmpty && !sessionIds.contains(clip.session.id)) return false;
    if (templateIds.isNotEmpty && !(clip.templateId != null && templateIds.contains(clip.templateId))) return false;
    if (ratings.isNotEmpty && !(clip.rating != null && ratings.contains(clip.rating))) return false;
    if (authors.isNotEmpty) {
      final a = clip.authorName?.toLowerCase();
      if (a == null || !authors.any((x) => x.trim().toLowerCase() == a)) return false;
    }
    if (players.isNotEmpty) {
      final player = clip.playerName?.trim().toLowerCase();
      final ok = players.any((p) {
        final name = p.trim().toLowerCase();
        return labels.contains(name) || player == name;
      });
      if (!ok) return false;
    }
    if (tags.isNotEmpty && !tags.any((t) => labels.contains(t.trim().toLowerCase()))) return false;
    final q = text.trim().toLowerCase();
    if (q.isNotEmpty) {
      final haystack = [
        clip.session.name,
        clip.entry.clip.title,
        clip.entry.clip.notes,
        clip.playerName,
        if (clip.playerNumber != null) '${clip.playerNumber}',
        ...clip.labels,
      ];
      final number = clip.playerNumber?.toString();
      final hit = haystack.any((s) => s != null && s.toLowerCase().contains(q)) || (number != null && number == q);
      if (!hit) return false;
    }
    return true;
  }

  List<LibraryClip> apply(Iterable<LibraryClip> clips) => [
        for (final c in clips)
          if (matches(c)) c,
      ];
}

/// Toggles [value] in [set], returning a new set.
Set<T> toggled<T>(Set<T> set, T value) => set.contains(value) ? ({...set}..remove(value)) : {...set, value};
