import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/capture_activity.dart';
import '../analysis/analysis_providers.dart';
import '../club/club_providers.dart';
import '../library/data/clip_meta.dart';
import '../library/data/library_database.dart';
import '../library/library_providers.dart';
import '../profile/analyst_profile.dart';
import '../teams/team_catalog.dart';
import 'youtube_media_gateway.dart';

enum YoutubeExportPhase { idle, downloading, cutting, done, cancelled, error }

enum YoutubeExportError {
  invalidUrl,
  download,
  diskFull,
  cachePurged,
  cut,
  save,
  generic,
  blockedCapture,
  blockedBusy,
  notSynced,
}

/// Why a mark gives no clip.
enum YoutubeSkipReason { outOfRange, tooShort }

typedef YoutubeExportFailure = ({String momentId, YoutubeExportError error});
typedef YoutubeSkippedMark = ({String momentId, YoutubeSkipReason reason});

@immutable
class YoutubeClipExportState {
  const YoutubeClipExportState({
    this.phase = YoutubeExportPhase.idle,
    this.projectId,
    this.progress,
    this.etaSeconds,
    this.done = 0,
    this.total = 0,
    this.failed = const [],
    this.skipped = const [],
    this.sessionId,
    this.error,
  });

  final YoutubeExportPhase phase;
  final String? projectId;

  /// Download percentage (0..100), null while unknown.
  final double? progress;
  final int? etaSeconds;

  /// Clips saved, of [total].
  final int done;
  final int total;
  final List<YoutubeExportFailure> failed;
  final List<YoutubeSkippedMark> skipped;

  /// The library session with the clips; null when none was saved.
  final String? sessionId;

  /// What stopped the whole export ([YoutubeExportPhase.error]).
  final YoutubeExportError? error;

  bool get running => phase == YoutubeExportPhase.downloading || phase == YoutubeExportPhase.cutting;

  YoutubeClipExportState copyWith({
    YoutubeExportPhase? phase,
    double? Function()? progress,
    int? Function()? etaSeconds,
    int? done,
    int? total,
    List<YoutubeExportFailure>? failed,
    List<YoutubeSkippedMark>? skipped,
    String? Function()? sessionId,
    YoutubeExportError? error,
  }) =>
      YoutubeClipExportState(
        phase: phase ?? this.phase,
        projectId: projectId,
        progress: progress == null ? this.progress : progress(),
        etaSeconds: etaSeconds == null ? this.etaSeconds : etaSeconds(),
        done: done ?? this.done,
        total: total ?? this.total,
        failed: failed ?? this.failed,
        skipped: skipped ?? this.skipped,
        sessionId: sessionId == null ? this.sessionId : sessionId(),
        error: error ?? this.error,
      );
}

/// Where the clips go.
@immutable
class YoutubeExportTarget {
  const YoutubeExportTarget({required this.name, required this.templateId, this.teamId, this.playersNote});

  final String name;
  final String templateId;
  final String? teamId;

  /// The note of a clip about several players (the clip itself keeps the first one).
  final String Function(String names)? playersNote;
}

/// Whether a capture is running: cutting clips at the same time would fight it for the encoder.
final youtubeCaptureBusyProvider = Provider<bool Function()>((ref) {
  final capturing = ref.watch(captureActiveProvider);
  return () => YoutubeNativeUse.liveCapture || capturing();
});

/// Downloads the video of a project once, cuts one clip per mark into a library session and deletes
/// the download. Lives beyond the screen that started it.
class YoutubeClipExportNotifier extends Notifier<YoutubeClipExportState> {
  static const _uuid = Uuid();

  bool _cancelRequested = false;
  YoutubeExportTarget? _target;

  @override
  YoutubeClipExportState build() => const YoutubeClipExportState();

  /// Forgets a finished export.
  void reset() {
    if (!state.running) state = const YoutubeClipExportState();
  }

  Future<void> start(String projectId, Iterable<String> momentIds, YoutubeExportTarget target) async {
    if (state.running) return;
    _target = target;
    await _run(projectId, momentIds.toSet(), sessionId: null, done: 0, skipped: const []);
  }

  /// Cuts the failed marks again, into the same session.
  Future<void> retryFailed() async {
    final old = state;
    final id = old.projectId;
    if (old.running || id == null || _target == null || old.failed.isEmpty) return;
    await _run(
      id,
      {for (final f in old.failed) f.momentId},
      sessionId: old.sessionId,
      done: old.done,
      skipped: old.skipped,
    );
  }

  Future<void> cancel() async {
    if (!state.running || _cancelRequested) return;
    _cancelRequested = true;
    if (state.phase == YoutubeExportPhase.downloading) {
      try {
        await ref.read(youtubeMediaGatewayProvider).cancelDownload();
      } catch (e) {
        debugPrint('Could not cancel the download: $e');
      }
    }
  }

