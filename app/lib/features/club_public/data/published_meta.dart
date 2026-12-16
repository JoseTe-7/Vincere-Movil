import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

import '../../club/club_role.dart';
import '../domain/club_publish_repository.dart';

/// The `<clipId>.meta.json` that travels next to each published video.
///
/// Only what the author chose to publish is here: no session id, no local paths, no other clips.
/// [schema] lets a future version change the format without breaking older apps (they skip
/// entries with a newer schema instead of misreading them).
class PublishedMeta {
  const PublishedMeta({
    required this.clipId,
    required this.teamKey,
    required this.title,
    required this.publishedAt,
    required this.videoFileName,
    this.teamId,
    this.teamName,
    this.category,
    this.notes,
    this.durationMs,
    this.trimStartMs,
    this.trimEndMs,
    this.authorName,
    this.authorRole,
    this.authorDeviceId,
    this.tags = const [],
    this.collectionName,
    this.collectionKind,
    this.collectionId,
    this.thumb,
    this.sha256,
    this.sizeBytes,
    this.scope,
    this.kind,
    this.mime,
  });

  static const format = 'vincerehandball.published-clip';
  static const currentSchema = 2;

  final String clipId;

  /// Folder name under `published/` (the team id, or [teamKeyForClub] for the whole club).
  final String teamKey;
  final String? teamId;
  final String? teamName;
  final String? category;
  final String title;
  final String? notes;
  final int? durationMs;
  final int? trimStartMs;
  final int? trimEndMs;
  final String? authorName;
  final ClubRole? authorRole;
  final String? authorDeviceId;
  final List<PublishedTag> tags;
  final String? collectionName;
  final String? collectionKind;

  /// Stable id of the collection (additive field: apps that do not know it ignore it).
  final String? collectionId;

  /// File name of the published thumbnail next to the video (additive field, optional).
  final String? thumb;
  final String? sha256;
  final int? sizeBytes;

  /// Schema 2 (additive fields; apps that only know schema 1 skip the whole meta and show the
  /// video as a loose file). [scope] wins over the folder it was found in; null in metas v1.
  final PublishScope? scope;

  /// 'video' | 'document' | 'image' (null in metas v1: always a video).
  final String? kind;
  final String? mime;
  final DateTime publishedAt;
  final String videoFileName;

  static const teamKeyForClub = '_club';

  /// Folder-safe form of a team id.
  static String teamKeyOf(String? teamId) {
    final t = teamId?.trim() ?? '';
    if (t.isEmpty) return teamKeyForClub;
    final safe = t.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return safe == teamKeyForClub ? 'team$safe' : safe;
  }

  /// Precedence: the meta's own scope, then the folder it was found in, then whether it has a team.
  static PublishScope resolveScope({PublishScope? meta, PublishScope? path, String? teamId}) =>
      meta ?? path ?? ((teamId?.trim().isNotEmpty ?? false) ? PublishScope.team : PublishScope.club);

  /// Prefix of an opaque author id (see [opaqueAuthorId]).
  static const opaqueAuthorPrefix = 'h1:';

  /// Stable id derived from a device id, so the raw device id is never published or exposed.
  /// Ids already opaque pass through, which keeps metas v1 (raw ids) readable: they are mapped to
  /// the same value on read. Interface-level attribution only; it is not an authentication proof.
  static String? opaqueAuthorId(String? deviceId) {
    final v = deviceId?.trim();
    if (v == null || v.isEmpty) return null;
    if (v.startsWith(opaqueAuthorPrefix)) return v;
    final digest = crypto.sha256.convert(utf8.encode('vincere-author:$v')).toString();
    return '$opaqueAuthorPrefix${digest.substring(0, 24)}';
  }

  static String safeClipKey(String clipId) => clipId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  String get id => '$teamKey/${safeClipKey(clipId)}';

