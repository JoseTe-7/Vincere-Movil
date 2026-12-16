import 'package:flutter/foundation.dart';

import 'club_publish_repository.dart';

/// Pure grouping of the public library into Club -> team -> session/collection -> clips.
/// It only reads [PublishedClip]; nothing here touches storage or the network.

/// Key of the group that holds the clips published on their own (no session, no collection).
const clubLooseGroupKey = '_loose';

/// `collectionKind` values (mirrors `publishKindSession` / `publishKindDossier`).
const clubKindSession = 'session';
const clubKindDossier = 'dossier';

/// Sum of the known sizes, and whether some clip had none (so the sum is a lower bound).
({int bytes, bool partial}) clubSizeOf(Iterable<PublishedClip> clips) {
  var bytes = 0;
  var partial = false;
  for (final c in clips) {
    final s = c.sizeBytes;
    if (s == null) {
      partial = true;
    } else {
      bytes += s;
    }
  }
  return (bytes: bytes, partial: partial);
}

/// "12.4 MB" style size (decimal point, language neutral).
String clubFormatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var v = bytes / 1024;
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v >= 100 ? 0 : 1)} ${units[i]}';
}

/// A session, a collection or the loose clips of a team.
@immutable
class ClubGroup {
  const ClubGroup({required this.key, required this.kind, required this.name, required this.clips});

  /// Unique inside its team: the `collectionId`, or `n:<kind>|<name>` when there is none, or
  /// [clubLooseGroupKey].
  final String key;

  /// [clubKindSession], [clubKindDossier] or null for loose clips.
  final String? kind;

  /// Null for loose clips (the UI shows its own label).
  final String? name;
  final List<PublishedClip> clips;

  bool get isLoose => key == clubLooseGroupKey;

  /// Newest first, so the cover is the first clip.
  PublishedClip get cover => clips.first;
  DateTime get latest => clips.map((c) => c.publishedAt).reduce((a, b) => a.isAfter(b) ? a : b);
  int get savedCount => clips.where((c) => c.downloaded).length;

  /// Distinct authors, in order of appearance.
  List<String> get authors {
    final seen = <String>{};
    for (final c in clips) {
      final a = (c.authorName ?? '').trim();
      if (a.isNotEmpty) seen.add(a);
    }
    return seen.toList();
  }
}

/// A team (or the whole club) with what it published.
@immutable
class ClubTeam {
  const ClubTeam({required this.key, required this.name, required this.groups});

  /// The team id, or `PublicFilter.clubWide` for publications without a team.
  final String key;
  final String name;
  final List<ClubGroup> groups;

  List<PublishedClip> get clips => [for (final g in groups) ...g.clips];
  DateTime get latest => groups.map((g) => g.latest).reduce((a, b) => a.isAfter(b) ? a : b);
  int get savedCount => groups.fold(0, (n, g) => n + g.savedCount);
}

String _groupKey(PublishedClip c) {
  if (c.collectionId != null && c.collectionId!.isNotEmpty) return c.collectionId!;
  final name = (c.collectionName ?? '').trim();
  if (name.isEmpty) return clubLooseGroupKey;
  return 'n:${c.collectionKind ?? ''}|${name.toLowerCase()}';
}

/// Teams (newest activity first), each with its groups (newest first, loose clips last).
List<ClubTeam> buildClubTree(List<PublishedClip> clips, {required String wholeClubName, required String clubWideKey}) {
  final byTeam = <String, List<PublishedClip>>{};
  final names = <String, String>{};
  for (final c in clips) {
    final key = c.teamId ?? clubWideKey;
    byTeam.putIfAbsent(key, () => []).add(c);
    names.putIfAbsent(key, () => c.teamName ?? (c.teamId == null ? wholeClubName : c.teamId!));
  }
  final teams = <ClubTeam>[];
  byTeam.forEach((key, list) {
    teams.add(ClubTeam(key: key, name: names[key]!, groups: buildClubGroups(list)));
  });
  teams.sort((a, b) => b.latest.compareTo(a.latest));
  return teams;
}

/// The sessions/collections of [list] (newest first, loose items last), whatever their team.
List<ClubGroup> buildClubGroups(List<PublishedClip> list) {
    final byGroup = <String, List<PublishedClip>>{};
    for (final c in list) {
      byGroup.putIfAbsent(_groupKey(c), () => []).add(c);
    }
    final groups = <ClubGroup>[];
    byGroup.forEach((gk, gc) {
      gc.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
      final named = gc.map((c) => (c.collectionName ?? '').trim()).firstWhere((n) => n.isNotEmpty, orElse: () => '');
      final kind = gc.map((c) => c.collectionKind).firstWhere((k) => k != null, orElse: () => null);
      groups.add(ClubGroup(
        key: gk,
        kind: gk == clubLooseGroupKey ? null : (kind ?? clubKindSession),
        name: gk == clubLooseGroupKey ? null : (named.isEmpty ? null : named),
        clips: gc,
      ));
    });
    groups.sort((a, b) {
      if (a.isLoose != b.isLoose) return a.isLoose ? 1 : -1;
      return b.latest.compareTo(a.latest);
    });
    return groups;
}

/// Free-text match over what a clip shows (title, author, team, collection, category, tags).
bool clubClipMatchesQuery(PublishedClip c, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final haystack = [
    c.title,
    c.authorName,
    c.teamName,
    c.collectionName,
    c.category,
    for (final t in c.tags) t.name,
  ].whereType<String>().join('\n').toLowerCase();
  return haystack.contains(q);
}