  YoutubeClipExportState _blocked(String projectId, YoutubeExportError error) =>
      YoutubeClipExportState(phase: YoutubeExportPhase.error, projectId: projectId, error: error);

  Future<void> _run(
    String projectId,
    Set<String> momentIds, {
    required String? sessionId,
    required int done,
    required List<YoutubeSkippedMark> skipped,
  }) async {
    if (ref.read(youtubeCaptureBusyProvider)()) {
      state = _blocked(projectId, YoutubeExportError.blockedCapture);
      return;
    }
    if (YoutubeNativeUse.downloading) {
      state = _blocked(projectId, YoutubeExportError.blockedBusy);
      return;
    }
    final repo = ref.read(analysisRepositoryProvider);
    if (repo == null) {
      state = _blocked(projectId, YoutubeExportError.generic);
      return;
    }
    final gateway = ref.read(youtubeMediaGatewayProvider);
    YoutubeNativeUse.downloading = true;
    _cancelRequested = false;
    state = YoutubeClipExportState(
      phase: YoutubeExportPhase.downloading,
      projectId: projectId,
      done: done,
      total: done + momentIds.length,
      skipped: skipped,
      sessionId: sessionId,
    );
    String? source;
    YoutubeExportError? fatal;
    var awake = false;
    try {
      final project = await repo.project(projectId);
      final videoId = project?.videoId;
      if (project == null || videoId == null || (project.kind == AnalysisKind.live && project.anchorFirstMs == null)) {
        fatal = YoutubeExportError.notSynced;
        return;
      }
      final marks = [for (final m in await repo.marks(projectId)) if (momentIds.contains(m.id)) m];
      awake = true;
      await _quietly(() => gateway.keepAwake(true));
      if (_cancelRequested) return;
      try {
        source = await gateway.download('https://youtu.be/$videoId', (percent, eta) {
          if (state.phase != YoutubeExportPhase.downloading) return;
          state = state.copyWith(progress: () => percent, etaSeconds: () => eta);
        });
      } catch (e) {
        debugPrint('YouTube download failed: $e');
        if (!_cancelRequested) fatal = _downloadError(e);
        return;
      }
      if (_cancelRequested) return;
      await _cutAll(repo, project, marks, source, done);
    } catch (e) {
      debugPrint('YouTube clip export failed: $e');
      fatal = _isDiskFull(e) ? YoutubeExportError.diskFull : YoutubeExportError.generic;
    } finally {
      if (source case final path?) await _quietly(() => gateway.delete(path));
      // Only what it took: others may be holding the screen on.
      if (awake) await _quietly(() => gateway.keepAwake(false));
      YoutubeNativeUse.downloading = false;
      await _dropEmptySession();
      state = state.copyWith(
        phase: fatal != null
            ? YoutubeExportPhase.error
            : _cancelRequested
                ? YoutubeExportPhase.cancelled
                : YoutubeExportPhase.done,
        progress: () => null,
        etaSeconds: () => null,
        error: fatal,
      );
    }
  }

  Future<void> _cutAll(
    AnalysisRepository repo,
    AnalysisProjectRow project,
    List<LinkedMomentRow> marks,
    String source,
    int alreadyDone,
  ) async {
    final gateway = ref.read(youtubeMediaGatewayProvider);
    final durationMs = await gateway.durationMs(source);
    final plan = <({LinkedMomentRow mark, int startMs, int endMs})>[];
    final skipped = [...state.skipped];
    for (final mark in marks) {
      final window = resolveMarkWindow(mark, project, durationMs: durationMs);
      if (window.endMs - window.startMs >= kMinClipMs) {
        plan.add((mark: mark, startMs: window.startMs, endMs: window.endMs));
      } else {
        final free = resolveMarkWindow(mark, project);
        skipped.add((
          momentId: mark.id,
          reason: free.endMs - free.startMs >= kMinClipMs ? YoutubeSkipReason.outOfRange : YoutubeSkipReason.tooShort,
        ));
      }
    }
    state = state.copyWith(
      phase: YoutubeExportPhase.cutting,
      total: alreadyDone + plan.length,
      skipped: skipped,
    );
    final names = await _playerNames();
    final db = ref.read(libraryDatabaseProvider);
    final root = await ref.read(libraryRootProvider)();
    YoutubeExportError? abort;
    for (final item in plan) {
      if (_cancelRequested) return;
      final mark = item.mark;
      if (abort == null && !await gateway.exists(source)) abort = YoutubeExportError.cachePurged;
      if (abort != null) {
        _fail(mark.id, abort);
        continue;
      }
      var stage = YoutubeExportError.cut;
      String? output;
      try {
        final session = await _session(db);
        final requestId = 'ytx:${session.id}:${mark.id}';
        if (await db.clipIdForRequest(requestId) == null) {
          final id = _uuid.v4();
          output = p.join(root, 'clips', session.id, '$id.mp4');
          final file = await gateway.cut(input: source, output: output, startMs: item.startMs, endMs: item.endMs);
          output = file;
          final size = await gateway.sizeBytes(file);
          if (size <= 0) throw StateError('Empty cut');
          stage = YoutubeExportError.save;
          await _addClip(db, session, project, mark,
              id: id, requestId: requestId, file: file, size: size, startMs: item.startMs, endMs: item.endMs, names: names);
        }
        state = state.copyWith(done: state.done + 1);
      } catch (e) {
        debugPrint('Could not export mark ${mark.id}: $e');
        if (output case final path?) await _quietly(() => gateway.delete(path));
        final error = _isDiskFull(e)
            ? YoutubeExportError.diskFull
            : !await gateway.exists(source)
                ? YoutubeExportError.cachePurged
                : stage;
        if (error == YoutubeExportError.diskFull || error == YoutubeExportError.cachePurged) abort = error;
        _fail(mark.id, error);
      }
    }
  }

