import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../library/data/library_database.dart';
import '../domain/club_publish_repository.dart';
import 'public_storage.dart';
import 'published_meta.dart';

/// [ClubPublishRepository] on a shared folder ([PublicStorage], Google Drive in the app).
///
/// Layout under the club folder: `published/<teamKey>/<clipId>.mp4` and `<clipId>.meta.json`. The
/// metadata file is written last, so a clip shows up in the list only when both files exist.
/// The Drift table `PublishedClips` is a cache of the metadata: lists and filters read it and
/// never need the network; [refresh] pulls the folder.
class DriveClubPublishRepository implements ClubPublishRepository {
  DriveClubPublishRepository({
    required LibraryDatabase db,
    required PublicStorage storage,
    required this.clubId,
    required this.rootFolderId,
    DateTime Function()? now,
    Future<Directory> Function()? tempDir,
    this.retries = 2,
    this.retryDelay = const Duration(milliseconds: 600),
  })  : _db = db,
        _storage = storage,
        _now = now ?? DateTime.now,
        _tempDir = tempDir ?? (() async => Directory.systemTemp.createTemp('vh_public_'));

  static const publishedFolder = 'published';

  final LibraryDatabase _db;
  final PublicStorage _storage;
  final String? clubId;
  final String rootFolderId;
  final DateTime Function() _now;
  final Future<Directory> Function() _tempDir;

  /// Extra attempts after a transient (offline) failure.
  final int retries;
  final Duration retryDelay;

