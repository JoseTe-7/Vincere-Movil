import 'package:flutter/foundation.dart';

import '../library/data/library_database.dart';

/// A library clip with what the dossier filters need: its session, team and tag names.
@immutable
class LibraryClip {
  const LibraryClip({required this.entry, required this.session, required this.teamId, required this.labels});

  final ClipEntry entry;
  final SessionRow session;
  final String? teamId;

  /// Display names of the clip's tags (lower-case comparison is done by the filter).
  final List<String> labels;

  String get id => entry.clip.id;
}

/// Combinable filters: choices inside a group are alternatives (OR), groups add up (AND).
@immutable
class ClipFilter {
  const ClipFilter({
    this.teamIds = const {},
    this.players = const {},
    this.tags = const {},
    this.text = '',
  });

  final Set<String> teamIds;

  /// Player names, matched against the clip's tag names like the intro assignment does.
  final Set<String> players;
  final Set<String> tags;

  /// Rival or session: part of the session name.
  final String text;

  bool get isEmpty => teamIds.isEmpty && players.isEmpty && tags.isEmpty && text.trim().isEmpty;

  ClipFilter copyWith({Set<String>? teamIds, Set<String>? players, Set<String>? tags, String? text}) => ClipFilter(
        teamIds: teamIds ?? this.teamIds,
        players: players ?? this.players,
        tags: tags ?? this.tags,
        text: text ?? this.text,
      );

  bool matches(LibraryClip clip) {
    final labels = {for (final l in clip.labels) l.trim().toLowerCase()};
    if (teamIds.isNotEmpty && !(clip.teamId != null && teamIds.contains(clip.teamId))) return false;
    if (players.isNotEmpty && !players.any((p) => labels.contains(p.trim().toLowerCase()))) return false;
    if (tags.isNotEmpty && !tags.any((t) => labels.contains(t.trim().toLowerCase()))) return false;
    final q = text.trim().toLowerCase();
    if (q.isNotEmpty && !clip.session.name.toLowerCase().contains(q)) return false;
    return true;
  }

  List<LibraryClip> apply(Iterable<LibraryClip> clips) => [
        for (final c in clips)
          if (matches(c)) c,
      ];
}

/// Toggles [value] in [set], returning a new set.
Set<String> toggled(Set<String> set, String value) =>
    set.contains(value) ? ({...set}..remove(value)) : {...set, value};
