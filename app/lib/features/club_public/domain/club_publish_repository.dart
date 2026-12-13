import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../club/club_role.dart';

/// Why a public-library operation failed. The UI maps each kind to a localized message; the raw
/// [ClubPublicException.detail] is only for the technical line under it.
enum ClubPublicErrorKind {
  /// The club has no shared folder linked on this device.
  notLinked,

  /// There is no connected Google account (or the app is not configured for Google).
  notConnected,

  /// The account cannot read or write the shared folder.
  noPermission,

  /// No connection (or Drive unreachable): retrying later may work.
  offline,

  /// The folder or file does not exist (any more).
  notFound,

  /// A downloaded video does not match the checksum it was published with.
  corrupted,

  /// The coach may not do this (only the author or a club administrator unpublish).
  notAllowed,

  unknown,
}

class ClubPublicException implements Exception {
  const ClubPublicException(this.kind, [this.detail, this.teamName]);

  final ClubPublicErrorKind kind;
  final String? detail;

  /// For [ClubPublicErrorKind.noPermission] inside a team's folder: that team ("no access to this
  /// team"). Null when the whole club folder is out of reach.
  final String? teamName;

  /// A retry has a chance to succeed.
  bool get transient => kind == ClubPublicErrorKind.offline;

  @override
  String toString() => 'ClubPublicException(${kind.name}${detail == null ? '' : ': $detail'})';
}

/// A tag of a published clip, with who applied it.
@immutable
class PublishedTag {
  const PublishedTag({required this.name, this.color = 0xFF9E9E9E, this.authorName, this.authorRole});

  factory PublishedTag.fromJson(Map<String, dynamic> j) => PublishedTag(
        name: (j['name'] as String?)?.trim() ?? '',
        color: j['color'] is num ? (j['color'] as num).toInt() : 0xFF9E9E9E,
        authorName: j['authorName'] as String?,
        authorRole: ClubRole.values.where((r) => r.name == j['authorRole']).firstOrNull,
      );

  final String name;
  final int color;
  final String? authorName;
  final ClubRole? authorRole;

  Map<String, Object?> toJson() => {
        'name': name,
        'color': color,
        if (authorName != null) 'authorName': authorName,
        if (authorRole != null) 'authorRole': authorRole!.name,
      };
}

/// Who is acting: decides whether a publication may be removed.
@immutable
class PublishActor {
  const PublishActor({required this.name, this.role, this.deviceId, this.isClubAdmin = false});

  final String name;
  final ClubRole? role;
  final String? deviceId;
  final bool isClubAdmin;
}

/// Who a publication is for: one team, the whole club, or the club's general resources.
enum PublishScope {
  team,
  club,
  resource;

  static PublishScope? tryParse(String? name) => PublishScope.values.where((s) => s.name == name).firstOrNull;
}

/// What to publish: one clip with the metadata that travels with it. It deliberately carries no
/// session id and no local paths other than the file to upload.
@immutable
class PublishRequest {
  const PublishRequest({
    required this.clipId,
    required this.filePath,
    required this.title,
    required this.author,
    this.teamId,
    this.teamName,
    this.category,
    this.notes,
    this.durationMs,
    this.trimStartMs,
    this.trimEndMs,
    this.tags = const [],
    this.collectionName,
    this.collectionKind,
    this.collectionId,
    this.scope = PublishScope.team,
  });

  /// Where it is filed. [PublishScope.team] without a [teamId] falls back to the whole club.
  final PublishScope scope;

  final String clipId;
  final String filePath;
  final String title;
  final PublishActor author;

  /// Null: the whole club.
  final String? teamId;
  final String? teamName;
  final String? category;
  final String? notes;
  final int? durationMs;
  final int? trimStartMs;
  final int? trimEndMs;
  final List<PublishedTag> tags;

  /// Set when the clip is published as part of a session or a recopilación.
  final String? collectionName;
  final String? collectionKind;

  /// Stable id of that collection, to group its clips. Null: derived from name, team and author.
  final String? collectionId;
}