  Future<T> _retrying<T>(Future<T> Function() op) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await op();
      } on ClubPublicException catch (e) {
        if (!e.transient || attempt >= retries) rethrow;
        await Future<void>.delayed(retryDelay * (attempt + 1));
      }
    }
  }

  // region List

  @override
  Future<List<PublishedClip>> list([PublicFilter filter = PublicFilter.none]) async =>
      _filtered(await _db.publishedOf(clubId), filter);

  @override
  Stream<List<PublishedClip>> watch([PublicFilter filter = PublicFilter.none]) =>
      _db.watchPublished(clubId).map((rows) => _filtered(rows, filter));

  static List<PublishedClip> _filtered(List<PublishedClipRow> rows, PublicFilter filter) => [
        for (final r in rows)
          if (filter.matches(_toClip(r))) _toClip(r),
      ];

  static PublishedClip _toClip(PublishedClipRow r) {
    var tags = const <PublishedTag>[];
    try {
      final decoded = jsonDecode(r.tagsJson);
      if (decoded is List) {
        tags = [for (final t in decoded) if (t is Map<String, dynamic>) PublishedTag.fromJson(t)];
      }
    } catch (_) {}
    return PublishedClip(
      id: r.id,
      clipId: r.clipId,
      title: r.title,
      publishedAt: r.publishedAt,
      teamId: r.teamId,
      teamName: r.teamName,
      category: r.category,
      notes: r.notes,
      durationMs: r.durationMs,
      trimStartMs: r.trimStartMs,
      trimEndMs: r.trimEndMs,
      authorName: r.authorName,
      authorRole: r.authorRole,
      // Rows cached by older versions hold the raw device id: never expose it.
      authorDeviceId: PublishedMeta.opaqueAuthorId(r.authorDeviceId),
      tags: tags,
      collectionName: r.collectionName,
      collectionKind: r.collectionKind,
      sizeBytes: r.sizeBytes,
      downloaded: r.downloaded,
      localClipId: r.localClipId,
    );
  }

  // endregion

  // region Refresh

  /// Tail of the queue of operations that write the cache and the folder. [refresh] replaces the
  /// whole cached snapshot from a listing taken before it ends, so it must not interleave with a
  /// publish/unpublish (the fresh row would be dropped from the cache): they run one at a time.
  Future<void> _queue = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<PublicRefreshResult> refresh() => _serial(_refresh);

  Future<PublicRefreshResult> _refresh() async {
    final pub = await _retrying(() => _storage.findFolder(rootFolderId, publishedFolder));
    if (pub == null) {
      // Nothing was ever published (or the folder was emptied): the cache must say so too.
      await _db.replacePublishedSnapshot(clubId, const []);
      return const PublicRefreshResult(count: 0);
    }
    final cached = {for (final r in await _db.publishedOf(clubId)) r.id: r};
    final rows = <PublishedClipRow>[];
    var skipped = 0;
    final teamFolders = await _retrying(() => _storage.listFolders(pub.id));
    for (final folder in teamFolders) {
      final files = await _retrying(() => _storage.listFiles(folder.id));
      final byName = {for (final f in files) f.name: f};
      for (final file in files) {
        if (!file.name.endsWith(_metaSuffix)) continue;
        final base = file.name.substring(0, file.name.length - _metaSuffix.length);
        final video = byName['$base.mp4'];
        if (video == null) continue; // not committed yet, or its video was removed
        final id = '${folder.name}/$base';
        final known = cached[id];
        if (known != null && known.metaFileId == file.id && known.videoFileId == video.id) {
          rows.add(known);
          continue;
        }
        try {
          final text = await _retrying(() => _storage.readText(file.id));
          final meta = PublishedMeta.tryParse(text, teamKey: folder.name);
          if (meta == null) {
            skipped++;
            continue;
          }
          rows.add(_toRow(meta, id: id, videoFileId: video.id, metaFileId: file.id, sizeBytes: video.sizeBytes));
        } on ClubPublicException catch (e) {
          // One unreadable entry must not hide the others; connection/permission problems do.
          if (e.kind == ClubPublicErrorKind.notFound) {
            skipped++;
            continue;
          }
          rethrow;
        }
      }
    }
    await _db.replacePublishedSnapshot(clubId, rows);
    return PublicRefreshResult(count: rows.length, skipped: skipped);
  }

  static const _metaSuffix = '.meta.json';

  PublishedClipRow _toRow(
    PublishedMeta m, {
    required String id,
    required String videoFileId,
    required String metaFileId,
    int? sizeBytes,
  }) =>
      PublishedClipRow(
        id: id,
        clipId: m.clipId,
        clubId: clubId,
        teamId: m.teamId,
        teamName: m.teamName,
        category: m.category,
        title: m.title,
        notes: m.notes,
        collectionName: m.collectionName,
        collectionKind: m.collectionKind,
        durationMs: m.durationMs,
        trimStartMs: m.trimStartMs,
        trimEndMs: m.trimEndMs,
        authorName: m.authorName,
        authorRole: m.authorRole,
        authorDeviceId: m.authorDeviceId,
        tagsJson: jsonEncode([for (final t in m.tags) t.toJson()]),
        publishedAt: m.publishedAt,
        videoFileId: videoFileId,
        metaFileId: metaFileId,
        sha256: m.sha256,
        sizeBytes: sizeBytes ?? m.sizeBytes,
        downloaded: false,
        localClipId: null,
        localPath: null,
      );

  // endregion

  // region Publish

  @override
  Future<PublishedClip> publish(PublishRequest request) => _serial(() => _publish(request));

  Future<PublishedClip> _publish(PublishRequest request) async {
    final file = File(request.filePath);
    if (!await file.exists() || await file.length() == 0) {
      throw ClubPublicException(ClubPublicErrorKind.notFound, 'No existe el vídeo ${request.filePath}');
    }
    final digest = (await sha256.bind(file.openRead()).first).toString();
    final size = await file.length();
    final teamKey = PublishedMeta.teamKeyOf(request.teamId);
    final key = PublishedMeta.safeClipKey(request.clipId);
    final meta = PublishedMeta(
      clipId: request.clipId,
      teamKey: teamKey,
      teamId: request.teamId,
      teamName: request.teamName,
      category: request.category?.trim().isEmpty ?? true ? null : request.category!.trim(),
      title: request.title,
      notes: request.notes?.trim().isEmpty ?? true ? null : request.notes!.trim(),
      durationMs: request.durationMs,
      trimStartMs: request.trimStartMs,
      trimEndMs: request.trimEndMs,
      authorName: request.author.name,
      authorRole: request.author.role,
      authorDeviceId: PublishedMeta.opaqueAuthorId(request.author.deviceId),
      tags: request.tags,
      collectionName: request.collectionName,
      collectionKind: request.collectionKind,
      sha256: digest,
      sizeBytes: size,
      publishedAt: _now(),
      videoFileName: '$key.mp4',
    );

    final pub = await _retrying(() => _storage.ensureFolder(rootFolderId, publishedFolder));
    final teamFolder = await _retrying(() => _storage.ensureFolder(pub.id, teamKey));
    final existing = await _retrying(() => _storage.listFiles(teamFolder.id));
    final stale = [
      for (final f in existing)
        if (f.name == '$key.mp4' || f.name == '$key$_metaSuffix') f,
    ];

    final videoId = await _retrying(
      () => _storage.upload(path: request.filePath, name: '$key.mp4', mimeType: 'video/mp4', parentId: teamFolder.id),
    );
    final dir = await _tempDir();
    String metaId;
    try {
      final metaFile = File(p.join(dir.path, '$key$_metaSuffix'));
      await metaFile.writeAsString(meta.toJsonString(), flush: true);
      metaId = await _retrying(
        () => _storage.upload(path: metaFile.path, name: '$key$_metaSuffix', mimeType: 'application/json', parentId: teamFolder.id),
      );
    } catch (_) {
      // No metadata: the video would be an unlisted orphan. Remove it, best effort.
      try {
        await _storage.trash(videoId);
      } catch (_) {}
      rethrow;
    } finally {
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
    // The new publication is complete: the previous one (same clip, same team) can go.
    for (final f in stale) {
      try {
        await _storage.trash(f.id);
      } catch (_) {}
    }

    final id = '$teamKey/$key';
    await _db.upsertPublished(_toRow(meta, id: id, videoFileId: videoId, metaFileId: metaId, sizeBytes: size));
    return _toClip((await _db.publishedById(id))!);
  }

  @override
  Future<PublishBatchResult> publishAll(
    List<PublishRequest> requests, {
    void Function(int done, int total)? onProgress,
  }) async {
    var published = 0;
    var failed = 0;
    ClubPublicException? first;
    for (final (i, r) in requests.indexed) {
      try {
        await publish(r);
        published++;
      } on ClubPublicException catch (e) {
        failed++;
        first ??= e;
        // Without a connection or permission, every other clip would fail the same way.
        if (e.kind == ClubPublicErrorKind.notConnected || e.kind == ClubPublicErrorKind.noPermission) {
          failed += requests.length - i - 1;
          break;
        }
      }
      onProgress?.call(i + 1, requests.length);
    }
    return PublishBatchResult(published: published, failed: failed, firstError: first);
  }

  // endregion

  // region Download / unpublish

  @override
  Future<PublishedClip> download(String id, {required String destinationPath}) async {
    final row = await _db.publishedById(id);
    if (row == null) throw ClubPublicException(ClubPublicErrorKind.notFound, id);
    await _retrying(() => _storage.download(fileId: row.videoFileId, destinationPath: destinationPath));
    final expected = row.sha256;
    if (expected != null && expected.isNotEmpty) {
      final actual = (await sha256.bind(File(destinationPath).openRead()).first).toString();
      if (actual != expected) {
        try {
          await File(destinationPath).delete();
        } catch (_) {}
        throw const ClubPublicException(ClubPublicErrorKind.corrupted);
      }
    }
    return _toClip(row);
  }

  @override
  Future<void> markDownloaded(String id, {required String localClipId, required String localPath}) =>
      _db.markPublishedDownloaded(id, localClipId: localClipId, localPath: localPath);

  @override
  bool canUnpublish(PublishedClip clip, PublishActor actor) {
    // Interface-level rule, not security: the author is whatever the metadata file says and any
    // member of the shared folder can still edit or trash its files in Drive.
    if (actor.isClubAdmin) return true;
    final device = clip.authorDeviceId;
    if (device == null || device.isEmpty || device != PublishedMeta.opaqueAuthorId(actor.deviceId)) return false;
    String norm(String? v) => (v ?? '').trim().toLowerCase();
    return norm(clip.authorName) == norm(actor.name);
  }

  @override
  Future<void> unpublish(String id, {required PublishActor actor}) => _serial(() => _unpublish(id, actor));

  Future<void> _unpublish(String id, PublishActor actor) async {
    final row = await _db.publishedById(id);
    if (row == null) return;
    if (!canUnpublish(_toClip(row), actor)) throw ClubPublicException(ClubPublicErrorKind.notAllowed, id);
    try {
      // Metadata first: the clip leaves everybody's list even if the video removal fails.
      await _retrying(() => _storage.trash(row.metaFileId));
    } on ClubPublicException catch (e) {
      if (e.kind != ClubPublicErrorKind.notFound) rethrow;
    }
    try {
      await _retrying(() => _storage.trash(row.videoFileId));
    } on ClubPublicException catch (e) {
      if (e.kind != ClubPublicErrorKind.notFound) rethrow;
    }
    await _db.deletePublished(id);
  }

  // endregion
}
