import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';

/// A link between two items of the library (a document and a video or session).
@immutable
class ContentLinkEntry {
  const ContentLinkEntry({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.kind,
    required this.createdAt,
    this.authorName,
  });

  /// Deterministic id: adding the same link twice (here or from another device) is one link.
  factory ContentLinkEntry.of({
    required String fromId,
    required String toId,
    required String kind,
    required DateTime createdAt,
    String? authorName,
  }) =>
      ContentLinkEntry(
        id: idOf(fromId, toId, kind),
        fromId: fromId,
        toId: toId,
        kind: kind,
        createdAt: createdAt,
        authorName: authorName,
      );

  static String idOf(String fromId, String toId, String kind) =>
      'k1:${crypto.sha256.convert(utf8.encode('vincere-link:$fromId|$toId|$kind')).toString().substring(0, 20)}';

  final String id;
  final String fromId;
  final String toId;

  /// 'document' | 'video' | 'session'.
  final String kind;
  final DateTime createdAt;
  final String? authorName;

  ContentLinkEntry withCreatedAt(DateTime at) =>
      ContentLinkEntry(id: id, fromId: fromId, toId: toId, kind: kind, createdAt: at, authorName: authorName);

  Map<String, Object?> toJson() => {
        'id': id,
        'fromId': fromId,
        'toId': toId,
        'kind': kind,
        'createdAt': createdAt.toUtc().toIso8601String(),
        if (authorName != null) 'authorName': authorName,
      };
}

/// What one or several `_links.json` files hold: the links and the tombstones of the removed ones.
/// Merging is a union, so copies written by different devices converge and a removed link does not
/// come back from an older copy.
@immutable
class ClubLinksContent {
  const ClubLinksContent({this.links = const {}, this.removed = const {}, this.damaged = false});

  /// By link id; includes entries a tombstone has killed (see [alive]).
  final Map<String, ContentLinkEntry> links;

  /// Link id -> when it was removed.
  final Map<String, DateTime> removed;

  /// Something in the file could not be read (or it is of a newer schema): rewriting it would lose
  /// data, so it must not be overwritten.
  final bool damaged;

  /// A link added again after its removal is alive.
  List<ContentLinkEntry> get alive => [
        for (final l in links.values)
          if (!(removed[l.id] != null && !l.createdAt.isAfter(removed[l.id]!))) l,
      ];

  ClubLinksContent merge(ClubLinksContent other) {
    final l = {...links};
    for (final e in other.links.values) {
      final old = l[e.id];
      if (old == null || e.createdAt.isAfter(old.createdAt)) l[e.id] = e;
    }
    final r = {...removed};
    for (final e in other.removed.entries) {
      final old = r[e.key];
      if (old == null || e.value.isAfter(old)) r[e.key] = e.value;
    }
    return ClubLinksContent(links: l, removed: r, damaged: damaged || other.damaged);
  }

  /// With [entry] added; a previous removal of the same link no longer applies to it.
  ClubLinksContent add(ContentLinkEntry entry) {
    final dead = removed[entry.id];
    final e = dead != null && !entry.createdAt.isAfter(dead)
        ? entry.withCreatedAt(dead.add(const Duration(milliseconds: 1)))
        : entry;
    return ClubLinksContent(links: {...links, e.id: e}, removed: removed, damaged: damaged);
  }

  /// With a tombstone for [id] (dated so it also kills an entry written by a clock ahead of ours).
  ClubLinksContent remove(String id, DateTime at) {
    var when = at;
    for (final d in [links[id]?.createdAt, removed[id]]) {
      if (d != null && d.isAfter(when)) when = d;
    }
    return ClubLinksContent(links: {...links}..remove(id), removed: {...removed, id: when}, damaged: damaged);
  }
}

/// The `_links.json` file of a folder: `{schema: 1, links: [{id, fromId, toId, kind, createdAt,
/// authorName}], removed: [{id, removedAt}]}`. Drive is the source of truth; the local
/// `ContentLinks` table mirrors it.
abstract final class ClubLinksFile {
  static const fileName = '_links.json';
  static const schema = 1;

  /// What can be read of [text] (never throws). A blank file is empty, not damaged.
  static ClubLinksContent decode(String text) {
    if (text.trim().isEmpty) return const ClubLinksContent();
    try {
      final j = jsonDecode(text);
      if (j is! Map<String, dynamic>) return const ClubLinksContent(damaged: true);
      final rawLinks = j['links'] ?? const <dynamic>[];
      final rawRemoved = j['removed'] ?? const <dynamic>[];
      final version = j['schema'];
      var damaged = rawLinks is! List || rawRemoved is! List || (version is num && version > schema);
      final links = <String, ContentLinkEntry>{};
      for (final e in rawLinks is List ? rawLinks : const <dynamic>[]) {
        final from = e is Map ? e['fromId'] : null;
        final to = e is Map ? e['toId'] : null;
        final kind = e is Map ? e['kind'] : null;
        if (from is! String || to is! String || kind is! String || from.isEmpty || to.isEmpty) {
          damaged = true;
          continue;
        }
        final rawId = (e as Map)['id'];
        final id = rawId is String && rawId.isNotEmpty ? rawId : ContentLinkEntry.idOf(from, to, kind);
        final created = e['createdAt'];
        final author = e['authorName'];
        links[id] = ContentLinkEntry(
          id: id,
          fromId: from,
          toId: to,
          kind: kind,
          createdAt: (created is String ? DateTime.tryParse(created)?.toLocal() : null) ??
              DateTime.fromMillisecondsSinceEpoch(0),
          authorName: author is String ? author : null,
        );
      }
      final removed = <String, DateTime>{};
      for (final e in rawRemoved is List ? rawRemoved : const <dynamic>[]) {
        final id = e is Map ? e['id'] : null;
        final at = e is Map ? e['removedAt'] : null;
        final when = at is String ? DateTime.tryParse(at)?.toLocal() : null;
        if (id is! String || when == null) {
          damaged = true;
          continue;
        }
        removed[id] = when;
      }
      return ClubLinksContent(links: links, removed: removed, damaged: damaged);
    } catch (_) {
      return const ClubLinksContent(damaged: true);
    }
  }

  /// The live links readable in [text].
  static List<ContentLinkEntry> parse(String text) => decode(text).alive;

  static String encode(Iterable<ContentLinkEntry> links, {Map<String, DateTime> removed = const {}}) =>
      const JsonEncoder.withIndent('  ').convert({
        'schema': schema,
        'links': [for (final l in links) l.toJson()],
        if (removed.isNotEmpty)
          'removed': [
            for (final r in removed.entries) {'id': r.key, 'removedAt': r.value.toUtc().toIso8601String()},
          ],
      });
}