/// [PublishRequest] with an explicit destination: used by `ClubPublishRepository.share`.
@immutable
class ShareRequest extends PublishRequest {
  const ShareRequest({
    required super.clipId,
    required super.filePath,
    required super.title,
    required super.author,
    required super.scope,
    super.teamId,
    super.teamName,
    super.category,
    super.notes,
    super.durationMs,
    super.trimStartMs,
    super.trimEndMs,
    super.tags,
    super.collectionName,
    super.collectionKind,
    super.collectionId,
  });
}

/// A clip of the public library, as listed (no private data: this is exactly what was published).
@immutable
class PublishedClip {
  const PublishedClip({
    required this.id,
    required this.clipId,
    required this.title,
    required this.publishedAt,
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
    this.thumbnailRef,
    this.sizeBytes,
    this.downloaded = false,
    this.localClipId,
    this.scope = PublishScope.club,
    this.kind = 'video',
    this.mimeType,
    this.webViewLink,
  });

  /// Where it is filed (see [PublishScope]).
  final PublishScope scope;

  /// 'video' | 'document' | 'image'.
  final String kind;
  final String? mimeType;

  /// Link that opens the file in Drive's viewer (documents are opened, never downloaded).
  final String? webViewLink;

  /// `<teamKey>/<clipId>`: unique in the shared folder.
  final String id;

  /// The clip id on the device that published it.
  final String clipId;
  final String title;
  final DateTime publishedAt;
  final String? teamId;
  final String? teamName;
  final String? category;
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

  /// Stable id of the collection (session or recopilación) it was published with: clips with the
  /// same id belong together, whatever the display name. Null when published on its own.
  final String? collectionId;

  /// Changes when the published thumbnail changes (a cache key for the UI); null: published without one.
  final String? thumbnailRef;
  final int? sizeBytes;

  /// A copy of it was imported into this device's library.
  final bool downloaded;
  final String? localClipId;
}

/// Filters of the public list. Null/empty fields do not filter.
@immutable
class PublicFilter {
  const PublicFilter({this.author, this.teamId, this.category, this.scope, this.kind});

  static const none = PublicFilter();

  /// Teams filter value of the clips published for the whole club.
  static const clubWide = '_club';

  final String? author;
  final String? teamId;
  final String? category;
  final PublishScope? scope;

  /// 'video' | 'document' | 'image'.
  final String? kind;

  bool get isEmpty => author == null && teamId == null && category == null && scope == null && kind == null;

  PublicFilter copyWith({
    String? Function()? author,
    String? Function()? teamId,
    String? Function()? category,
    PublishScope? Function()? scope,
    String? Function()? kind,
  }) =>
      PublicFilter(
        author: author == null ? this.author : author(),
        teamId: teamId == null ? this.teamId : teamId(),
        category: category == null ? this.category : category(),
        scope: scope == null ? this.scope : scope(),
        kind: kind == null ? this.kind : kind(),
      );

  bool matches(PublishedClip c) {
    if (author != null && _norm(c.authorName) != _norm(author)) return false;
    if (teamId != null && (c.teamId ?? clubWide) != teamId) return false;
    if (category != null && _norm(c.category) != _norm(category)) return false;
    if (scope != null && c.scope != scope) return false;
    if (kind != null && c.kind != kind) return false;
    return true;
  }

  static String _norm(String? v) => (v ?? '').trim().toLowerCase();

  @override
  bool operator ==(Object other) =>
      other is PublicFilter &&
      other.author == author &&
      other.teamId == teamId &&
      other.category == category &&
      other.scope == scope &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(author, teamId, category, scope, kind);
}

/// Result of pulling the shared folder: [skipped] are entries that could not be read.
@immutable
class PublicRefreshResult {
  const PublicRefreshResult({
    required this.count,
    this.skipped = 0,
    this.indexed = 0,
    this.folders = 0,
    this.truncated = false,
    this.noAccess = const [],
  });
  final int count;
  final int skipped;

  /// Team folders (their names) this account cannot read: show "no access to this team", not an error.
  final List<String> noAccess;

