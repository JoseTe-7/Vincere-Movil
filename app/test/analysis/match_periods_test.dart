import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/analysis/data/analysis_repository.dart';
import 'package:vincere_handball/features/analysis/data/mark_window.dart';
import 'package:vincere_handball/features/analysis/data/project_periods.dart';
import 'package:vincere_handball/features/analysis/domain/analysis_kind.dart';
import 'package:vincere_handball/features/analysis/domain/match_periods.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'analysis_repository_test.dart' show mark, project;

const _min = 60000;
const _kickoff = 1000000;

/// Four periods of ten minutes, five minutes apart.
AnalysisProjectRow _fourPeriods() {
  var p = project('live:4', kind: AnalysisKind.live);
  for (var n = 1; n <= 4; n++) {
    final start = _kickoff + (n - 1) * 15 * _min;
    p = withPeriodEnded(withPeriodStarted(p, n, start), n, start + 10 * _min);
  }
  return p;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('periods 1 and 2 stay in their columns, the rest go to JSON', () {
    final p = _fourPeriods();
    expect((p.kickoffEpochMs, p.firstHalfEndEpochMs, p.secondHalfKickoffEpochMs),
        (_kickoff, _kickoff + 10 * _min, _kickoff + 15 * _min));
    expect(p.extraPeriodsJson,
        '[{"n":2,"e":2500000},{"n":3,"s":2800000,"e":3400000},{"n":4,"s":3700000,"e":4300000}]');
    expect([for (final x in matchPeriodsOf(p)) (x.n, x.startEpochMs, x.endEpochMs)], [
      for (var n = 1; n <= 4; n++) (n, _kickoff + (n - 1) * 15 * _min, _kickoff + (n - 1) * 15 * _min + 10 * _min),
    ]);
    expect(currentPeriodOf(p), 4);
    expect(currentPeriodOf(project('live:0', kind: AnalysisKind.live)), 0);
    expect(() => withPeriodStarted(p, kMaxPeriods + 1, 0), throwsRangeError);
  });

  test('format: older matches are two halves, 0 periods is free', () {
    final p = project('live:1', kind: AnalysisKind.live);
    expect(matchFormatOf(p), MatchFormat.twoByThirty);
    expect(matchFormatOf(p.copyWith(halfDurationMs: const Value(25 * _min))), MatchFormat.twoByTwentyFive);
    expect(matchFormatOf(p.copyWith(periodCount: const Value(0))), MatchFormat.free);
    expect(matchFormatOf(p.copyWith(periodCount: const Value(4), halfDurationMs: const Value(10 * _min))),
        MatchFormat.fourByTen);
  });

  test('single: the first anchor places every period', () {
    var p = withAnchor(_fourPeriods(), 1, 100000);
    expect(videoSyncModeOf(p), VideoSyncMode.single);
    expect([for (var n = 1; n <= 4; n++) videoShiftOf(p, n)], [100000, 100000, 100000, 100000]);
    // Anchors of later periods are ignored while the mode says single.
    p = withAnchor(p, 3, 5000000).copyWith(syncMode: const Value(VideoSyncMode.single));
    expect(videoShiftOf(p, 3), 100000);
  });

  test('per period: the highest anchored period up to the one of the mark places it', () {
    var p = withAnchor(_fourPeriods(), 1, 100000);
    // Period 3 starts 30 minutes after the kickoff and is at 1 600 000 in the video.
    p = withAnchor(p, 3, 1600000);
    expect(p.extraAnchorsJson, '{"3":1600000}');
    expect(videoSyncModeOf(p), VideoSyncMode.perPeriod);
    expect([for (var n = 1; n <= 4; n++) videoShiftOf(p, n)], [100000, 100000, -200000, -200000]);
    expect(periodAnchorsOf(p), {1: 100000, 3: 1600000});
    p = withAnchor(p, 3, null);
    expect((p.extraAnchorsJson, videoShiftOf(p, 3)), ('{}', 100000));
    expect(videoShiftOf(_fourPeriods(), 4), 0);
    final none = withoutAnchors(withAnchor(withAnchor(p, 2, 1), 4, 2));
    expect((none.anchorFirstMs, none.anchorSecondMs, none.extraAnchorsJson), (null, null, '{}'));
  });

  test('shifting the clock moves every period', () {
    final p = withShiftedClock(_fourPeriods(), 500);
    expect([for (final x in matchPeriodsOf(p)) (x.startEpochMs - _kickoff) % (15 * _min)], [500, 500, 500, 500]);
    expect(matchPeriodsOf(p).last.endEpochMs, _kickoff + 55 * _min + 500);
    expect(withShiftedClock(project('a'), 500).extraPeriodsJson, isNull);
  });

  test('broken JSON is ignored', () {
    final p = _fourPeriods().copyWith(extraPeriodsJson: const Value('{'), extraAnchorsJson: const Value('nope'));
    expect(matchPeriodsOf(p), hasLength(2));
    expect(videoShiftOf(p, 3), 0);
  });

  test('periods that cannot be read are never rewritten', () {
    // Not JSON, and a list that fails after a good item.
    for (final raw in ['{', '[{"n":3,"s":1},7]']) {
      final p = _fourPeriods().copyWith(extraPeriodsJson: Value(raw));
      expect(withShiftedClock(p, 500).extraPeriodsJson, raw);
      expect(withShiftedClock(p, 500).kickoffEpochMs, _kickoff + 500);
      expect(withPeriodStarted(p, 3, 1).extraPeriodsJson, raw);
      expect(withPeriodEnded(p, 2, 1).extraPeriodsJson, raw);
    }
  });

  test('a project written before v13 still decodes', () {
    final json = project('live:1', kind: AnalysisKind.live).toJson()
      ..removeWhere((key, _) => const {'periodCount', 'extraPeriodsJson', 'extraAnchorsJson', 'syncMode'}.contains(key));
    final p = AnalysisProjectRow.fromJson(json);
    expect((p.periodCount, p.syncMode), (null, null));
  });

  test('applyAnchors moves the marks of extra periods and stores the mode', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = AnalysisRepository(db);
    await repo.upsertProject(_fourPeriods());
    await repo.upsertMark(mark('c', 'live:4', instant: 31 * _min, source: liveSourceType, period: 3));
    await repo.applyAnchors('live:4', anchors: {1: 100000, 3: 1600000});
    Future<int> start() async => (await repo.marks('live:4')).single.startMs;
    // 1 min into period 3, ten seconds before.
    expect(await start(), 1600000 + _min - 10000);

    await repo.applyAnchors('live:4', mode: VideoSyncMode.single);
    expect(await start(), 100000 + 31 * _min - 10000);
    final p = (await repo.project('live:4'))!;
    expect((p.syncMode, p.extraAnchorsJson), (VideoSyncMode.single, '{"3":1600000}'));
    expect(resolveMarkWindow((await repo.marks('live:4')).single, p).startMs, await start());
  });
}
