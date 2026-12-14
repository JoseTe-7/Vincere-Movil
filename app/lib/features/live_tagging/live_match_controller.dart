import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/cross_tab_lock.dart';
import '../../core/media/media_store.dart';
import '../../core/preferences.dart';
import '../analysis/analysis_providers.dart';
import '../club/club_providers.dart';
import '../library/data/library_database.dart';
import '../profile/analyst_profile.dart';
import 'data/live_journal.dart';
import 'domain/live_clock.dart';

/// Wall clock in milliseconds since epoch; the only source of match time.
final liveNowProvider = Provider<int Function()>((_) => () => DateTime.now().millisecondsSinceEpoch);

/// Stopwatch used to notice that the device clock changed.
final liveMonotonicProvider = Provider<Duration Function()>((_) {
  final watch = Stopwatch()..start();
  return () => watch.elapsed;
});

@immutable
class LiveMatchState {
  const LiveMatchState({
    this.project,
    this.ready = false,
    this.journalFailed = false,
    this.saveFailed = false,
    this.recovered = false,
    this.clockDelta,
  });

  /// The match open on the console, as last written.
  final AnalysisProjectRow? project;

  /// The journal of a previous run has been merged.
  final bool ready;
  final bool journalFailed;
  final bool saveFailed;

  /// Something that only the journal had was restored.
  final bool recovered;

  /// The wall clock minus the last time seen, when that cannot be right: negative, the clock went
  /// back; positive, the match seems to have run for too long. Null when there is nothing to ask.
  final int? clockDelta;

  LiveMatchState copyWith({
    AnalysisProjectRow? project,
    bool clearProject = false,
    bool? ready,
    bool? journalFailed,
    bool? saveFailed,
    bool? recovered,
    int? Function()? clockDelta,
  }) =>
      LiveMatchState(
        project: clearProject ? null : (project ?? this.project),
        ready: ready ?? this.ready,
        journalFailed: journalFailed ?? this.journalFailed,
        saveFailed: saveFailed ?? this.saveFailed,
        recovered: recovered ?? this.recovered,
        clockDelta: clockDelta == null ? this.clockDelta : clockDelta(),
      );
}

/// Seconds, the precision of the database dates.
int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

/// Whether the journal copy replaces the database one: later, or in the same second only when the
/// database never got it.
bool _journalWins(DateTime journal, DateTime stored, {required bool pending}) =>
    _sec(journal) > _sec(stored) || (pending && _sec(journal) == _sec(stored));

/// Time without news after which a too long match offers to go back to where it was.
const _kClockAwayMs = 10 * 60 * 1000;

/// The live match. Every operation takes the time at the tap, then runs in order: journal, database
/// and only then the state the interface shows.
class LiveMatchNotifier extends Notifier<LiveMatchState> {
  Future<void> _queue = Future.value();
  Future<void>? _recovery;
  final _subscriptions = <StreamSubscription<Object?>>[];
  String? _watched;

  /// Matches finished in this run keep their journal until a later start has checked the rows.
  final _finishedNow = <String>{};

  /// Marks made after a clock change was noticed and before it was answered.
  Set<String>? _sinceJump;

  AnalysisRepository? get _repo => ref.read(analysisRepositoryProvider);
  LiveJournalStore get _journal => LiveJournalStore(ref.read(sharedPreferencesProvider));
  String get _device => ref.read(analysisDeviceIdProvider);
  int _now() => ref.read(liveNowProvider)();

  @override
  LiveMatchState build() {
    ref.onDispose(_unwatch);
    return const LiveMatchState();
  }