  /// Videos found by the recursive walk (published ones included); [folders] visited folders.
  final int indexed;
  final int folders;

  /// The walk hit its depth/call limits or a page cap: the list may be incomplete.
  final bool truncated;
}

/// Outcome of publishing several clips (a session or a recopilación).
@immutable
class PublishBatchResult {
  const PublishBatchResult({required this.published, required this.failed, this.firstError});
  final int published;
  final int failed;
  final ClubPublicException? firstError;
}

/// Where a public clip is played from. The player never needs to know about Drive.
sealed class PlaybackSource {
  const PlaybackSource();
}

/// A copy already in this device's library.
class LocalPlayback extends PlaybackSource {
  const LocalPlayback(this.path);
  final String path;
}

/// Streamed over HTTP: nothing is downloaded to disk. [headers] returns authorization headers
/// valid right now; with `forceRefresh` it discards the cached credentials first.
class RemotePlayback extends PlaybackSource {
  const RemotePlayback({required this.uri, required this.headers});
  final Uri uri;
  final Future<Map<String, String>> Function({bool forceRefresh}) headers;
}

/// The club's public library: what the coaching staff share with each other.
///
/// This is the only thing the rest of the app knows. Today it is backed by a shared Google Drive
/// folder (`DriveClubPublishRepository`); a backend of its own can replace it without touching the
/// screens. Team permissions are interface visibility, not security: whoever can open the shared
/// folder can read everything in it.
abstract class ClubPublishRepository {
  /// The publications as last pulled (local cache), filtered, newest first. Never touches the network.
  Future<List<PublishedClip>> list([PublicFilter filter = PublicFilter.none]);

  /// Same as [list], as a stream that follows the cache.
  Stream<List<PublishedClip>> watch([PublicFilter filter = PublicFilter.none]);

  /// Pulls the shared folder and updates the cache.
  Future<PublicRefreshResult> refresh();

  /// Uploads one clip and its metadata. Publishing it again replaces the previous publication.
  Future<PublishedClip> publish(PublishRequest request);

  /// Publishes [request] into the folder of its scope (team: `Equipos/<team>`, club:
  /// `Compartido_Club`, resource: `Recursos_y_Metodologia`) and lists it at once.
  Future<PublishedClip> share(ShareRequest request);

  /// Links a document to a video/session (idempotent): written to the folder's `_links.json` in
  /// the shared storage, and mirrored in the local `ContentLinks` table.
  Future<void> addLink({required String fromId, required String toId, required String kind, String? authorName});

  /// Removes the link [linkId] from `_links.json` and the local table. Pass [fromId] (the link's
  /// `fromId`) so its folder can be found when this device has not seen the link in a refresh.
  Future<void> removeLink(String linkId, {String? fromId});

  /// [publish] for each request, one after another; a failing clip does not stop the others.
  Future<PublishBatchResult> publishAll(List<PublishRequest> requests, {void Function(int done, int total)? onProgress});

  /// How to play [id] without saving it: the library copy when this device has one, else a stream.
  /// Never downloads the video ([ClubPublicErrorKind.notFound] when [id] is not listed).
  Future<PlaybackSource> playbackSource(String id);

  /// Small preview image of [id] from the on-device thumbnail cache (downloaded on first use), or
  /// null when there is none or it cannot be fetched (offline): show a placeholder.
  Future<File?> thumbnail(String id);

  /// Downloads the video of [id] to [destinationPath], verifying its checksum. This is the explicit
  /// "save to my library" path; playing never goes through it.
  Future<PublishedClip> download(String id, {required String destinationPath});

  /// Records that a copy of [id] was imported into the local library.
  Future<void> markDownloaded(String id, {required String localClipId, required String localPath});

  /// Whether [actor] may remove [clip]: its author or a club administrator.
  bool canUnpublish(PublishedClip clip, PublishActor actor);

  /// Removes the publication ([ClubPublicErrorKind.notAllowed] when [canUnpublish] says no).
  Future<void> unpublish(String id, {required PublishActor actor});
}
