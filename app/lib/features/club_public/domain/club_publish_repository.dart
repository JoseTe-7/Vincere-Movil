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
  const ClubPublicException(this.kind, [this.detail]);

  final ClubPublicErrorKind kind;
  final String? detail;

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
  });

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
    this.sizeBytes,
    this.downloaded = false,
    this.localClipId,
  });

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
  final int? sizeBytes;

  /// A copy of it was imported into this device's library.
  final bool downloaded;
  final String? localClipId;
}

/// Filters of the public list. Null/empty fields do not filter.
@immutable
class PublicFilter {
  const PublicFilter({this.author, this.teamId, this.category});

  static const none = PublicFilter();

  /// Teams filter value of the clips published for the whole club.
  static const clubWide = '_club';

  final String? author;
  final String? teamId;
  final String? category;

  bool get isEmpty => author == null && teamId == null && category == null;

  PublicFilter copyWith({String? Function()? author, String? Function()? teamId, String? Function()? category}) =>
      PublicFilter(
        author: author == null ? this.author : author(),
        teamId: teamId == null ? this.teamId : teamId(),
        category: category == null ? this.category : category(),
      );

  bool matches(PublishedClip c) {
    if (author != null && _norm(c.authorName) != _norm(author)) return false;
    if (teamId != null && (c.teamId ?? clubWide) != teamId) return false;
    if (category != null && _norm(c.category) != _norm(category)) return false;
    return true;
  }

  static String _norm(String? v) => (v ?? '').trim().toLowerCase();

  @override
  bool operator ==(Object other) =>
      other is PublicFilter && other.author == author && other.teamId == teamId && other.category == category;

  @override
  int get hashCode => Object.hash(author, teamId, category);
}

/// Result of pulling the shared folder: [skipped] are entries that could not be read.
@immutable
class PublicRefreshResult {
  const PublicRefreshResult({required this.count, this.skipped = 0});
  final int count;
  final int skipped;
}

/// Outcome of publishing several clips (a session or a recopilación).
@immutable
class PublishBatchResult {
  const PublishBatchResult({required this.published, required this.failed, this.firstError});
  final int published;
  final int failed;
  final ClubPublicException? firstError;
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

  /// [publish] for each request, one after another; a failing clip does not stop the others.
  Future<PublishBatchResult> publishAll(List<PublishRequest> requests, {void Function(int done, int total)? onProgress});

  /// Downloads the video of [id] to [destinationPath], verifying its checksum.
  Future<PublishedClip> download(String id, {required String destinationPath});

  /// Records that a copy of [id] was imported into the local library.
  Future<void> markDownloaded(String id, {required String localClipId, required String localPath});

  /// Whether [actor] may remove [clip]: its author or a club administrator.
  bool canUnpublish(PublishedClip clip, PublishActor actor);

  /// Removes the publication ([ClubPublicErrorKind.notAllowed] when [canUnpublish] says no).
  Future<void> unpublish(String id, {required PublishActor actor});
}
