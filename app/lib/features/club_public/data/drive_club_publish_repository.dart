import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;

import '../../library/data/clip_thumbnail.dart' show generateClipThumbnailTo;
import '../../library/data/library_database.dart';
import '../domain/club_publish_repository.dart';
import 'club_folder_layout.dart';
import 'club_links_json.dart';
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
    this.maxDepth = 7,
    this.maxCalls = 400,
    this.flushEvery = 5,
    this.priorityTeamIds,
    ClubFolderLayout? layout,
  })  : _db = db,
        _storage = storage,
        _layout = layout ??
            ClubFolderLayout(db: db, storage: storage, rootFolderId: rootFolderId, retries: retries, retryDelay: retryDelay),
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

  /// Teams to index first (the active team and "my teams"), read at each refresh. Compartido_Club
  /// and Recursos_y_Metodologia always go first; the other teams follow until the [maxCalls] budget
  /// runs out (the result is then `truncated` and nothing already cached is lost). The next refresh
  /// resumes with the folders left out, so successive refreshes cover everything.
  final Set<String> Function()? priorityTeamIds;

  final ClubFolderLayout _layout;
  ClubFolderLayout get layout => _layout;

  /// Ids of the files indexed so far -> folder that holds them (to file `_links.json` next to them).
  final _folderOfFile = <String, String>{};

  /// `_links.json` already mirrored: folder id -> ids and times of its files (not read again while
  /// they match).
  final _linksSeen = <String, String>{};

  /// Folders each link was seen in (two devices may have filed it in different ones).
  final _linkFolders = <String, Set<String>>{};

  /// Writes of links per folder, so a walk does not apply a listing older than a write.
  final _linkWrites = <String, int>{};
  final _linkWriting = <String>{};

  /// Folders the last walk did not get to for lack of budget: the next one resumes there.
  var _pending = <_WalkNode>[];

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
      scope: PublishScope.tryParse(r.scope) ?? (r.teamId == null ? PublishScope.club : PublishScope.team),
      kind: r.kind,
      mimeType: r.mimeType,
      webViewLink: r.webViewLink,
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
        await _db.upsertPublishedAll(committed);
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
      noAccess: walk.noAccess,
    );
  }

  /// Walk of the linked folder, priority first: every video, PDF, Google Doc and image becomes a
  /// row. Only listings are made (plus small `.meta.json` / `_links.json` reads); nothing is ever
  /// downloaded. Scope is inherited from the path: `Equipos/<team>/...` -> team (matched to a team
  /// row), `Compartido_Club` -> club, `Recursos_y_Metodologia` -> resource.
  ///
  /// Order: Compartido, Recursos, the priority teams ([priorityTeamIds]) and their subtrees first,
  /// then the other teams, then any other folder. [rows] receives the new rows and is flushed to
  /// the cache every few folders so the UI fills in progressively.
  Future<({int folders, int skipped, bool truncated, List<String> noAccess})> _indexRecursive({
    required String? skipFolderId,
    required Map<String, PublishedClipRow> cached,
    required List<PublishedClipRow> rows,
  }) async {
    final teams = [
      for (final t in await _db.allTeams())
        if (clubId == null || t.clubId == null || t.clubId == clubId) t,
    ];
    final teamByFolderId = <String, TeamRow>{};
    final teamByName = <String, TeamRow>{};
    for (final t in teams) {
      final fid = t.driveFolderId;
      if (fid != null && fid.isNotEmpty) teamByFolderId[fid] = t;
      final fname = t.driveFolderName;
      if (fname != null && fname.isNotEmpty) teamByName.putIfAbsent(ClubFolderLayout.norm(fname), () => t);
    }
    for (final t in teams) {
      teamByName.putIfAbsent(ClubFolderLayout.norm(t.name), () => t);
    }
    final priority = priorityTeamIds?.call() ?? const <String>{};

    final visited = <String>{rootFolderId, ?skipFolderId};
    // 0: first, 1: left out by the previous walk, 2: teams not indexed yet, 3: the rest.
    final queues = [<_WalkNode>[], <_WalkNode>[], <_WalkNode>[], <_WalkNode>[]];
    final heads = [0, 0, 0, 0];
    void enqueue(_WalkNode n) => queues[n.priority == 0 ? 0 : n.priority + 1].add(n);
    bool has(int q) => heads[q] < queues[q].length;
    var resumeTurn = false;
    _WalkNode? next() {
      // Priority and left-over folders take turns, so a small budget cannot starve either.
      if (has(0) && has(1)) {
        final q = resumeTurn ? 1 : 0;
        resumeTurn = !resumeTurn;
        return queues[q][heads[q]++];
      }
      for (var q = 0; q < queues.length; q++) {
        if (has(q)) return queues[q][heads[q]++];
      }
      return null;
    }

    for (final n in _pending) {
      if (!visited.add(n.id)) continue;
      queues[n.priority == 0 || priority.contains(n.teamId) ? 0 : 1].add(n);
    }
    // Survives a restart of the app: teams with nothing cached are walked before the others.
    final indexedTeams = {for (final r in cached.values) ?r.teamId};
    final indexedNames = {for (final r in cached.values) if (r.teamName != null) ClubFolderLayout.norm(r.teamName!)};
    final linkFolders = await _db.linkFolderIds();

    _WalkNode childOf(_WalkNode node, PublicFile child) {
      final n = ClubFolderLayout.norm(child.name);
      if (node.depth == 0) {
        if (n == ClubFolderLayout.normTeams) {
          return _WalkNode(id: child.id, depth: 1, name: child.name, priority: 0, teamsRoot: true, container: true);
        }
        if (n == ClubFolderLayout.normClub) {
          return _WalkNode(id: child.id, depth: 1, name: child.name, priority: 0, scope: PublishScope.club, container: true);
        }
        if (n == ClubFolderLayout.normResources) {
          return _WalkNode(id: child.id, depth: 1, name: child.name, priority: 0, scope: PublishScope.resource, container: true);
        }
        return _WalkNode(id: child.id, depth: 1, name: child.name, priority: 2);
      }
      if (node.teamsRoot) {
        final team = teamByFolderId[child.id] ?? teamByName[n];
        return _WalkNode(
          id: child.id,
          depth: node.depth + 1,
          name: child.name,
          priority: team != null && priority.contains(team.id)
              ? 0
              : (team != null ? indexedTeams.contains(team.id) : indexedNames.contains(n))
                  ? 2
                  : 1,
          scope: PublishScope.team,
          teamId: team?.id,
          teamName: team?.name ?? child.name,
          container: true,
        );
      }
      return _WalkNode(
        id: child.id,
        depth: node.depth + 1,
        name: child.name,
        priority: node.priority,
        scope: node.scope,
        teamId: node.teamId,
        teamName: node.teamName,
      );
    }

    queues[0].add(_WalkNode(id: rootFolderId, depth: 0, priority: 0));
    var folders = 0;
    var calls = 0;
    var skipped = 0;
    var truncated = false;
    final noAccess = <String>[];
    var flushed = rows.length;
    _WalkNode? cut;
    // Folders listed but with metadata left unread for lack of budget.
    final unread = <_WalkNode>[];
    for (var node = next(); node != null; node = next()) {
      if (calls >= maxCalls) {
        truncated = true;
        cut = node;
        break;
      }
      calls++;
      final linkGen = _linkWrites[node.id] ?? 0;
      final PublicListing listing;
      try {
        listing = await _retrying(() => _storage.listChildren(node!.id));
      } on ClubPublicException catch (e) {
        // The linked folder itself failing is a real error; a subfolder that vanished, or that this
        // account may not read (a team's folder), is only reported.
        if (node.depth > 0 && e.kind == ClubPublicErrorKind.notFound) {
          skipped++;
          continue;
        }
        if (node.depth > 0 && e.kind == ClubPublicErrorKind.noPermission) {
          skipped++;
          noAccess.add(node.teamName ?? node.name ?? '');
          continue;
        }
        rethrow;
      }
      folders++;
      if (listing.truncated) truncated = true;
      final byName = {for (final f in listing.children) if (!f.isFolder) f.name: f};

      final linkFiles = [
        for (final f in listing.children)
          if (!f.isFolder && f.name == ClubLinksFile.fileName) f,
      ];
      if (linkFiles.isNotEmpty || (!listing.truncated && linkFolders.contains(node.id))) {
        calls += await _syncLinks(node.id, linkFiles, listing.truncated, linkGen, maxCalls - calls);
      }

      for (final child in listing.children) {
        if (child.isFolder) {
          if (visited.contains(child.id)) continue;
          // Only [_readPublished] reads `published/`, also when it appeared in the middle of a walk.
          if (node.depth == 0 && child.name == publishedFolder) continue;
          if (node.depth + 1 > maxDepth) {
            truncated = true;
            continue;
          }
          visited.add(child.id);
          enqueue(childOf(node, child));
          continue;
        }
        final kind = child.kind;
        // Thumbnails travel next to their videos: they are not library items.
        if (kind == null || child.name.endsWith('.thumb.jpg')) continue;
        _folderOfFile[child.id] = node.id;
        final id = 'drive:${child.id}';
        final known = cached[id];
        final dot = child.name.lastIndexOf('.');
        final base = dot > 0 ? child.name.substring(0, dot) : child.name;
        // Stable across refreshes: Drive's time, else what was cached, else now (only the first time).
        final modified = child.modifiedTime ?? known?.publishedAt ?? _now();
        if (kind != 'video') {
          final fresh = _documentRow(id, base, modified, child, node, known);
          rows.add(known != null && _sameIndexed(known, fresh) ? known : fresh);
          continue;
        }
        final metaFile = byName['$base$_metaSuffix'];
        final defaultThumb = byName[PublishedMeta.thumbNameOf(base)];
        if (known != null &&
            known.videoFileId == child.id &&
            known.metaFileId == (metaFile?.id ?? '') &&
            (metaFile != null || known.publishedAt == modified)) {
          if (metaFile == null) {
            // Nothing to read: only what the path says may have changed (the folder was moved).
            final fresh = _syntheticRow(id, base, node, modified, child, known);
            rows.add(_sameIndexed(known, fresh) ? known : fresh);
          } else {
            // The meta is not read again; the thumbnail named by convention may be new, and the
            // team of its folder may have been created since.
            var row = _withFolderTeam(known, node);
            if (defaultThumb != null && row.thumbFileId != defaultThumb.id) {
              row = row.copyWith(thumbFileId: Value(defaultThumb.id));
            }
            rows.add(row);
          }
          continue;
        }
        PublishedMeta? meta;
        if (metaFile != null && calls >= maxCalls) {
          // Reads count in the request budget: past it, keep what is cached and finish the walk.
          truncated = true;
          if (!unread.contains(node)) unread.add(node);
          if (known != null) {
            rows.add(known);
            continue;
          }
        } else if (metaFile != null) {
          calls++;
          try {
            meta = PublishedMeta.tryParse(
              await _retrying(() => _storage.readText(metaFile.id)),
              // Only keys the collection of a meta that names none: the folder, not its name.
              teamKey: node.id,
            );
          } on ClubPublicException catch (e) {
            if (e.kind != ClubPublicErrorKind.notFound) rethrow;
          }
        }
        if (meta != null) {
          final thumb = (meta.thumb == null ? null : byName[meta.thumb!]) ?? defaultThumb;
          rows.add(_withFolderTeam(
            _toRow(
              meta,
              id: id,
              videoFileId: child.id,
              metaFileId: metaFile!.id,
              thumbFileId: thumb?.id,
              sizeBytes: child.sizeBytes,
              pathScope: node.scope,
              mime: child.mimeType,
            ),
            node,
          ));
        } else {
          rows.add(_syntheticRow(id, base, node, modified, child, known));
        }
      }
      if (folders % flushEvery == 0 && rows.length > flushed) {
        await _db.upsertPublishedAll(rows.sublist(flushed));
        flushed = rows.length;
      }
    }
    // What was left over goes first next time, ahead of what this walk already covered.
    _pending = [
      for (final q in const [1, 2, 3, 0]) ...[
        if (q == 1 && cut != null) cut,
        if (q == 1) ...queues[1].skip(heads[1]),
        if (q == 1) ...unread,
        if (q != 1) ...queues[q].skip(heads[q]),
      ],
    ];
    return (folders: folders, skipped: skipped, truncated: truncated, noAccess: noAccess);
  }

  /// A team-scoped publication whose metadata names no team takes the one of its folder (name even
  /// when no local team matches: it stays team scoped, never club-wide).
  static PublishedClipRow _withFolderTeam(PublishedClipRow row, _WalkNode node) {
    if (node.scope != PublishScope.team || row.scope != PublishScope.team.name) return row;
    if (row.teamId?.isNotEmpty ?? false) return row;
    return row.copyWith(teamId: Value(node.teamId), teamName: Value(row.teamName ?? node.teamName));
  }

  /// Mirrors the `_links.json` files of a folder into the local table, dropping the links of that
  /// folder that are no longer in them (only when all of it was read). Returns the requests made.
  Future<int> _syncLinks(String folderId, List<PublicFile> files, bool listingCut, int writes, int budget) async {
    final signature = ([for (final f in files) '${f.id}@${f.modifiedTime?.millisecondsSinceEpoch ?? -1}']..sort()).join(',');
    if (files.isNotEmpty && _linksSeen[folderId] == signature) return 0;
    if (files.length > budget) return 0;
    var made = 0;
    var complete = !listingCut;
    var content = const ClubLinksContent();
    for (final f in files) {
      made++;
      try {
        content = content.merge(ClubLinksFile.decode(await _retrying(() => _storage.readText(f.id))));
      } on ClubPublicException catch (e) {
        // `unknown`: unreadable content. Connection problems abort the refresh.
        if (e.kind != ClubPublicErrorKind.notFound &&
            e.kind != ClubPublicErrorKind.noPermission &&
            e.kind != ClubPublicErrorKind.unknown) {
          rethrow;
        }
        complete = false;
      }
    }
    if (content.damaged) complete = false;
    await _db.transaction(() async {
      if ((_linkWrites[folderId] ?? 0) != writes || _linkWriting.contains(folderId)) return;
      final alive = content.alive;
      for (final e in alive) {
        await _mirrorLink(e, folderId);
        (_linkFolders[e.id] ??= {}).add(folderId);
      }
      if (complete) {
        final keep = {for (final e in alive) e.id};
        await _db.pruneFolderLinks(folderId, keep);
        for (final entry in _linkFolders.entries) {
          if (!keep.contains(entry.key)) entry.value.remove(folderId);
        }
        _linksSeen[folderId] = signature;
      }
    });
    return made;
  }

  static bool _sameIndexed(PublishedClipRow a, PublishedClipRow b) =>
      a.videoFileId == b.videoFileId &&
      a.metaFileId == b.metaFileId &&
      a.publishedAt == b.publishedAt &&
      a.title == b.title &&
      a.scope == b.scope &&
      a.teamId == b.teamId &&
      a.teamName == b.teamName &&
      a.kind == b.kind &&
      a.mimeType == b.mimeType &&
      a.webViewLink == b.webViewLink &&
      a.collectionName == b.collectionName &&
      a.collectionId == b.collectionId &&
      a.sizeBytes == b.sizeBytes;


  /// Collection of the files of one subfolder: keyed by the folder's own id, so homonymous
  /// subfolders ("Partidos" of every team) stay apart, and every device derives the same one.
  static String? _folderCollectionId(String name, _WalkNode node) =>
      PublishedMeta.collectionIdOf(name: name, kind: 'session', teamKey: node.id, authorDeviceId: null);

  /// Row of a video without metadata. Every video of one subfolder shares the folder-derived
  /// `collectionId`, so they group as one session. Videos right in
  /// a team/scope folder belong to no session.
  PublishedClipRow _syntheticRow(
    String id,
    String title,
    _WalkNode node,
    DateTime modified,
    PublicFile video,
    PublishedClipRow? known,
  ) {
    final folderName = node.container ? null : node.name;
    return PublishedClipRow(
      id: id,
      clipId: id,
      clubId: clubId,
      teamId: node.teamId,
      teamName: node.teamName,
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
          : _folderCollectionId(folderName, node),
      // Keeps the thumbnail already resolved for this video (Drive's preview is the fallback).
      thumbFileId: known?.thumbFileId,
      scope: PublishedMeta.resolveScope(path: node.scope, teamId: node.teamId).name,
      kind: 'video',
      mimeType: video.mimeType,
      webViewLink: video.webViewLink,
    );
  }

  /// Row of a PDF, Google Doc or image: the file itself is the item (no meta, nothing downloaded).
  PublishedClipRow _documentRow(
    String id,
    String title,
    DateTime modified,
    PublicFile file,
    _WalkNode node,
    PublishedClipRow? known,
  ) {
    final folderName = node.container ? null : node.name;
    return PublishedClipRow(
      id: id,
      clipId: id,
      clubId: clubId,
      teamId: node.teamId,
      teamName: node.teamName,
      title: title,
      collectionName: folderName,
      collectionKind: folderName == null ? null : 'session',
      tagsJson: '[]',
      publishedAt: modified,
      videoFileId: file.id,
      metaFileId: '',
      sizeBytes: file.sizeBytes,
      downloaded: false,
      collectionId: folderName == null
          ? null
          : _folderCollectionId(folderName, node),
      thumbFileId: known?.thumbFileId,
      scope: PublishedMeta.resolveScope(path: node.scope, teamId: node.teamId).name,
      kind: file.kind!,
      mimeType: file.mimeType,
      webViewLink: file.webViewLink ??
          (file.isGoogleDoc
              ? 'https://docs.google.com/document/d/${file.id}/edit'
              : 'https://drive.google.com/file/d/${file.id}/view'),
    );
  }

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
    PublishScope? pathScope,
    String? mime,
    String? webViewLink,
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
        scope: PublishedMeta.resolveScope(
          meta: m.scope,
          path: pathScope ?? (m.teamKey == PublishedMeta.teamKeyForClub ? PublishScope.club : null),
          teamId: m.teamId,
        ).name,
        kind: m.kind ?? 'video',
        mimeType: m.mime ?? mime,
        webViewLink: webViewLink,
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

  @override
  Future<PublishedClip> share(ShareRequest request) => _serial(() async {
        try {
          return await _publish(request, shared: true);
        } on ClubPublicException catch (e) {
          // No permission inside a team's folder: "no access to this team", not a club-wide failure.
          if (e.kind == ClubPublicErrorKind.noPermission && e.teamName == null && _effectiveScope(request) == PublishScope.team) {
            throw ClubPublicException(e.kind, e.detail, request.teamName ?? request.teamId);
          }
          rethrow;
        }
      });

  /// Scope actually used: a team scope without a team is the whole club.
  static PublishScope _effectiveScope(PublishRequest r) =>
      r.scope == PublishScope.team && (r.teamId?.trim().isEmpty ?? true) ? PublishScope.club : r.scope;

  /// Folder a shared item goes to: `Equipos/<team>`, `Compartido_Club` or `Recursos_y_Metodologia`.
  Future<PublicFile> _shareFolder(PublishRequest r, PublishScope scope) async {
    switch (scope) {
      case PublishScope.club:
        return _layout.ensureClubFolder();
      case PublishScope.resource:
        return _layout.ensureResourcesFolder();
      case PublishScope.team:
        final team = (await _db.allTeams()).where((t) => t.id == r.teamId).firstOrNull;
        if (team == null) throw ClubPublicException(ClubPublicErrorKind.notFound, 'Equipo ${r.teamId}', r.teamName);
        return _layout.ensureTeamFolder(team);
    }
  }

  Future<PublishedClip> _publish(PublishRequest request, {bool shared = false}) async {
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
    final scope = _effectiveScope(request);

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
        scope: scope,
        kind: 'video',
        mime: 'video/mp4',
      );

      final PublicFile teamFolder;
      if (shared) {
        teamFolder = await _shareFolder(request, scope);
      } else {
        final pub = await _retrying(() => _storage.ensureFolder(rootFolderId, publishedFolder));
        teamFolder = await _retrying(() => _storage.ensureFolder(pub.id, teamKey));
      }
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
      // Shared items live where the walk finds them, under the id the walk gives them.
      final id = shared ? 'drive:$videoId' : '$teamKey/$key';
      if (shared) {
        _folderOfFile[videoId] = teamFolder.id;
        for (final f in stale) {
          if (f.name == '$key.mp4') await _dbWrite('drive:${f.id}', removed: true, () => _db.deletePublished('drive:${f.id}'));
        }
      }
      await _dbWrite(
        id,
        removed: false,
        () => _db.upsertPublished(
          _toRow(
            published,
            id: id,
            videoFileId: videoId,
            metaFileId: metaId,
            thumbFileId: thumbId,
            sizeBytes: size,
            pathScope: scope,
            mime: 'video/mp4',
          ),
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

  // region Links

  Future<void> _mirrorLink(ContentLinkEntry e, String folderId) => _db.upsertLink(ContentLinkRow(
        id: e.id,
        clubId: clubId,
        fromId: e.fromId,
        toId: e.toId,
        kind: e.kind,
        createdAt: e.createdAt,
        authorName: e.authorName,
        folderId: folderId,
      ));

  /// The folder whose `_links.json` holds the links of [fromId]: where that file was indexed, else
  /// the folder of its scope (`Equipos/<team>`, `Compartido_Club`, `Recursos_y_Metodologia`).
  Future<String> _linksFolderOf(String fromId) async {
    final row = await _db.publishedById(fromId);
    final known = row == null ? null : _folderOfFile[row.videoFileId];
    if (known != null) return known;
    if (row == null) return (await _layout.ensureClubFolder()).id;
    final scope = PublishScope.tryParse(row.scope) ?? PublishScope.club;
    // A team's links never fall back to the club-wide folder.
    return (await _shareFolder(
      PublishRequest(
        clipId: row.clipId,
        filePath: '',
        title: row.title,
        author: const PublishActor(name: ''),
        teamId: row.teamId,
        teamName: row.teamName,
        scope: scope,
      ),
      scope,
    ))
        .id;
  }

  Future<List<PublicFile>> _linkFilesOf(String folderId) async {
    final listing = await _retrying(() => _storage.listChildren(folderId));
    return [
      for (final f in listing.children)
        if (!f.isFolder && f.name == ClubLinksFile.fileName) f,
    ];
  }

  /// Read-merge-write of the `_links.json` of [folderId]: every copy is read and merged, the new
  /// file is uploaded and the old ones trashed. If another device writes meanwhile, it starts over.
  /// A damaged copy is never overwritten.
  Future<void> _updateLinksFile(String folderId, ClubLinksContent Function(ClubLinksContent current) change) async {
    _linkWriting.add(folderId);
    final dir = await _tempDir();
    try {
      var written = false;
      for (var attempt = 0; attempt < 3; attempt++) {
        final old = await _linkFilesOf(folderId);
        final ids = {for (final f in old) f.id};
        var current = const ClubLinksContent();
        try {
          for (final f in old) {
            current = current.merge(ClubLinksFile.decode(await _retrying(() => _storage.readText(f.id))));
          }
        } on ClubPublicException catch (e) {
          if (e.kind != ClubPublicErrorKind.notFound) rethrow;
          continue; // replaced while reading
        }
        if (current.damaged) {
          throw const ClubPublicException(
            ClubPublicErrorKind.unknown,
            '${ClubLinksFile.fileName} dañado o de una versión posterior: no se sobrescribe.',
          );
        }
        final updated = change(current);
        // Someone wrote between the read and now: merge their copy too.
        if ((await _linkFilesOf(folderId)).any((f) => !ids.contains(f.id))) continue;

        final tmp = File(p.join(dir.path, ClubLinksFile.fileName));
        await tmp.writeAsString(ClubLinksFile.encode(updated.alive, removed: updated.removed), flush: true);
        final newId = await _retrying(
          () => _storage.upload(path: tmp.path, name: ClubLinksFile.fileName, mimeType: 'application/json', parentId: folderId),
        );
        written = true;
        for (final f in old) {
          try {
            await _retrying(() => _storage.trash(f.id));
          } on ClubPublicException catch (e) {
            // Drive lets only the owner trash a file: someone else's copy stays, which is harmless
            // because every copy is merged and removals are tombstones. Anything else is reported.
            if (e.kind != ClubPublicErrorKind.notFound && e.kind != ClubPublicErrorKind.noPermission) rethrow;
          }
        }
        final after = await _linkFilesOf(folderId);
        if (after.every((f) => f.id == newId || ids.contains(f.id))) return;
      }
      // Our change is in Drive; copies written at the same time are merged by whoever reads them.
      if (!written) {
        throw const ClubPublicException(ClubPublicErrorKind.unknown, 'Otro dispositivo está cambiando los vínculos.');
      }
    } finally {
      _linkWrites[folderId] = (_linkWrites[folderId] ?? 0) + 1;
      _linkWriting.remove(folderId);
      _linksSeen.remove(folderId);
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
  }

  @override
  Future<void> addLink({required String fromId, required String toId, required String kind, String? authorName}) =>
      _serial(() async {
        var entry = ContentLinkEntry.of(fromId: fromId, toId: toId, kind: kind, createdAt: _now(), authorName: authorName);
        final folder = (await _db.linkById(entry.id))?.folderId ?? await _linksFolderOf(fromId);
        await _updateLinksFile(folder, (current) {
          final updated = current.add(entry);
          entry = updated.links[entry.id]!;
          return updated;
        });
        await _mirrorLink(entry, folder);
        (_linkFolders[entry.id] ??= {}).add(folder);
      });

  @override
  Future<void> removeLink(String linkId, {String? fromId}) => _serial(() async {
        final row = await _db.linkById(linkId);
        final folders = <String>{?row?.folderId, ...?_linkFolders[linkId]};
        // No recorded folder: derive it from the index, and make sure the link is really there.
        final derived = folders.isEmpty;
        final from = fromId ?? row?.fromId;
        if (derived) {
          if (from == null) return; // unknown link: nothing here to remove
          folders.add(await _linksFolderOf(from));
        }
        for (final folder in folders) {
          await _updateLinksFile(folder, (current) {
            if (derived && !current.links.containsKey(linkId) && !current.removed.containsKey(linkId)) {
              throw ClubPublicException(ClubPublicErrorKind.notFound, 'Vínculo $linkId no encontrado en Drive.');
            }
            return current.remove(linkId, _now());
          });
        }
        await _db.deleteLink(linkId);
        _linkFolders.remove(linkId);
      });

  // endregion
}

/// A folder of the walk with what it inherits from its path.
class _WalkNode {
  _WalkNode({
    required this.id,
    required this.depth,
    required this.priority,
    this.name,
    this.scope,
    this.teamId,
    this.teamName,
    this.teamsRoot = false,
    this.container = false,
  });

  final String id;
  final int depth;
  final String? name;

  /// 0: first (Compartido, Recursos, priority teams), 1: other teams, 2: anything else.
  final int priority;
  final PublishScope? scope;
  final String? teamId;
  final String? teamName;

  /// The `Equipos` folder: its subfolders are teams.
  final bool teamsRoot;

  /// A scope/team root: videos right in it are not a session.
  final bool container;
}
