import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/analysis/data/analysis_repository.dart';
import 'package:vincere_handball/features/analysis/domain/analysis_kind.dart';
import 'package:vincere_handball/features/cloud_sync/data/drift_sync_stores.dart';
import 'package:vincere_handball/features/cloud_sync/data/sync_journal.dart';

import '../cloud_sync/sync_fakes.dart';
import 'analysis_repository_test.dart' show mark, project;

void main() {
  late FakeSyncRemote remote;

  setUp(() => remote = FakeSyncRemote());

  Future<Device> device(String id) async {
    final d = await Device.create(id, remote);
    addTearDown(d.db.close);
    return d;
  }

  test('projects and marks travel, the player position stays on its device', () async {
    final a = await device('device-a');
    final repo = AnalysisRepository(a.db);
    await repo.upsertProject(project('yt:a'));
    await repo.upsertMark(mark('m', 'yt:a', instant: 20000).copyWith(note: const Value('x')));
    await repo.savePosition('yt:a', 5000);
    await a.sync();
    expect(remote.files[sessionsIndexFile], isNot(contains('lastPositionMs')));

    final b = await device('device-b');
    await b.sync();
    final there = AnalysisRepository(b.db);
    expect((await there.project('yt:a'))!.lastPositionMs, isNull);
    expect((await there.marks('yt:a')).single.note, 'x');

    // A cleared value reaches the other device.
    await there.upsertMark((await there.marks('yt:a')).single.copyWith(note: const Value(null)));
    await b.sync();
    await a.sync();
    expect((await repo.marks('yt:a')).single.note, isNull);
    expect((await repo.project('yt:a'))!.lastPositionMs, 5000);
  });

  test('a project deleted here comes back for a mark added elsewhere afterwards', () async {
    final a = await device('device-a');
    final repo = AnalysisRepository(a.db);
    await repo.upsertProject(project('yt:a'));
    await a.sync();
    final b = await device('device-b');
    await b.sync();

    await repo.deleteProject('yt:a');
    await a.sync();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await AnalysisRepository(b.db).upsertMark(mark('m', 'yt:a', instant: 20000));
    await b.sync();
    await a.sync();
    expect(await repo.project('yt:a'), isNotNull);
    expect(await repo.marks('yt:a'), hasLength(1));
  });

  test('the columns added by the upgrade do not count as a change while empty', () async {
    final a = await device('device-a');
    final store = DriftSyncStores(a.db).linkedMoments;
    await a.db.upsertLinkedMoment(mark('m', 'yt:a', start: 1, end: 2));
    final data = (await store.readAll())['m']!;
    final before = {...data}..removeWhere((key, _) => store.addedColumns.contains(key));
    expect(SyncJournal.hashOf(store.hashedData(data)), SyncJournal.hashOf(before));
    expect(store.addedColumns, hasLength(9));
    expect(data.keys, containsAll(store.addedColumns));
    expect(mark('m', 'yt:a').sourceType, youtubeSourceType);
  });
}
