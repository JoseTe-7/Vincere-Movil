import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/analysis/data/analysis_repository.dart';
import 'package:vincere_handball/features/analysis/data/mark_window.dart';
import 'package:vincere_handball/features/analysis/domain/analysis_kind.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

AnalysisProjectRow project(String id, {AnalysisKind kind = AnalysisKind.youtube, String? device, bool active = false}) =>
    AnalysisProjectRow(
      id: id,
      kind: kind,
      title: id,
      ownerDeviceId: device,
      isMatchActive: active,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

LinkedMomentRow mark(String id, String projectId,
        {int? instant, int start = 0, int end = 0, String source = youtubeSourceType, int? period, int? adjust}) =>
    LinkedMomentRow(
      id: id,
      sessionId: projectId,
      sourceType: source,
      sourceRef: projectId,
      startMs: start,
      endMs: end,
      tagIdsJson: '[]',
      instantMs: instant,
      preMs: instant == null ? null : 10000,
      postMs: instant == null ? null : 3000,
      adjustMs: adjust,
      period: period,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late LibraryDatabase db;
  late AnalysisRepository repo;

  setUp(() {
    db = LibraryDatabase(NativeDatabase.memory());
    repo = AnalysisRepository(db, now: () => DateTime(2026, 2));
  });
  tearDown(() => db.close());

  test('projects are listed with their mark count and deleted with their marks', () async {
    await repo.upsertProject(project('yt:a'));
    await repo.upsertProject(project('yt:b'));
    await repo.upsertMark(mark('m1', 'yt:a', instant: 20000));
    await repo.upsertMark(mark('m2', 'yt:a', instant: 50000));
    final list = await repo.watchProjects().first;
    expect({for (final s in list) s.project.id: s.markCount}, {'yt:a': 2, 'yt:b': 0});

    await repo.deleteProject('yt:a');
    expect(await repo.project('yt:a'), isNull);
    expect(await repo.marks('yt:a'), isEmpty);
  });

  test('upsert writes nulls and derives the window of the mark', () async {
    await repo.upsertProject(project('yt:a').copyWith(teamId: const Value('t1')));
    await repo.upsertProject(project('yt:a'));
    expect((await repo.project('yt:a'))!.teamId, isNull);

    await repo.upsertMark(mark('m', 'yt:a', instant: 20000, adjust: 1000));
    var row = (await repo.marks('yt:a')).single;
    expect((row.startMs, row.endMs), (11000, 24000));
    await repo.upsertMark(row.copyWith(adjustMs: const Value(null)));
    row = (await repo.marks('yt:a')).single;
    expect((row.adjustMs, row.startMs, row.endMs), (null, 10000, 23000));
  });

  test('an old mark keeps its window and gains an instant when saved', () async {
    await repo.upsertProject(project('yt:a'));
    await repo.upsertMark(mark('m', 'yt:a', start: 5000, end: 9000));
    final row = (await repo.marks('yt:a')).single;
    expect((row.instantMs, row.preMs, row.postMs, row.startMs, row.endMs), (5000, 0, 4000, 5000, 9000));
  });

  test('anchors place the live marks of each half; video marks are not moved', () async {
    await repo.upsertProject(project('live:1', kind: AnalysisKind.live).copyWith(
          kickoffEpochMs: const Value(1000000),
          secondHalfKickoffEpochMs: const Value(3000000),
        ));
    await repo.upsertMark(mark('a', 'live:1', instant: 60000, source: liveSourceType, adjust: 1000));
    await repo.upsertMark(mark('b', 'live:1', instant: 2100000, source: liveSourceType, period: 2));
    await repo.upsertMark(mark('v', 'live:1', instant: 500000));

    await repo.applyAnchors('live:1', anchors: {1: 120000});
    Future<Map<String, int>> starts() async => {for (final m in await repo.marks('live:1')) m.id: m.startMs};
    expect(await starts(), {'a': 171000, 'b': 2210000, 'v': 490000});

    await repo.applyAnchors('live:1', anchors: {2: 2500000});
    expect(await starts(), {'a': 171000, 'b': 2590000, 'v': 490000});

    await repo.applyAnchors('live:1', resetAdjust: true);
    expect(await starts(), {'a': 170000, 'b': 2590000, 'v': 490000});
    final p = (await repo.project('live:1'))!;
    expect((p.anchorFirstMs, p.anchorSecondMs, p.updatedAt), (120000, 2500000, DateTime(2026, 2)));
    expect(resolveMarkWindow((await repo.marks('live:1')).first, p, durationMs: 100000), (startMs: 100000, endMs: 100000));
  });

  test('saving the position does not touch updatedAt', () async {
    await repo.upsertProject(project('yt:a'));
    await repo.savePosition('yt:a', 42000);
    final row = (await repo.project('yt:a'))!;
    expect((row.lastPositionMs, row.updatedAt), (42000, DateTime(2026)));
  });

  test('marks without a project get one', () async {
    await db.upsertLinkedMoment(mark('m', 'yt:abc', start: 1, end: 2).copyWith(sourceRef: 'abc'));
    await db.upsertLinkedMoment(mark('n', 'live:9', instant: 1, source: liveSourceType));
    expect(await repo.ensureProjectsForOrphans(), 2);
    final yt = (await repo.project('yt:abc'))!;
    expect((yt.kind, yt.videoId, yt.url), (AnalysisKind.youtube, 'abc', 'https://youtu.be/abc'));
    final live = (await repo.project('live:9'))!;
    expect((live.kind, live.videoId, live.url, live.isMatchActive), (AnalysisKind.live, null, null, false));
    expect(await repo.ensureProjectsForOrphans(), 0);
  });

  test('the active live match is the one of this device', () async {
    await repo.upsertProject(project('live:other', kind: AnalysisKind.live, device: 'b', active: true));
    await repo.upsertProject(project('live:old', kind: AnalysisKind.live, device: 'a'));
    expect(await repo.activeLiveProject('a'), isNull);
    await repo.upsertProject(project('live:mine', kind: AnalysisKind.live, device: 'a', active: true));
    expect((await repo.activeLiveProject('a'))!.id, 'live:mine');
  });
}