  void _fail(String momentId, YoutubeExportError error) =>
      state = state.copyWith(failed: [...state.failed, (momentId: momentId, error: error)]);

  Future<SessionRow> _session(LibraryDatabase db) async {
    if (state.sessionId case final id?) {
      if (await db.session(id) case final session?) return session;
    }
    final target = _target!;
    final author = ref.read(analystProfileProvider);
    final created = await db.createSession(
      name: target.name,
      type: SessionType.match,
      templateId: target.templateId,
      author: author.authorLabel,
      authorId: author.analystId,
      clubId: ref.read(clubScopeProvider).clubId,
    );
    state = state.copyWith(sessionId: () => created.id);
    await TeamCatalog.setSessionTeam(created.id, target.teamId, db: db);
    ref.invalidate(sessionTeamAssignmentsProvider);
    // Read back: the stored date may be coarser, and clip offsets are measured from it.
    return await db.session(created.id) ?? created;
  }

  Future<void> _addClip(
    LibraryDatabase db,
    SessionRow session,
    AnalysisProjectRow project,
    LinkedMomentRow mark, {
    required String id,
    required String requestId,
    required String file,
    required int size,
    required int startMs,
    required int endMs,
    required Map<String, String> names,
  }) async {
    final players = markTagIds(mark.playerIdsJson);
    final others = [for (final player in players) names[player] ?? player];
    final note = [
      if (mark.note case final note? when note.trim().isNotEmpty) note.trim(),
      if (players.length > 1) _target!.playersNote?.call(others.join(', ')) ?? others.join(', '),
    ].join('\n');
    final author = ref.read(authorStampProvider);
    final rating = ClipRating.values.asNameMap()[mark.rating];
    final now = DateTime.now();
    await db.transaction(() async {
      await db.addClip(ClipsCompanion.insert(
        id: id,
        sessionId: session.id,
        requestId: Value(requestId),
        requestedAt: session.startedAt.add(Duration(milliseconds: startMs)),
        durationMs: Value(endMs - startMs),
        filePath: file,
        sizeBytes: size,
        title: Value(mark.title ?? '${project.title} · ${markTime(startMs)}'),
        notes: Value(note.isEmpty ? null : note),
        authorName: Value(mark.authorName ?? author?.name),
        authorRole: Value(author?.role),
        authorDeviceId: Value(author?.deviceId),
        createdAt: now,
        updatedAt: now,
      ));
      await db.setClipTags(id, markTagIds(mark.tagIdsJson), author: author);
      await db.setClipMeta(id, ClipMeta(rating: rating, playerId: players.firstOrNull));
    });
  }

  Future<Map<String, String>> _playerNames() async {
    final rosters = await TeamCatalog.loadRosters(repo: ref.read(teamRepositoryProvider));
    return {
      for (final roster in rosters)
        for (final player in roster.players) player.id: '${player.number} ${player.name}',
    };
  }

  /// A session that got no clip is not left behind.
  Future<void> _dropEmptySession() async {
    final id = state.sessionId;
    if (id == null || state.done > 0) return;
    await _quietly(() => deleteLibrarySession(ref.read, id));
    state = state.copyWith(sessionId: () => null);
  }

  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('YouTube export: $e');
    }
  }

  static bool _isDiskFull(Object e) {
    final text = e is PlatformException ? '${e.message} ${e.details}' : '$e';
    return text.contains('ENOSPC') || text.toLowerCase().contains('no space left');
  }

  static YoutubeExportError _downloadError(Object e) {
    if (_isDiskFull(e)) return YoutubeExportError.diskFull;
    return e is PlatformException && e.code == 'invalid_url'
        ? YoutubeExportError.invalidUrl
        : YoutubeExportError.download;
  }
}

final youtubeClipExportProvider =
    NotifierProvider<YoutubeClipExportNotifier, YoutubeClipExportState>(YoutubeClipExportNotifier.new);
