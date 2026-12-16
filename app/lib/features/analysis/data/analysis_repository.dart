import 'package:drift/drift.dart';

import '../../library/data/library_database.dart';
import '../domain/analysis_kind.dart';
import 'mark_window.dart';
import 'project_periods.dart';

/// A project and how many marks it has.
typedef AnalysisProjectSummary = ({AnalysisProjectRow project, int markCount});

/// Analysis projects and their marks (`analysis_projects` and `linked_moments`).
class AnalysisRepository {
  AnalysisRepository(this._db, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final LibraryDatabase _db;
  final DateTime Function() _now;

  $AnalysisProjectsTable get _projects => _db.analysisProjects;
  $LinkedMomentsTable get _marks => _db.linkedMoments;

  /// Every project, last changed first.
  Stream<List<AnalysisProjectSummary>> watchProjects() {
    final count = _marks.id.count();
    final query = _db.select(_projects).join([leftOuterJoin(_marks, _marks.sessionId.equalsExp(_projects.id))])
      ..addColumns([count])
      ..groupBy([_projects.id])
      ..orderBy([OrderingTerm.desc(_projects.updatedAt), OrderingTerm.asc(_projects.id)]);
    return query.watch().map((rows) => [
          for (final r in rows) (project: r.readTable(_projects), markCount: r.read(count) ?? 0),
        ]);
  }

  SimpleSelectStatement<$AnalysisProjectsTable, AnalysisProjectRow> _project(String id) =>
      _db.select(_projects)..where((p) => p.id.equals(id));

  Future<AnalysisProjectRow?> project(String id) => _project(id).getSingleOrNull();

  Stream<AnalysisProjectRow?> watchProject(String id) => _project(id).watchSingleOrNull();

  SimpleSelectStatement<$LinkedMomentsTable, LinkedMomentRow> _marksOf(String projectId) => _db.select(_marks)
    ..where((m) => m.sessionId.equals(projectId))
    ..orderBy([
      (m) => OrderingTerm.asc(m.startMs),
      (m) => OrderingTerm.asc(m.instantMs),
      (m) => OrderingTerm.asc(m.id),
    ]);

  /// Marks of a project in playing order.
  Future<List<LinkedMomentRow>> marks(String projectId) => _marksOf(projectId).get();

  Stream<List<LinkedMomentRow>> watchMarks(String projectId) => _marksOf(projectId).watch();

  /// Stores [row] as given, nulls included.
  Future<void> upsertProject(AnalysisProjectRow row) => _db.into(_projects).insertOnConflictUpdate(row.toCompanion(false));

  /// Stores [row] (nulls included). `startMs`/`endMs` are derived again from the instant, margins,
  /// adjustment and the anchors of its project; a mark without an instant gets one from its window.
  /// `updatedAt` is the caller's.
  Future<void> upsertMark(LinkedMomentRow row) => _db.transaction(() async {
        final full = row.instantMs != null
            ? row
            : row.copyWith(
                instantMs: Value(row.startMs),
                preMs: const Value(0),
                postMs: Value(row.endMs - row.startMs),
              );
        final window = resolveMarkWindow(full, await project(full.sessionId));
        await _db
            .into(_marks)
            .insertOnConflictUpdate(full.copyWith(startMs: window.startMs, endMs: window.endMs).toCompanion(false));
      });

  Future<void> deleteMark(String id) => _db.deleteLinkedMoment(id);

  /// Which of [ids] the sync knows as deleted, with when (epoch ms).
  Future<Map<String, int>> markTombstones(Iterable<String> ids) async => {
        for (final e in await (_db.select(_db.syncEntries)
              ..where((t) =>
                  t.collection.equals('linkedMoments') & t.syncId.isIn(ids.toList()) & t.deletedAt.isNotNull()))
            .get())
          e.syncId: e.deletedAt!,
      };

  /// Deletes the project and its marks.
  Future<void> deleteProject(String id) => _db.transaction(() async {
        await (_db.delete(_marks)..where((m) => m.sessionId.equals(id))).go();
        await (_db.delete(_projects)..where((p) => p.id.equals(id))).go();
      });

  /// Remembers the player position; `updatedAt` does not move (it is local to this device).
  Future<void> savePosition(String id, int ms) => (_db.update(_projects)..where((p) => p.id.equals(id)))
      .write(AnalysisProjectsCompanion(lastPositionMs: Value(ms)));

  /// Sets the given [anchors] (video position by period number, the others are kept) and the sync
  /// [mode] (null: kept), then derives the window of every mark again. [resetAdjust] also drops the
  /// fine tuning of each mark. To remove an anchor use [upsertProject] with [withAnchor].
  Future<void> applyAnchors(String id,
          {Map<int, int> anchors = const {}, VideoSyncMode? mode, bool resetAdjust = false}) =>
      _db.transaction(() async {
        final old = await project(id);
        if (old == null) return;
        final now = _now();
        var next = old.copyWith(syncMode: Value(mode ?? old.syncMode), updatedAt: now);
        for (final MapEntry(:key, :value) in anchors.entries) {
          next = withAnchor(next, key, value);
        }
        await upsertProject(next);
        for (final mark in await marks(id)) {
          final base = resetAdjust ? mark.copyWith(adjustMs: const Value(null)) : mark;
          final window = resolveMarkWindow(base, next);
          final changed = base.copyWith(startMs: window.startMs, endMs: window.endMs);
          if (changed == mark) continue;
          await _db.into(_marks).insertOnConflictUpdate(changed.copyWith(updatedAt: now).toCompanion(false));
        }
      });

  /// Creates the project of every mark that has none; returns how many.
  Future<int> ensureProjectsForOrphans() => _db.insertMissingAnalysisProjects();

  /// The match in progress whose clock runs on [deviceId], if any.
  Future<AnalysisProjectRow?> activeLiveProject(String deviceId) => (_db.select(_projects)
        ..where((p) =>
            p.kind.equalsValue(AnalysisKind.live) & p.isMatchActive.equals(true) & p.ownerDeviceId.equals(deviceId))
        ..orderBy([(p) => OrderingTerm.desc(p.updatedAt)])
        ..limit(1))
      .getSingleOrNull();
}