  /// Deterministic collection id from what identifies it: kind, name, team folder and author (the
  /// opaque device id). Two collections that merely share a name in different teams or by different
  /// authors never collide; the same one published again gets the same id. Null without a name.
  static String? collectionIdOf({String? name, String? kind, required String teamKey, String? authorDeviceId}) {
    final n = name?.trim().toLowerCase() ?? '';
    if (n.isEmpty) return null;
    final key = 'vincere-collection:${kind ?? ''}|$n|$teamKey|${opaqueAuthorId(authorDeviceId) ?? ''}';
    return 'c1:${crypto.sha256.convert(utf8.encode(key)).toString().substring(0, 20)}';
  }

  /// File name of the thumbnail of the clip stored as [videoKey] (`<key>.thumb.jpg`).
  static String thumbNameOf(String videoKey) => '$videoKey.thumb.jpg';

  String toJsonString() => const JsonEncoder.withIndent('  ').convert({
        'format': format,
        'schema': currentSchema,
        'clipId': clipId,
        'teamId': teamId,
        'teamName': teamName,
        'category': category,
        'title': title,
        'notes': notes,
        'durationMs': durationMs,
        'trimStartMs': trimStartMs,
        'trimEndMs': trimEndMs,
        'author': {'name': authorName, 'role': authorRole?.name, 'deviceId': authorDeviceId},
        'tags': [for (final t in tags) t.toJson()],
        if (collectionName != null) 'collection': {'name': collectionName, 'kind': collectionKind, if (collectionId != null) 'id': collectionId},
        if (thumb != null) 'thumb': thumb,
        if (scope != null) 'scope': scope!.name,
        if (kind != null) 'kind': kind,
        if (mime != null) 'mime': mime,
        'sha256': sha256,
        'sizeBytes': sizeBytes,
        'publishedAt': publishedAt.toUtc().toIso8601String(),
        'video': videoFileName,
      });

  /// Null when [text] is not a readable metadata file of a schema this app knows.
  static PublishedMeta? tryParse(String text, {required String teamKey}) {
    try {
      final j = jsonDecode(text);
      if (j is! Map<String, dynamic> || j['format'] != format) return null;
      final schema = j['schema'];
      if (schema is! int || schema > currentSchema) return null;
      final clipId = j['clipId'];
      final title = j['title'];
      if (clipId is! String || clipId.isEmpty || title is! String) return null;
      final author = j['author'] is Map<String, dynamic> ? j['author'] as Map<String, dynamic> : const <String, dynamic>{};
      final collection = j['collection'] is Map<String, dynamic> ? j['collection'] as Map<String, dynamic> : null;
      return PublishedMeta(
        clipId: clipId,
        teamKey: teamKey,
        teamId: j['teamId'] as String?,
        teamName: j['teamName'] as String?,
        category: _blankToNull(j['category'] as String?),
        title: title,
        notes: _blankToNull(j['notes'] as String?),
        durationMs: (j['durationMs'] as num?)?.toInt(),
        trimStartMs: (j['trimStartMs'] as num?)?.toInt(),
        trimEndMs: (j['trimEndMs'] as num?)?.toInt(),
        authorName: author['name'] as String?,
        authorRole: ClubRole.values.where((r) => r.name == author['role']).firstOrNull,
        authorDeviceId: opaqueAuthorId(author['deviceId'] as String?),
        tags: [
          for (final t in j['tags'] as List<dynamic>? ?? const [])
            if (t is Map<String, dynamic> && (t['name'] as String?)?.trim().isNotEmpty == true) PublishedTag.fromJson(t),
        ],
        collectionName: collection?['name'] as String?,
        collectionKind: collection?['kind'] as String?,
        collectionId: _blankToNull(collection?['id'] as String?),
        thumb: _blankToNull(j['thumb'] as String?),
        sha256: j['sha256'] as String?,
        sizeBytes: (j['sizeBytes'] as num?)?.toInt(),
        scope: PublishScope.tryParse(j['scope'] as String?),
        kind: const {'video', 'document', 'image'}.contains(j['kind']) ? j['kind'] as String : null,
        mime: _blankToNull(j['mime'] as String?),
        publishedAt: DateTime.tryParse(j['publishedAt'] as String? ?? '')?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0),
        videoFileName: j['video'] as String? ?? '${safeClipKey(clipId)}.mp4',
      );
    } catch (_) {
      return null;
    }
  }

  static String? _blankToNull(String? v) {
    final t = v?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}
