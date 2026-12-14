import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/cloud_sync/data/drift_sync_stores.dart';
import 'package:vincere_handball/features/cloud_sync/data/drive_sync_remote.dart';
import 'package:vincere_handball/features/cloud_sync/data/sync_journal.dart';
import 'package:vincere_handball/features/club/club_repository.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'sync_fakes.dart';

/// A remote that knows how far off the device's clock is.
class _Clocked implements FakeSyncRemote, SyncRemoteDetails {
  _Clocked(this.inner, this.clockOffsetMs);

  final FakeSyncRemote inner;

  @override
  int? clockOffsetMs;

  @override
  String? fileIdOf(String file) => null;

  @override
  Future<({String? content, String? revision})> read(String file) => inner.read(file);

  @override
  Future<String?> revision(String file) => inner.revision(file);

  @override
  Future<String?> write(String file, String content) => inner.write(file, content);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('$invocation');
}

const _hour = Duration(hours: 1);
DateTime _slow() => DateTime.now().subtract(_hour);

void main() {
  late FakeSyncRemote remote;

  setUp(() => remote = FakeSyncRemote());

  Future<Device> device(String id, {SyncRemoteDetails? clock, DateTime Function()? now, Map<String, Object>? values}) async {
    final d = await Device.create(id, clock as FakeSyncRemote? ?? remote, now: now, values: values ?? const {});
    addTearDown(d.db.close);
    return d;
  }

  Future<String> teamName(Device d) async => (await d.db.allTeams()).single.name;

  Future<void> rename(Device d, String name) =>
      (d.db.update(d.db.teams)..where((t) => t.id.equals('t1'))).write(TeamsCompanion(name: Value(name)));

  group('clocks', () {
    test('a change made after the last sync beats the known version, whatever its stamp says', () async {
      final a = await device('device-a');
      final b = await device('device-b');
      await b.db.insertTeam(id: 't1', name: 'First');
      await b.sync();
      await a.sync();
      await rename(a, 'Edited');
      await a.engine.scan();
      // As if the clock it was stamped with were years behind.
      await (a.db.update(a.db.syncEntries)..where((e) => e.syncId.equals('t1')))
          .write(const SyncEntriesCompanion(updatedAt: Value(5)));
      await a.sync();
      expect(await teamName(a), 'Edited');
      await b.sync();
      expect(await teamName(b), 'Edited');
    });

    test('offline changes move to the server clock on the next sync', () async {
      final a = await device('device-a', clock: _Clocked(remote, 0), now: _slow);
      final b = await device('device-b');
      await b.db.insertTeam(id: 't1', name: 'First');
      await b.sync();
      await a.sync();
      await rename(b, 'Older');
      await b.sync();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await rename(a, 'Newer, offline');
      await a.engine.scan();
      (a.engine.remote as _Clocked).clockOffsetMs = _hour.inMilliseconds;
      await a.sync();
      expect(a.prefs.getInt(SyncJournal.clockOffsetKey), _hour.inMilliseconds);
      expect(await teamName(a), 'Newer, offline');
      await b.sync();
      expect(await teamName(b), 'Newer, offline');
    });
  });

  test('a write that lands over ours right away is merged again', () async {
    final a = await device('device-a');
    await a.db.insertTeam(id: 't1', name: 'First');
    await a.sync();
    final before = remote.files[profileAndTeamsFile]!;
    await a.db.insertTeam(id: 't2', name: 'Second');
    remote.afterWrite = () async {
      remote.files[profileAndTeamsFile] = before;
      remote.revisions[profileAndTeamsFile] = remote.revisions[profileAndTeamsFile]! + 1;
    };
    await a.sync();
    expect(remote.records(profileAndTeamsFile, 'teams').keys, unorderedEquals(['t1', 't2']));
  });

  group('default clubs', () {
    Future<List<String>> clubs(Device d) async => [for (final c in await d.db.select(d.db.clubs).get()) c.name];

    test('two fresh installs share one club', () async {
      final a = await device('device-a');
      final b = await device('device-b');
      await ClubRepository(a.db).ensureClub(seed: const ClubSeed(ownerName: 'Ana', ownerAnalystId: 'a'));
      await ClubRepository(b.db).ensureClub(seed: const ClubSeed(ownerName: 'Bea', ownerAnalystId: 'b'));
      await a.sync();
      await b.sync();
      await a.sync();
      expect(await clubs(a), [kDefaultClubName]);
      expect(await a.db.select(a.db.coachProfiles).get(), hasLength(2));
    });

    Future<void> oldClub(Device d, String id, String name) async {
      final at = DateTime(2026);
      await d.db.into(d.db.clubs).insert(ClubRow(id: id, name: name, createdAt: at));
      await d.db.into(d.db.coachProfiles).insert(CoachProfileRow(id: 'coach-$id', clubId: id, fullName: id, createdAt: at));
      await d.db.into(d.db.teamAssignments).insert(
          TeamAssignmentRow(id: 'role-$id', clubId: id, coachId: 'coach-$id', teamId: null, role: ClubRole.clubAdmin));
      final session = await d.db.createSession(name: id, type: SessionType.match);
      await (d.db.update(d.db.sessions)..where((s) => s.id.equals(session.id)))
          .write(SessionsCompanion(clubId: Value(id)));
    }

    Future<Set<String?>> references(Device d) async => {
          for (final c in await d.db.select(d.db.coachProfiles).get()) c.clubId,
          for (final r in await d.db.select(d.db.teamAssignments).get()) r.clubId,
          for (final s in await d.db.select(d.db.sessions).get()) s.clubId,
        };

    test('an untouched default club is folded into the named one without losing anything', () async {
      final a = await device('device-a');
      await oldClub(a, 'old-default', kDefaultClubName);
      await oldClub(a, 'named', 'CB Norte');
      expect(await a.db.consolidateDefaultClubs(), isTrue);
      expect(await clubs(a), ['CB Norte']);
      expect(await references(a), {'named'});
      expect(await a.db.select(a.db.coachProfiles).get(), hasLength(2));
      expect(await a.db.select(a.db.sessions).get(), hasLength(2));
      expect(await a.db.consolidateDefaultClubs(), isFalse);

      await a.sync();
      final b = await device('device-b');
      await b.sync();
      expect(await clubs(b), ['CB Norte']);
      expect(await references(b), {'named'});
    });

    test('two clubs with their own names both stay', () async {
      final a = await device('device-a');
      await oldClub(a, 'one', 'CB Norte');
      await oldClub(a, 'two', 'CB Sur');
      expect(await a.db.consolidateDefaultClubs(), isFalse);
      expect(await clubs(a), hasLength(2));
      expect(await ClubRepository(a.db).watchCoaches().first, hasLength(2));
    });
  });

  test('replacing with an account that lacks a file deletes nothing', () async {
    final a = await device('device-a');
    await a.db.insertTeam(id: 't1', name: 'Theirs');
    await a.sync();
    remote.files.remove(sessionsIndexFile);
    final b = await device('device-b');
    await b.db.insertTeam(id: 't2', name: 'Mine');
    final plan = await b.engine.previewReplace();
    expect(plan.remoteIncomplete, isTrue);
    expect(plan.deletions, isEmpty);
    await b.engine.replaceLocal(confirmed: {'teams/t2'});
    expect([for (final t in await b.db.allTeams()) t.id], unorderedEquals(['t1', 't2']));
    expect(b.backups, hasLength(1));
  });
}
