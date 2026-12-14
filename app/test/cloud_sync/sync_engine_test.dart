import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/cloud_sync/data/drift_sync_stores.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_envelope.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

import 'sync_fakes.dart';

const teamsJson = '[{"id":"t1","name":"Senior","categories":[],"players":[{"id":"p1","name":"Ana","number":7,'
    '"categoryId":null,"shirt":"XL"}],"exerciseCategories":[],"exercises":[],"colour":"red"}]';
const dossiersJson = '[{"id":"d1","name":"Contras","createdAt":1,"items":[{"clipId":"c1"}],"sectionIntros":true,"tone":"x"}]';

void main() {
  late FakeSyncRemote remote;

  setUp(() => remote = FakeSyncRemote());

  Future<Device> first() async {
    final a = await Device.create('device-a', remote, values: {
      'vincerehandball.teams.v1': teamsJson,
      'playlists.dossiers.v1': dossiersJson,
      'profile.name': 'Ana Ruiz',
    });
    addTearDown(a.db.close);
    await a.db.insertTeam(id: 't1', name: 'Senior');
    final s = await a.db.createSession(name: 'Final', type: SessionType.match, teamId: 't1');
    await a.addClip('c1', s.id);
    await a.db.setClipTags('c1', ['football.tag.goal']);
    await a.sync();
    return a;
  }

  Future<Device> second() async {
    final b = await Device.create('device-b', remote);
    addTearDown(b.db.close);
    await b.sync();
    return b;
  }

  test('a second device receives everything, without paths and with nothing lost on the first', () async {
    final a = await first();
    expect(remote.files[sessionsIndexFile], isNot(contains('/videos/')));
    final b = await second();

    final clip = (await b.db.clip('c1'))!;
    expect((clip.title, clip.filePath), ('Clip c1', ''));
    final asset = (await b.db.select(b.db.mediaAssets).get()).single;
    expect((asset.clipId, asset.state), ('c1', 'remoteOnly'));
    expect((await b.db.select(b.db.clipTags).get()).single.tagId, 'football.tag.goal');
    expect([for (final t in await b.db.allTeams()) t.name], ['Senior']);
    final teams = jsonDecode(b.prefs.getString('vincerehandball.teams.v1')!) as List;
    expect(((teams.single as Map)['players'] as List).single, containsPair('shirt', 'XL'));
    expect(jsonDecode(b.prefs.getString('playlists.dossiers.v1')!), jsonDecode(dossiersJson));
    expect(b.prefs.getString('profile.name'), 'Ana Ruiz');
    expect(b.prefs.getString('vincerehandball.sessionTeams.v1'), contains('t1'));

    await a.sync();
    expect((await a.db.clip('c1'))!.filePath, '/videos/clip.mp4');
  });

  test('once in step, another pass writes nothing', () async {
    final a = await first();
    final b = await second();
    await a.sync();
    await b.sync();
    remote.writes.clear();
    await a.sync();
    await b.sync();
    expect(remote.writes, isEmpty);
  });

  test('edits and deletions travel; unknown preference fields stay', () async {
    final a = await first();
    final b = await second();
    await b.db.updateSessionName((await b.db.latestSession())!.id, 'Final 2');
    await b.db.updateClip('c1', const ClipsCompanion(title: Value('Gol')));
    await b.sync();
    await a.sync();
    expect((await a.db.latestSession())!.name, 'Final 2');
    expect(((await a.db.clip('c1'))!.title, (await a.db.clip('c1'))!.filePath), ('Gol', '/videos/clip.mp4'));
    expect(a.prefs.getString('playlists.dossiers.v1'), contains('"tone":"x"'));
    expect(a.prefs.getString('vincerehandball.teams.v1'), contains('"colour":"red"'));

    await a.db.deleteClips(['c1']);
    await a.sync();
    await b.sync();
    expect(await b.db.clip('c1'), isNull);
    expect(remote.records(sessionsIndexFile, 'clips')['c1']!['deletedAt'], isNotNull);
  });

  test('deleting a session does not destroy a clip another device added to it', () async {
    final a = await first();
    final b = await second();
    final session = (await a.db.latestSession())!.id;
    await b.addClip('c2', session);
    await a.db.deleteSession(session);
    await a.sync();
    await b.sync();
    expect((await b.db.clip('c2'))?.filePath, '/videos/clip.mp4');
    expect(await b.db.session(session), isNotNull);
    await a.sync();
    expect((await a.db.clip('c2'))?.title, 'Clip c2');
    expect(await a.db.session(session), isNotNull);
  });

  test('a deleted team stays deleted on the other device', () async {
    final a = await first();
    final b = await second();
    await a.db.deleteTeam('t1');
    await a.prefs.setString('vincerehandball.teams.v1', '[]');
    await a.sync();
    await b.sync();
    expect(await b.db.allTeams(), isEmpty);
    expect(b.prefs.getString('vincerehandball.teams.v1'), '[]');
  });

  test('another device writing between download and upload is not overwritten', () async {
    final a = await first();
    final b = await second();
    await a.addClip('from-a', (await a.db.latestSession())!.id);
    await b.addClip('from-b', (await b.db.latestSession())!.id);
    remote.beforeRevision = b.sync;
    await a.sync();
    expect(remote.records(sessionsIndexFile, 'clips').keys, containsAll(['c1', 'from-a', 'from-b']));
    expect(await a.db.clip('from-b'), isNotNull);
  });

  test('records missing from the file are uploaded again', () async {
    final a = await first();
    remote.files.remove(sessionsIndexFile);
    remote.revisions.remove(sessionsIndexFile);
    await a.sync();
    expect(remote.records(sessionsIndexFile, 'clips').keys, ['c1']);
  });

  test('a corrupt or newer file is neither applied nor overwritten', () async {
    final a = await first();
    for (final bad in ['{broken', remote.files[profileAndTeamsFile]!.replaceFirst('"schemaVersion":1', '"schemaVersion":9')]) {
      remote.files[profileAndTeamsFile] = bad;
      remote.writes.clear();
      await expectLater(a.sync(), throwsA(isA<SyncFormatException>()));
      expect(remote.files[profileAndTeamsFile], bad);
      expect(remote.writes, isEmpty);
    }
    expect(await a.db.clip('c1'), isNotNull);
  });

  test('a bad record applies nothing at all, preferences included', () async {
    await first();
    final b = await Device.create('device-b', remote);
    addTearDown(b.db.close);
    final json = jsonDecode(remote.files[profileAndTeamsFile]!) as Map<String, dynamic>;
    final teams = (json['collections'] as Map)['teams'] as List;
    ((teams.first as Map)['data'] as Map)['name'] = 42;
    remote.files[profileAndTeamsFile] = jsonEncode(json);
    await expectLater(b.sync(), throwsA(anything));
    expect(b.prefs.getString('profile.name'), isNull);
    expect(await b.db.allTeams(), isEmpty);
  });

  test('a device with its clock ahead cannot win forever', () async {
    final ahead = await Device.create('ahead', remote, now: () => DateTime.now().add(const Duration(days: 30)));
    addTearDown(ahead.db.close);
    await ahead.db.insertTeam(id: 't9', name: 'Future');
    await ahead.sync();
    final b = await second();
    await ahead.db.updateTeam('t9', name: 'Edited ahead');
    await ahead.sync();
    final stamp = remote.records(profileAndTeamsFile, 'teams')['t9']!['updatedAt'] as int;
    // The fake has no server clock, so the writer's own limit applies.
    expect(stamp, greaterThan(0));
    await b.sync();
    final at = remote.records(profileAndTeamsFile, 'teams')['t9']!['updatedAt'] as int;
    expect(at, lessThanOrEqualTo(DateTime.now().add(const Duration(minutes: 6)).millisecondsSinceEpoch));
  });

  test('replacing with the account data keeps a copy and pushes no deletions', () async {
    await first();
    final other = FakeSyncRemote()
      ..files.addAll(remote.files)
      ..revisions.addAll(remote.revisions);
    final b = await Device.create('device-b', other);
    addTearDown(b.db.close);
    final s = await b.db.createSession(name: 'Mine', type: SessionType.training);
    await b.addClip('mine', s.id);
    await b.engine.scan();

    final plan = await b.engine.previewReplace();
    expect((plan.clips, plan.sessions), (1, 1));
    await b.engine.replaceLocal(confirmed: plan.deletions);
    expect(await b.db.clip('mine'), isNull);
    expect(await b.db.clip('c1'), isNotNull);
    expect(b.backups.values.single, allOf(contains('Mine'), contains('/videos/clip.mp4')));
    await b.sync();
    expect(other.records(sessionsIndexFile, 'clips').keys, ['c1']);
    expect(other.records(sessionsIndexFile, 'clips')['c1']!['deletedAt'], isNull);
  });

  test('a seed inserted after the first launch never wins over an edited one', () async {
    final a = await Device.create('device-a', remote);
    addTearDown(a.db.close);
    await a.db.insertTeam(id: 'seed-team', name: 'Seed');
    await a.db.updateTeam('seed-team', name: 'Renamed by the coach');
    await a.sync();
    await a.db.updateTeam('seed-team', name: 'Cadete B');
    await a.sync();
    final b = await Device.create('device-z', remote);
    addTearDown(b.db.close);
    await b.db.insertTeam(id: 'seed-team', name: 'Seed');
    await b.sync();
    expect((await b.db.allTeams()).single.name, 'Cadete B');
  });

  test('preferences read back nothing unreadable as deleted', () async {
    final a = await first();
    await a.prefs.setString('playlists.dossiers.v1', '{broken');
    await expectLater(a.sync(), throwsA(isA<FormatException>()));
    expect(remote.records(sessionsIndexFile, 'dossiers')['d1']!['deletedAt'], isNull);
  });

  test('the preview counts own records on both sides', () async {
    await first();
    final b = await Device.create('device-b', remote);
    addTearDown(b.db.close);
    final preview = await b.engine.preview();
    expect(preview.remote, greaterThan(5));
    expect(preview.local, 0);
  });
}