  /// One operation at a time, also among the tabs of a browser. Not reentrant.
  Future<T> _run<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => withCrossTabLock('vincere.livetag', operation));
    _queue = result.then<void>((_) {}, onError: (Object e) => debugPrint('Live tagging: $e'));
    return result;
  }

  void _set(LiveMatchState next) {
    if (ref.mounted) state = next;
  }

  /// Running on another install: only its owner may touch the clock.
  bool isReadOnly(AnalysisProjectRow p) => p.isMatchActive && p.ownerDeviceId != null && p.ownerDeviceId != _device;

  // region Recovery

  /// Merges the journal left by a previous run into the database (by id and `updatedAt`), and
  /// loads the match in progress of this device. Safe to call again.
  Future<void> recover() => _recovery ??= _run(_recover);

  Future<void> _recover() async {
    final repo = _repo;
    if (repo == null) return _set(state.copyWith(ready: true));
    var restored = false;
    var failed = false;
    AnalysisProjectRow? active;
    final journals = await _journal.readAll();
    for (final journal in journals) {
      try {
        if (await _merge(repo, journal)) restored = true;
      } catch (e) {
        debugPrint('Live recovery failed: $e');
        failed = true;
      }
    }
    try {
      active = await repo.activeLiveProject(_device);
    } catch (e) {
      debugPrint('Live recovery failed: $e');
      failed = true;
    }
    if (failed) {
      active ??= journals
          .map((j) => j.project)
          .where((p) => p.isMatchActive && p.ownerDeviceId == _device)
          .firstOrNull;
      _set(state.copyWith(saveFailed: true));
    }
    _set(state.copyWith(project: active, ready: true, recovered: restored));
    if (active != null) _watch(active.id);
  }

  /// Returns whether something had to be restored.
  Future<bool> _merge(AnalysisRepository repo, LiveJournal journal) async {
    final id = journal.project.id;
    var stored = await repo.project(id);
    final active = journal.project.isMatchActive;
    // Gone from the database after having been there, and not being played: deleted on purpose.
    if (stored == null && journal.projectStored && !active) {
      await _journal.clear(id);
      return false;
    }
    var restored = false;
    if (stored == null ||
        _journalWins(journal.project.updatedAt, stored.updatedAt, pending: journal.projectPending)) {
      final next = _keepExternal(journal.project, stored);
      if (next != stored) {
        restored = stored == null || journal.projectPending;
        await repo.upsertProject(next);
      }
      journal.project = next;
    } else {
      journal.project = stored;
    }
    journal
      ..projectStored = true
      ..projectPending = false;

    final rows = {for (final m in await repo.marks(id)) m.id: m};
    final tombstones = await repo.markTombstones(journal.marks.keys);
    for (final mark in [...journal.marks.values]) {
      final row = rows[mark.id];
      final confirmed = journal.stored.contains(mark.id);
      // Deleted somewhere else: only an edit made after that, and never saved, brings it back.
      final deletedAt = tombstones[mark.id];
      final deleted = row == null &&
          deletedAt != null &&
          (confirmed || mark.updatedAt.millisecondsSinceEpoch <= deletedAt);
      if (deleted || (row == null && confirmed && !active)) {
        journal.marks.remove(mark.id);
        journal.stored.remove(mark.id);
        continue;
      }
      if (row == null || _journalWins(mark.updatedAt, row.updatedAt, pending: !confirmed)) {
        await repo.upsertMark(mark);
        if (row == null || !confirmed) restored = true;
      } else {
        journal.marks[mark.id] = row;
      }
      journal.stored.add(mark.id);
    }
    for (final deleted in journal.deletedIds) {
      if (rows.containsKey(deleted)) await repo.deleteMark(deleted);
    }
    for (final row in rows.values) {
      if (journal.deletedIds.contains(row.id) || journal.marks.containsKey(row.id)) continue;
      journal.marks[row.id] = row;
      journal.stored.add(row.id);
    }

    final finished = !journal.project.isMatchActive && journal.project.matchEndEpochMs != null;
    if (finished && !restored && !_finishedNow.contains(id)) {
      await _journal.clear(id);
    } else {
      await _journal.write(journal);
    }
    return restored;
  }

  /// Keeps what other screens own (player position, linked video, anchors).
  AnalysisProjectRow _keepExternal(AnalysisProjectRow next, AnalysisProjectRow? stored) => stored == null
      ? next
      : next.copyWith(
          lastPositionMs: Value(stored.lastPositionMs),
          videoId: Value(next.videoId ?? stored.videoId),
          url: Value(next.url ?? stored.url),
          anchorFirstMs: Value(next.anchorFirstMs ?? stored.anchorFirstMs),
          anchorSecondMs: Value(next.anchorSecondMs ?? stored.anchorSecondMs),
        );

  /// Opens [id] on the console or summary.
  Future<void> open(String id) async {
    await recover();
    await _run(() async {
      // Another try for what the database did not take.
      await _retry(id);
      final project = await _current(id);
      _set(state.copyWith(project: project, clearProject: project == null, clockDelta: () => null));
      _sinceJump = null;
      if (project != null) _watch(id);
    });
  }

  // endregion

  // region Database changes made by other screens

  void _unwatch() {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _subscriptions.clear();
    _watched = null;
  }

  void _watch(String id) {
    final repo = _repo;
    if (repo == null || _watched == id) return;
    _unwatch();
    _watched = id;
    void changed(Object? _) {
      if (ref.mounted) unawaited(_run(() => _mirror(id)));
    }

    _subscriptions
      ..add(repo.watchProject(id).listen(changed))
      ..add(repo.watchMarks(id).listen(changed));
  }

  /// Copies into the journal the edits and deletions made through the history, the editor or the
  /// sync, so that a later recovery does not undo them. Runs in the queue and reads the database
  /// again, so a late stream event never brings back an older state.
  Future<void> _mirror(String id) async {
    // Disposal unwatches, so nothing below reads a dead ref.
    if (_watched != id) return;
    final repo = _repo;
    final store = _journal;
    if (repo == null) return;
    final project = await repo.project(id);
    final rows = {for (final m in await repo.marks(id)) m.id: m};
    final journal = await store.read(id);
    if (!ref.mounted) return;
    if (journal == null) {
      return _set(state.copyWith(project: project, clearProject: project == null));
    }
    if (project == null) {
      if (!journal.projectStored) return;
      await store.clear(id);
      return _set(state.copyWith(clearProject: true));
    }
    final before = journal.encode();
    if (!journal.projectPending) journal.project = project;
    for (final mark in [...journal.marks.values]) {
      if (!journal.stored.contains(mark.id)) continue;
      final row = rows[mark.id];
      if (row == null) {
        journal.marks.remove(mark.id);
        journal.stored.remove(mark.id);
        journal.deletedIds.add(mark.id);
      } else {
        journal.marks[mark.id] = row;
      }
    }
    for (final row in rows.values) {
      journal.deletedIds.remove(row.id);
      journal.marks[row.id] = row;
      journal.stored.add(row.id);
    }
    if (journal.encode() != before) await store.write(journal);
    _set(state.copyWith(project: journal.project));
  }

  // endregion

  // region Writing

  /// The freshest copy of project [id]: journal, memory or database.
  Future<AnalysisProjectRow?> _current(String id) async {
    AnalysisProjectRow? stored;
    try {
      stored = await _repo?.project(id);
    } catch (_) {}
    final journal = await _journal.read(id);
    AnalysisProjectRow? best;
    // The first of a tie stays: the database, unless it never got the journal's change.
    final pending = journal?.projectPending ?? false;
    for (final candidate in [
      if (pending) journal!.project,
      ?stored,
      if (!pending) ?journal?.project,
      if (state.project?.id == id) state.project!,
    ]) {
      if (best == null || _sec(candidate.updatedAt) > _sec(best.updatedAt)) best = candidate;
    }
    return best == null ? null : _keepExternal(best, stored);
  }

  DateTime _stamp(int at, DateTime previous) {
    final now = DateTime.fromMillisecondsSinceEpoch(at);
    return now.isBefore(previous) ? previous : now;
  }

  /// Journal first, then the database; the state changes when both are done.
  Future<void> _commit(
    AnalysisProjectRow project, {
    bool projectChanged = false,
    List<LinkedMomentRow> upserts = const [],
    List<String> deletes = const [],
  }) async {
    final repo = _repo;
    if (repo == null) return;
    var journal = await _journal.read(project.id);
    if (journal == null) {
      journal = LiveJournal(project);
      try {
        if (await repo.project(project.id) != null) {
          journal
            ..projectStored = true
            ..projectPending = false;
          for (final row in await repo.marks(project.id)) {
            journal.marks[row.id] = row;
            journal.stored.add(row.id);
          }
        }
      } catch (_) {}
    }
    journal.project = project;
    if (projectChanged) journal.projectPending = true;
    for (final mark in upserts) {
      journal.marks[mark.id] = mark;
      journal.stored.remove(mark.id);
      journal.deletedIds.remove(mark.id);
    }
    for (final id in deletes) {
      journal.marks.remove(id);
      journal.stored.remove(id);
      journal.deletedIds.add(id);
    }
    final journaled = await _journal.write(journal);
    var saved = await _flush(repo, journal);
    try {
      for (final id in deletes) {
        await repo.deleteMark(id);
      }
    } catch (e) {
      debugPrint('Could not delete the mark: $e');
      saved = false;
    }
    if (journaled) await _journal.write(journal);
    _set(state.copyWith(project: project, journalFailed: !journaled, saveFailed: !saved));
    _watch(project.id);
  }

  /// Writes again what the journal of match [id] holds and the database did not take.
  Future<void> _retry(String id) async {
    final repo = _repo;
    final journal = await _journal.read(id);
    if (repo == null || journal == null || (!journal.projectPending && journal.unconfirmed.isEmpty)) return;
    try {
      await _merge(repo, journal);
    } catch (e) {
      debugPrint('Could not save to the library: $e');
    }
  }

  /// Writes what the journal holds and the database may not have.
  Future<bool> _flush(AnalysisRepository repo, LiveJournal journal) async {
    try {
      if (journal.projectPending) {
        await repo.upsertProject(journal.project);
        journal
          ..projectStored = true
          ..projectPending = false;
      }
      for (final mark in [...journal.unconfirmed]) {
        await repo.upsertMark(mark);
        journal.stored.add(mark.id);
      }
      return true;
    } catch (e) {
      debugPrint('Could not save to the library: $e');
      return false;
    }
  }

  // endregion

  // region Operations

  Future<bool> _otherActive(String id) async {
    final other = await _repo?.activeLiveProject(_device);
    if (other != null && other.id != id) return true;
    for (final journal in await _journal.readAll()) {
      final kept = journal.project;
      if (kept.id == id || !kept.isMatchActive || kept.ownerDeviceId != _device) continue;
      // Only when the database does not have it: otherwise the row above is the truth.
      if (await _repo?.project(kept.id) == null) return true;
    }
    return false;
  }

  /// New match, not started. Null when another one is in progress or it cannot be stored.
  Future<String?> create({required String title, String? teamId, String? opponent, required int halfDurationMs}) {
    final at = _now();
    return _run(() async {
      final id = liveProjectId(const Uuid().v4());
      if (_repo == null || await _otherActive(id)) return null;
      final time = DateTime.fromMillisecondsSinceEpoch(at);
      final rival = opponent?.trim() ?? '';
      final project = AnalysisProjectRow(
        id: id,
        kind: AnalysisKind.live,
        title: title.trim(),
        teamId: teamId,
        opponent: rival.isEmpty ? null : rival,
        clubId: _clubId(),
        authorName: _author(),
        ownerDeviceId: _device,
        halfDurationMs: halfDurationMs,
        isMatchActive: false,
        createdAt: time,
        updatedAt: time,
      );
      for (final journal in await _journal.readAll()) {
        await _retry(journal.project.id);
      }
      await _commit(project, projectChanged: true);
      return state.journalFailed && state.saveFailed ? null : id;
    });
  }

  String? _clubId() {
    try {
      return ref.read(clubScopeProvider).clubId;
    } catch (_) {
      return null;
    }
  }

  String? _author() {
    try {
      return ref.read(analystProfileProvider).authorLabel;
    } catch (_) {
      return null;
    }
  }

  /// Applies [change] to the open match; null from it means "not possible now".
  Future<bool> _change(AnalysisProjectRow? Function(AnalysisProjectRow project, int at) change) {
    final at = _now();
    final id = state.project?.id;
    return _run(() async {
      final project = id == null ? null : await _current(id);
      if (project == null || isReadOnly(project)) return false;
      final next = change(project, at);
      if (next == null) return false;
      if (next.isMatchActive && !project.isMatchActive && await _otherActive(project.id)) return false;
      await _commit(next.copyWith(updatedAt: _stamp(at, project.updatedAt)), projectChanged: true);
      await _bumpSeen(next, at);
      return true;
    });
  }

  /// Makes this device the one that runs the clock of a match in progress elsewhere (or before a
  /// reinstall). False when it cannot: another match of this device is in progress.
  Future<bool> takeControl(String id) async {
    final at = _now();
    await recover();
    return _run(() async {
      final project = await _current(id);
      if (project == null || !project.isMatchActive || await _otherActive(id)) return false;
      // What was seen here before belongs to an older run of the match.
      await _journal.clearSeen(id);
      _sinceJump = null;
      _set(state.copyWith(clockDelta: () => null));
      await _commit(
          project.copyWith(ownerDeviceId: Value(_device), updatedAt: _stamp(at, project.updatedAt)),
          projectChanged: true);
      return true;
    });
  }

  /// The initial whistle. A second tap does nothing.
  Future<bool> kickoff() async {
    final done = await _change((p, at) => p.kickoffEpochMs != null
        ? null
        : p.copyWith(kickoffEpochMs: Value(at), isMatchActive: true, ownerDeviceId: Value(_device)));
    if (done && kIsWeb) unawaited(_askPersistence());
    return done;
  }

  /// Whether the browser promises to keep the data (asked at the kickoff).
  final storagePersisted = ValueNotifier<bool>(true);

  Future<void> _askPersistence() async {
    try {
      final Object store = ref.read(mediaStoreProvider);
      if (store is MediaStorageInfo) storagePersisted.value = await store.requestPersistence();
    } catch (_) {
      storagePersisted.value = false;
    }
  }

  Future<bool> endFirstHalf() => _change((p, at) =>
      livePhase(p) != LivePhase.firstHalf ? null : p.copyWith(firstHalfEndEpochMs: Value(at)));

  Future<bool> startSecondHalf() => _change((p, at) =>
      livePhase(p) != LivePhase.halftime ? null : p.copyWith(secondHalfKickoffEpochMs: Value(at)));

  Future<bool> finish() async {
    final id = state.project?.id;
    if (id != null) _finishedNow.add(id);
    return _change((p, at) => !liveCanMark(livePhase(p))
        ? null
        : p.copyWith(matchEndEpochMs: Value(at), isMatchActive: false));
  }

  /// Back to the match; the clock still counts from the kickoff.
  Future<bool> reopen() async {
    final done = await _change((p, _) => livePhase(p) != LivePhase.finished
        ? null
        : p.copyWith(matchEndEpochMs: const Value(null), isMatchActive: true, ownerDeviceId: Value(_device)));
    // The time since the final whistle is not a jump.
    if (done) await acknowledgeClock();
    return done;
  }

  /// Stores one mark at the instant of the tap. Null when the match does not accept marks.
  Future<LinkedMomentRow?> mark(MarkDraft draft) {
    final at = _now();
    final id = state.project?.id;
    return _run(() async {
      final project = id == null ? null : await _current(id);
      if (project == null || isReadOnly(project) || !liveCanMark(livePhase(project))) return null;
      final instant = at - project.kickoffEpochMs!;
      final margins = ref.read(markMarginsProvider);
      final time = DateTime.fromMillisecondsSinceEpoch(at);
      final row = LinkedMomentRow(
        id: const Uuid().v4(),
        sessionId: project.id,
        sourceType: liveSourceType,
        sourceRef: project.id,
        startMs: 0,
        endMs: 0,
        title: draft.title,
        tagIdsJson: jsonEncode(draft.tagIds),
        playerIdsJson: draft.playerIds.isEmpty ? null : jsonEncode(draft.playerIds),
        rating: draft.rating,
        instantMs: instant < 0 ? 0 : instant,
        preMs: draft.preMs ?? margins.preMs,
        postMs: draft.postMs ?? margins.postMs,
        period: project.secondHalfKickoffEpochMs == null ? 1 : 2,
        taggedAtEpochMs: at,
        authorName: _author(),
        createdAt: time,
        updatedAt: time,
      );
      final window = resolveMarkWindow(row, project);
      final full = row.copyWith(startMs: window.startMs, endMs: window.endMs);
      _sinceJump?.add(full.id);
      await _commit(project, upserts: [full]);
      await _bumpSeen(project, at);
      return full;
    });
  }

  /// Every mark of [project] the journal or the database know.
  Future<List<LinkedMomentRow>> _marks(String id) async {
    final rows = <String, LinkedMomentRow>{};
    try {
      for (final row in await _repo?.marks(id) ?? const <LinkedMomentRow>[]) {
        rows[row.id] = row;
      }
    } catch (_) {}
    final journal = await _journal.read(id);
    if (journal != null) {
      for (final mark in journal.unconfirmed) {
        rows[mark.id] = mark;
      }
      rows.removeWhere((key, _) => journal.deletedIds.contains(key));
    }
    return [...rows.values];
  }

  Future<int> markCount() async {
    final id = state.project?.id;
    return id == null ? 0 : _run(() async => (await _marks(id)).length);
  }

  /// Removes the last mark made (or [markId]); returns it.
  Future<LinkedMomentRow?> undo([String? markId]) {
    final id = state.project?.id;
    return _run(() async {
      final project = id == null ? null : await _current(id);
      if (project == null || isReadOnly(project)) return null;
      final marks = await _marks(project.id);
      marks.sort((a, b) => (a.taggedAtEpochMs ?? 0).compareTo(b.taggedAtEpochMs ?? 0));
      final target = markId == null ? marks.lastOrNull : marks.where((m) => m.id == markId).firstOrNull;
      if (target == null) return null;
      await _commit(project, deletes: [target.id]);
      return target;
    });
  }

  Future<void> editMark(LinkedMomentRow mark) {
    final at = _now();
    return _run(() async {
      final project = await _current(mark.sessionId);
      if (project == null || isReadOnly(project)) return;
      final changed = mark.copyWith(updatedAt: _stamp(at, mark.updatedAt));
      final window = resolveMarkWindow(changed, project);
      await _commit(project, upserts: [changed.copyWith(startMs: window.startMs, endMs: window.endMs)]);
    });
  }

  /// The latest time the match is known to have reached on this device's clock: what was seen
  /// here, or (a match that comes from elsewhere) its last instant.
  Future<int> _reference(AnalysisProjectRow project) async {
    final seen = await _journal.seen(project.id);
    if (seen != null) return seen;
    return [
      project.kickoffEpochMs,
      project.firstHalfEndEpochMs,
      project.secondHalfKickoffEpochMs,
      for (final mark in await _marks(project.id)) mark.taggedAtEpochMs,
    ].nonNulls.fold<int>(0, math.max);
  }

  Future<void> _bumpSeen(AnalysisProjectRow project, int at) async =>
      _journal.setSeen(project.id, math.max(await _reference(project), at));

  /// Compares the wall clock with the last time seen (on opening, resuming and now and then while
  /// the console is up). A suspicious difference goes to [LiveMatchState.clockDelta] and, until it
  /// is answered, the time is not noted again. Nothing is corrected here.
  Future<void> observeClock() {
    final id = state.project?.id;
    return _run(() async {
      final project = id == null ? null : await _current(id);
      final kickoff = project?.kickoffEpochMs;
      if (project == null || kickoff == null || !project.isMatchActive || isReadOnly(project)) {
        return _set(state.copyWith(clockDelta: () => null));
      }
      final now = _now();
      final reference = await _reference(project);
      final back = now < reference - kClockJumpMs;
      final away = liveClockTooLong(project, now) &&
          reference - kickoff <= kMaxMatchMs &&
          now - reference > _kClockAwayMs;
      if (back || away) {
        noteClockJump();
        return _set(state.copyWith(clockDelta: () => now - reference));
      }
      await _journal.setSeen(project.id, math.max(reference, now));
      _set(state.copyWith(clockDelta: () => null));
    });
  }

  /// The clock is right as it is now.
  Future<void> acknowledgeClock() {
    _sinceJump = null;
    final id = state.project?.id;
    return _run(() async {
      if (id != null) await _journal.setSeen(id, _now());
      _set(state.copyWith(clockDelta: () => null));
    });
  }

  /// The device clock changed: marks made from now on are recomputed if the kickoff is corrected.
  void noteClockJump() => _sinceJump ??= {};

  void dismissClockJump() => unawaited(acknowledgeClock());

  /// Moves every instant of the clock by [deltaMs] (the amount the device clock jumped).
  Future<void> shiftKickoff(int deltaMs) async {
    final since = _sinceJump;
    _sinceJump = null;
    final done = await _change((p, _) {
      final kickoff = p.kickoffEpochMs;
      if (kickoff == null) return null;
      int? shift(int? v) => v == null ? null : v + deltaMs;
      return p.copyWith(
        kickoffEpochMs: Value(kickoff + deltaMs),
        firstHalfEndEpochMs: Value(shift(p.firstHalfEndEpochMs)),
        secondHalfKickoffEpochMs: Value(shift(p.secondHalfKickoffEpochMs)),
        matchEndEpochMs: Value(shift(p.matchEndEpochMs)),
      );
    });
    if (done) await acknowledgeClock();
    final project = state.project;
    if (!done || since == null || since.isEmpty || project == null) return;
    for (final mark in await _run(() => _marks(project.id))) {
      final at = mark.taggedAtEpochMs;
      if (!since.contains(mark.id) || at == null) continue;
      final instant = at - project.kickoffEpochMs!;
      await editMark(mark.copyWith(instantMs: Value(instant < 0 ? 0 : instant)));
    }
  }

  Future<void> delete(String id) => _run(() async {
        if (_watched == id) _unwatch();
        await _repo?.deleteProject(id);
        await _journal.clear(id);
        if (state.project?.id == id) _set(state.copyWith(clearProject: true));
      });

  // endregion
}

final liveMatchProvider = NotifierProvider<LiveMatchNotifier, LiveMatchState>(LiveMatchNotifier.new);
