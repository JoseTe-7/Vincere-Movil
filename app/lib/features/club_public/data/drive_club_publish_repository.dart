import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../library/data/clip_thumbnail.dart' show generateClipThumbnailTo;
import '../../library/data/library_database.dart';
import '../domain/club_publish_repository.dart';
import 'club_thumbnail_cache.dart';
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
    ClubThumbnailCache? thumbnails,
    Future<String?> Function(String videoPath, String outputPath)? thumbnailMaker,
    this.retries = 2,
    this.retryDelay = const Duration(milliseconds: 600),
    this.maxDepth = 6,
    this.maxCalls = 200,
    this.flushEvery = 5,
  })  : _db = db,
        _storage = storage,
        _thumbs = thumbnails,
        _makeThumbnail = thumbnailMaker ?? ((video, out) => generateClipThumbnailTo(video, out)),
        _now = now ?? DateTime.now,
        _tempDir = tempDir ?? (() async => Directory.systemTemp.createTemp('vh_public_'));

  static const publishedFolder = 'published';

  final LibraryDatabase _db;
  final PublicStorage _storage;
  final String? clubId;
  final String rootFolderId;
  final DateTime Function() _now;
  final Future<Directory> Function() _tempDir;
  final ClubThumbnailCache? _thumbs;

  /// Writes a small JPEG of the video at the given path; null when it cannot (no decoder, web).
  final Future<String?> Function(String videoPath, String outputPath) _makeThumbnail;

  /// Extra attempts after a transient (offline) failure.
  final int retries;
  final Duration retryDelay;

  /// Limits of the recursive indexing: folder depth, listing requests and folders per cache flush.
  final int maxDepth;
  final int maxCalls;
  final int flushEvery;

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
    final teamKey = r.id.contains('/') ? r.id.substring(0, r.id.indexOf('/')) : r.id;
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
      // Rows of metas that predate the stable id: the same deterministic derivation the publisher uses.
      collectionId: r.collectionId ??
          PublishedMeta.collectionIdOf(
            name: r.collectionName,
            kind: r.collectionKind,
            teamKey: teamKey,
            authorDeviceId: r.authorDeviceId,
          ),
      thumbnailRef: r.thumbFileId,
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
  ///
  /// Refreshes (long: they list the whole folder) have their own queue so a publish/unpublish never
  /// waits for one. Instead the writes done meanwhile are logged in [_mutations] and re-applied by
  /// the refresh before and after it commits its snapshot.
  Future<void> _writeQueue = Future<void>.value();
  Future<void> _refreshQueue = Future<void>.value();
  final _mutations = <({String id, bool removed})>[];
  bool _refreshing = false;

  Future<T> _serial<T>(Future<T> Function() op) {
    final result = _writeQueue.then((_) => op());
    _writeQueue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  int _pendingWrites = 0;

  /// Runs a cache write of a publish/unpublish and logs it for a refresh in progress; the write and
  /// its log entry are one unit as far as the refresh commit loop can tell ([_pendingWrites]).
  Future<void> _dbWrite(String id, Future<void> Function() op, {required bool removed}) async {
    _pendingWrites++;
    try {
      await op();
    } finally {
      if (_refreshing) _mutations.add((id: id, removed: removed));
      _pendingWrites--;
    }
  }

  @override
  Future<PublicRefreshResult> refresh() {
    final result = _refreshQueue.then((_) => _refresh());
    _refreshQueue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// [base] with the writes logged so far (0..[end]) applied on top, in order.
  Future<List<PublishedClipRow>> _reconcile(List<PublishedClipRow> base, int end) async {
    final byId = {for (final r in base) r.id: r};
    for (var i = 0; i < end; i++) {
      final m = _mutations[i];
      if (m.removed) {
        byId.remove(m.id);
      } else {
        final row = await _db.publishedById(m.id);
        if (row != null) byId[m.id] = row;
      }
    }
    // A walk that started before `published/` existed indexes its new videos as loose files: the
    // publication (with metadata) wins over that synthetic duplicate.
    final realVideos = {for (final r in byId.values) if (!r.id.startsWith('drive:')) r.videoFileId};
    return [
      for (final r in byId.values)
        if (!(r.id.startsWith('drive:') && realVideos.contains(r.videoFileId))) r,
    ];
  }

  Future<PublicRefreshResult> _refresh() async {
    _mutations.clear();
    _refreshing = true;
    try {
      return await _refreshCore();
    } finally {
      _refreshing = false;
      _mutations.clear();
    }
  }

  Future<PublicRefreshResult> _refreshCore() async {
    final pub = await _retrying(() => _storage.findFolder(rootFolderId, publishedFolder));
    final cached = {for (final r in await _db.publishedOf(clubId)) r.id: r};
    final rows = <PublishedClipRow>[];
    var skipped = 0;
    if (pub != null) {
      final legacy = await _readPublished(pub, cached);
      rows.addAll(legacy.rows);
      skipped += legacy.skipped;
    }
    final walk = await _indexRecursive(skipFolderId: pub?.id, cached: cached, rows: rows);
    skipped += walk.skipped;
    // Publishes/unpublishes that finished while the folder was being listed are not in [rows]:
    // re-apply them, and again if more arrive while committing.
    var committed = rows;
    while (true) {
      final end = _mutations.length;
      committed = await _reconcile(rows, end);
      // A truncated walk did not see everything: it only adds, it never removes what it did not reach.
      if (walk.truncated) {
        for (final r in committed) {
          await _db.upsertPublished(r);
        }
        for (var i = 0; i < end; i++) {
          if (_mutations[i].removed) await _db.deletePublished(_mutations[i].id);
        }
      } else {
        await _db.replacePublishedSnapshot(clubId, committed);
      }
      if (_mutations.length == end && _pendingWrites == 0) break;
      // A write is mid-flight: let it land (and log itself), then commit again.
      if (_pendingWrites > 0) await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    // Not awaited: cleaning the cache must never delay or fail the listing.
    unawaited(_thumbs?.housekeeping());
    return PublicRefreshResult(
      count: committed.length,
      skipped: skipped,
      indexed: committed.length,
      folders: walk.folders + (pub == null ? 0 : 1),
      truncated: walk.truncated,
    );
  }

  /// Breadth-first walk of the linked folder: every `video/*` file becomes a row. Only listings
  /// are made (and small `.meta.json` files read); videos are never downloaded. [rows] receives the
  /// new rows and is flushed to the cache every few folders so the UI fills in progressively.
  Future<({int folders, int skipped, bool truncated})> _indexRecursive({
    required String? skipFolderId,
    required Map<String, PublishedClipRow> cached,
    required List<PublishedClipRow> rows,
  }) async {
    final visited = <String>{rootFolderId, ?skipFolderId};
    final queue = <({String id, int depth, String? name})>[(id: rootFolderId, depth: 0, name: null)];
    var folders = 0;
    var calls = 0;
    var skipped = 0;
    var truncated = false;
    var flushed = rows.length;
    for (var i = 0; i < queue.length; i++) {
      final node = queue[i];
      if (calls >= maxCalls) {
        truncated = true;
        break;
      }
      calls++;
      final PublicListing listing;
      try {
        listing = await _retrying(() => _storage.listChildren(node.id));
      } on ClubPublicException catch (e) {
        // The linked folder itself failing is a real error; a subfolder that vanished is not.
        if (node.depth > 0 && e.kind == ClubPublicErrorKind.notFound) {
          skipped++;
          continue;
        }
        rethrow;
      }
      folders++;
      if (listing.truncated) truncated = true;
      final byName = {for (final f in listing.children) if (!f.isFolder) f.name: f};
      for (final child in listing.children) {
        if (child.isFolder) {
          if (visited.contains(child.id)) continue;
          if (node.depth + 1 > maxDepth) {
            truncated = true;
            continue;
          }
          visited.add(child.id);
          queue.add((id: child.id, depth: node.depth + 1, name: child.name));
          continue;
        }
        if (!child.isVideo) continue;
        final id = 'drive:${child.id}';
        final known = cached[id];
        final dot = child.name.lastIndexOf('.');
        final base = dot > 0 ? child.name.substring(0, dot) : child.name;
        final metaFile = byName['$base$_metaSuffix'];
        // Stable across refreshes: Drive's time, else what was cached, else now (only the first time).
        final modified = child.modifiedTime ?? known?.publishedAt ?? _now();
        if (known != null &&
            known.videoFileId == child.id &&
            known.metaFileId == (metaFile?.id ?? '') &&
            (metaFile != null || known.publishedAt == modified)) {
          rows.add(known);
          continue;
        }
        PublishedMeta? meta;
        if (metaFile != null && calls >= maxCalls) {
          // Reads count in the request budget: past it, keep what is cached and finish the walk.
          truncated = true;
          if (known != null) {
            rows.add(known);
            continue;
          }
        } else if (metaFile != null) {
          calls++;
          try {
            meta = PublishedMeta.tryParse(
              await _retrying(() => _storage.readText(metaFile.id)),
              teamKey: node.name ?? '',
            );
          } on ClubPublicException catch (e) {
            if (e.kind != ClubPublicErrorKind.notFound) rethrow;
          }
        }
        if (meta != null) {
          rows.add(_toRow(meta, id: id, videoFileId: child.id, metaFileId: metaFile!.id, sizeBytes: child.sizeBytes));
        } else {
          rows.add(_syntheticRow(id, base, node.name, modified, child, known));
        }
      }
      if (folders % flushEvery == 0 && rows.length > flushed) {
        for (final r in rows.skip(flushed)) {
          await _db.upsertPublished(r);
        }
        flushed = rows.length;
      }
    }
    return (folders: folders, skipped: skipped, truncated: truncated);
  }

  /// Row of a video without metadata. Every video of one subfolder shares the folder-derived
  /// `collectionId` (stable `teamKey` = folder name), so they group as one session.
  PublishedClipRow _syntheticRow(
    String id,
    String title,
    String? folderName,
    DateTime modified,
    PublicFile video,
    PublishedClipRow? known,
  ) =>
      PublishedClipRow(
        id: id,
        clipId: id,
        clubId: clubId,
        title: title,
        collectionName: folderName,
        collectionKind: folderName == null ? null : 'session',
        tagsJson: '[]',
        publishedAt: modified,
        videoFileId: video.id,
        metaFileId: '',
        sizeBytes: video.sizeBytes,
        downloaded: false,
        collectionId: folderName == null
            ? null
            : PublishedMeta.collectionIdOf(name: folderName, kind: 'session', teamKey: folderName, authorDeviceId: null),
        // Keeps the thumbnail already resolved for this video (Drive's preview is the fallback).
        thumbFileId: known?.thumbFileId,
      );

  Future<({List<PublishedClipRow> rows, int skipped})> _readPublished(
    PublicFile pub,
    Map<String, PublishedClipRow> cached,
  ) async {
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
        final defaultThumb = byName[PublishedMeta.thumbNameOf(base)];
        // A clip published by an older version has no thumbnail until its author republishes it (or
        // never); a cached row is only reused when the thumbnail file is the one it recorded.
        if (known != null &&
            known.metaFileId == file.id &&
            known.videoFileId == video.id &&
            known.thumbFileId == defaultThumb?.id) {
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
          final thumb = (meta.thumb == null ? null : byName[meta.thumb!]) ?? defaultThumb;
          rows.add(_toRow(
            meta,
            id: id,
            videoFileId: video.id,
            metaFileId: file.id,
            thumbFileId: thumb?.id,
            sizeBytes: video.sizeBytes,
          ));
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
    return (rows: rows, skipped: skipped);
  }

  static const _metaSuffix = '.meta.json';

  PublishedClipRow _toRow(
    PublishedMeta m, {
    required String id,
    required String videoFileId,
    required String metaFileId,
    String? thumbFileId,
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
        thumbFileId: thumbFileId,
        collectionId: m.collectionId ??
            PublishedMeta.collectionIdOf(
              name: m.collectionName,
              kind: m.collectionKind,
              teamKey: m.teamKey,
              authorDeviceId: m.authorDeviceId,
            ),
      );

  // endregion

  // region Publish

  @override
  Future<PublishedClip> publish(PublishRequest request) => _serial(() => _publish(request));

  Future<PublishedClip> _publish(PublishRequest request) async {
    final file = File(request.filePath);
    final String digest;
    final int size;
    try {
      size = await file.exists() ? await file.length() : 0;
      if (size == 0) throw const FileSystemException('empty or missing');
      digest = (await sha256.bind(file.openRead()).first).toString();
    } on FileSystemException {
      throw ClubPublicException(ClubPublicErrorKind.notFound, 'No existe el vídeo ${request.filePath}');
    }
    final teamKey = PublishedMeta.teamKeyOf(request.teamId);
    final key = PublishedMeta.safeClipKey(request.clipId);
    final authorId = PublishedMeta.opaqueAuthorId(request.author.deviceId);
    final thumbName = PublishedMeta.thumbNameOf(key);

    final dir = await _tempDir();
    try {
      // The thumbnail is made here, on the publisher's device (the only one that has the video
      // without downloading it). Best effort: without it the list falls back to Drive's preview.
      String? thumbPath;
      try {
        thumbPath = await _makeThumbnail(request.filePath, p.join(dir.path, thumbName));
        if (thumbPath != null && (!await File(thumbPath).exists() || await File(thumbPath).length() == 0)) thumbPath = null;
      } catch (_) {
        thumbPath = null;
      }

      PublishedMeta buildMeta(String? thumb) => PublishedMeta(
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
        authorDeviceId: authorId,
        tags: request.tags,
        collectionName: request.collectionName,
        collectionKind: request.collectionKind,
        collectionId: request.collectionName == null
            ? null
            : (request.collectionId?.trim().isNotEmpty ?? false)
                ? request.collectionId!.trim()
                : PublishedMeta.collectionIdOf(
                    name: request.collectionName,
                    kind: request.collectionKind,
                    teamKey: teamKey,
                    authorDeviceId: authorId,
                  ),
        thumb: thumb,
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
          if (f.name == '$key.mp4' || f.name == '$key$_metaSuffix' || f.name == thumbName) f,
      ];

      final videoId = await _retrying(
        () => _storage.upload(path: request.filePath, name: '$key.mp4', mimeType: 'video/mp4', parentId: teamFolder.id),
      );
      String? thumbId;
      String metaId;
      late final PublishedMeta published;
      try {
        if (thumbPath != null) {
          final path = thumbPath;
          try {
            thumbId = await _retrying(
              () => _storage.upload(path: path, name: thumbName, mimeType: 'image/jpeg', parentId: teamFolder.id),
            );
          } on ClubPublicException catch (e) {
            // A missing thumbnail never blocks the publication, but a lost connection will fail the
            // metadata upload below anyway.
            if (e.kind == ClubPublicErrorKind.notConnected || e.kind == ClubPublicErrorKind.noPermission) rethrow;
          }
        }
        final metaFile = File(p.join(dir.path, '$key$_metaSuffix'));
        // The meta only names a thumbnail that was really uploaded.
        published = buildMeta(thumbId == null ? null : thumbName);
        await metaFile.writeAsString(published.toJsonString(), flush: true);
        metaId = await _retrying(
          () => _storage.upload(path: metaFile.path, name: '$key$_metaSuffix', mimeType: 'application/json', parentId: teamFolder.id),
        );
      } catch (_) {
        // No metadata: the video would be an unlisted orphan. Remove it, best effort.
        for (final orphan in [videoId, ?thumbId]) {
          try {
            await _storage.trash(orphan);
          } catch (_) {}
        }
        rethrow;
      }
      // The new publication is complete: the previous one (same clip, same team) can go.
      for (final f in stale) {
        try {
          await _storage.trash(f.id);
        } catch (_) {}
      }
      final id = '$teamKey/$key';
      await _dbWrite(
        id,
        removed: false,
        () => _db.upsertPublished(
          _toRow(published, id: id, videoFileId: videoId, metaFileId: metaId, thumbFileId: thumbId, sizeBytes: size),
        ),
      );
      return _toClip((await _db.publishedById(id))!);
    } finally {
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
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
      } catch (error) {
        // Any failure (also local I/O) counts as a failed clip: the batch always finishes.
        final e = error is ClubPublicException ? error : ClubPublicException(ClubPublicErrorKind.unknown, '$error');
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
  Future<PlaybackSource> playbackSource(String id) async {
    final row = await _db.publishedById(id);
    if (row == null) throw ClubPublicException(ClubPublicErrorKind.notFound, id);
    // A copy the user chose to keep plays from the library, offline and without a request.
    final local = row.localPath;
    if (row.downloaded && local != null && await File(local).exists()) return LocalPlayback(local);
    return RemotePlayback(
      uri: _storage.streamUri(row.videoFileId),
      headers: ({bool forceRefresh = false}) => _storage.authHeaders(forceRefresh: forceRefresh),
    );
  }

  @override
  Future<File?> thumbnail(String id) async {
    final cache = _thumbs;
    final row = await _db.publishedById(id);
    if (cache == null || row == null) return null;
    final thumbId = row.thumbFileId;
    try {
      if (thumbId != null) {
        return await cache.get('t-$thumbId', () => _storage.readBytes(thumbId));
      }
      // Published before thumbnails existed: the preview Drive made of the video, when it has one.
      return await cache.get('v-${row.videoFileId}', () => _storage.generatedPreview(row.videoFileId));
    } catch (_) {
      return null;
    }
  }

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
      // Videos indexed straight from the folder have no metadata file.
      if (row.metaFileId.isNotEmpty) await _retrying(() => _storage.trash(row.metaFileId));
    } on ClubPublicException catch (e) {
      if (e.kind != ClubPublicErrorKind.notFound) rethrow;
    }
    try {
      await _retrying(() => _storage.trash(row.videoFileId));
    } on ClubPublicException catch (e) {
      if (e.kind != ClubPublicErrorKind.notFound) rethrow;
    }
    await _dbWrite(id, removed: true, () => _db.deletePublished(id));
  }

  // endregion
}
