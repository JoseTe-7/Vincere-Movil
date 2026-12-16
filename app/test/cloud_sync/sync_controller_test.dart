import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/media/media_store.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/cloud_sync/data/drift_sync_stores.dart';
import 'package:vincere_handball/features/cloud_sync/drive_sync_controller.dart';
import 'package:vincere_handball/features/cloud_sync/presentation/sync_status_chip.dart';
import 'package:vincere_handball/features/cloud_sync/sync_providers.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/profile/cloud_auth.dart';
import 'package:vincere_handball/features/profile/google_drive_service.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'sync_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSyncRemote remote;
  late FakeCloudAuth auth;
  late Device device;
  late FakeMediaStore media;

  setUp(() async {
    remote = FakeSyncRemote();
    auth = FakeCloudAuth();
    media = FakeMediaStore();
    device = await Device.create('me', remote);
  });

  tearDown(() => device.db.close());

  Future<ProviderContainer> start() async {
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(device.prefs),
      libraryDatabaseProvider.overrideWithValue(device.db),
      libraryEnabledProvider.overrideWithValue(true),
      cloudAuthProvider.overrideWithValue(auth),
      syncRemoteProvider.overrideWithValue(remote),
      mediaStoreProvider.overrideWithValue(media),
      syncTimingsProvider.overrideWithValue(const SyncTimings(
        start: Duration.zero,
        journal: Duration(milliseconds: 5),
        debounce: Duration(milliseconds: 10),
      )),
    ]);
    addTearDown(container.dispose);
    container.listen(syncStatusProvider, (_, _) {});
    return container;
  }

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 400 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue);
  }

  Future<void> reach(ProviderContainer c, bool Function(SyncStatus s) test) =>
      until(() => test(c.read(syncStatusProvider)));

  bool synced(SyncStatus s) => s.phase == SyncPhase.idle && s.lastSyncAt != null;

  test('syncs at startup and again after a local change', () async {
    final c = await start();
    await reach(c, synced);
    // A file with nothing to hold is not created.
    expect(remote.files.keys, [tagTemplatesFile]);
    expect(device.prefs.getString(syncAccountKey), 'one');
    await device.db.insertTeam(id: 't1', name: 'New team');
    await until(() =>
        remote.files.containsKey(profileAndTeamsFile) &&
        remote.records(profileAndTeamsFile, 'teams').containsKey('t1'));
  });

  test('the first sync with data on both sides waits for confirmation and keeps a copy', () async {
    final other = await Device.create('other', remote, values: {'profile.name': 'Luis'});
    addTearDown(other.db.close);
    await other.db.insertTeam(id: 'theirs', name: 'Theirs');
    await other.sync();
    device = await Device.create('me', remote);
    await device.db.insertTeam(id: 'mine', name: 'Mine');
    final c = await start();
    await reach(c, (s) => s.preview != null);
    expect([for (final t in await device.db.allTeams()) t.id], ['mine']);
    await c.read(syncStatusProvider.notifier).confirmFirstSync();
    await reach(c, synced);
    expect([for (final t in await device.db.allTeams()) t.id], unorderedEquals(['mine', 'theirs']));
    expect(media.written.keys.single, startsWith('sync_backups/'));
  });

  for (final (name, error, phase, code) in [
    ('401', const GoogleDriveException('no', statusCode: 401, kind: DriveErrorKind.unauthorized), SyncPhase.needsAuthorization, null),
    ('token without gesture', const CloudAuthException(CloudAuthError.needsAuthorization, 'tap'), SyncPhase.needsAuthorization, null),
    ('429', GoogleDriveException.fromResponse(429, ''), SyncPhase.error, 'throttled'),
    ('quota 403', GoogleDriveException.fromResponse(403, 'storageQuotaExceeded'), SyncPhase.error, 'driveFull'),
    ('offline', http.ClientException('no network'), SyncPhase.offline, null),
  ]) {
    test('$name leaves ${phase.name} and local data as it was; it recovers', () async {
      await device.db.insertTeam(id: 't1', name: 'Mine');
      remote.failure = error;
      final c = await start();
      await reach(c, (s) => s.phase == phase);
      expect(c.read(syncStatusProvider).errorCode, code);
      expect((await device.db.allTeams()).single.name, 'Mine');
      remote.failure = null;
      await c.read(syncStatusProvider.notifier).syncNow();
      await reach(c, synced);
    });
  }

  test('signed out: disabled, but changes are still journaled', () async {
    await auth.signOut();
    final c = await start();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c.read(syncStatusProvider).phase, SyncPhase.disabled);
    await device.db.insertTeam(id: 't1', name: 'Offline');
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect([for (final e in await device.db.select(device.db.syncEntries).get()) e.syncId], contains('t1'));
    expect(remote.files, isEmpty);
    auth.set(FakeCloudAuth.ready('one'));
    await reach(c, synced);
    expect(remote.records(profileAndTeamsFile, 'teams').keys, contains('t1'));
  });

  group('another account', () {
    Future<ProviderContainer> switched() async {
      await device.db.insertTeam(id: 't1', name: 'Mine');
      final c = await start();
      await reach(c, synced);
      remote.files.clear();
      remote.revisions.clear();
      remote.writes.clear();
      auth.set(FakeCloudAuth.ready('two'));
      await reach(c, (s) => s.phase == SyncPhase.accountMismatch);
      await c.read(syncStatusProvider.notifier).syncNow();
      expect(remote.writes, isEmpty, reason: 'nothing moves before the user chooses');
      return c;
    }

    test('upload: the local data goes to the new account', () async {
      final c = await switched();
      await c.read(syncStatusProvider.notifier).resolveAccount(AccountSwitch.uploadLocal);
      await reach(c, synced);
      expect(remote.records(profileAndTeamsFile, 'teams').keys, contains('t1'));
      expect(device.prefs.getString(syncAccountKey), 'two');
    });

    /// The other account holds its own data, in every sync file.
    Future<void> fillAccountTwo() async {
      final other = await Device.create('other', remote, values: {'profile.name': 'Luis'});
      addTearDown(other.db.close);
      await other.db.insertTeam(id: 'theirs', name: 'Theirs');
      await other.db.createSession(name: 'Theirs', type: SessionType.match);
      await other.sync();
      remote.writes.clear();
    }

    test('replace: confirmed records go, a copy is kept and can be restored', () async {
      final c = await switched();
      await fillAccountTwo();
      final controller = c.read(syncStatusProvider.notifier);
      final preview = (await controller.previewReplace())!;
      expect((preview.remoteIncomplete, preview.teams), (false, 1));
      await controller.resolveAccount(AccountSwitch.replaceLocal, confirmed: preview);
      await reach(c, synced);
      expect([for (final t in await device.db.allTeams()) t.id], ['theirs']);
      expect(media.written.values.last, contains('Mine'));
      expect(controller.lastBackupAt, isNotNull);

      expect(await controller.restoreLastBackup(), isTrue);
      await reach(c, synced);
      expect([for (final t in await device.db.allTeams()) t.id], unorderedEquals(['t1', 'theirs']));
      expect(remote.records(profileAndTeamsFile, 'teams')['t1']!['deletedAt'], isNull);
    });

    test('replace: an empty account or an unconfirmed replace deletes nothing', () async {
      final c = await switched();
      final controller = c.read(syncStatusProvider.notifier);
      final preview = (await controller.previewReplace())!;
      expect(preview.remoteIncomplete, isTrue);
      expect(preview.deletions, isEmpty);
      await controller.resolveAccount(AccountSwitch.replaceLocal, confirmed: preview);
      await reach(c, synced);
      expect((await device.db.allTeams()).single.name, 'Mine');
      expect(remote.records(profileAndTeamsFile, 'teams').keys, contains('t1'));
    });

    test('only the latest copies are kept', () async {
      final c = await switched();
      for (var i = 0; i < 7; i++) {
        device.prefs.setString(syncAccountKey, 'one');
        await c.read(syncStatusProvider.notifier).resolveAccount(AccountSwitch.uploadLocal);
      }
      expect(device.prefs.getStringList(syncBackupsKey), hasLength(syncBackupsKept));
      expect(media.written, hasLength(syncBackupsKept));
    });

    test('cancel: signs out and changes nothing', () async {
      final c = await switched();
      await c.read(syncStatusProvider.notifier).resolveAccount(AccountSwitch.cancel);
      await reach(c, (s) => s.phase == SyncPhase.disabled);
      expect((await device.db.allTeams()).single.name, 'Mine');
      expect(remote.writes, isEmpty);
    });
  });

  group('chip', () {
    for (final (name, theme) in [('light', AppTheme.light()), ('dark', AppTheme.dark()), ('vincere', AppTheme.vincere())]) {
      testWidgets('every state fits at text scale 2 ($name)', (tester) async {
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        addTearDown(tester.view.reset);
        for (final status in [
          const SyncStatus(phase: SyncPhase.syncing),
          SyncStatus(phase: SyncPhase.idle, lastSyncAt: DateTime(2026, 1, 1, 9, 30)),
          const SyncStatus(phase: SyncPhase.idle, preview: SyncPreview(local: 120, remote: 4000)),
          const SyncStatus(phase: SyncPhase.offline),
          const SyncStatus(phase: SyncPhase.needsAuthorization),
          const SyncStatus(phase: SyncPhase.accountMismatch),
          const SyncStatus(phase: SyncPhase.needsConnection),
          const SyncStatus(phase: SyncPhase.error, errorCode: 'driveFull'),
        ]) {
          await tester.pumpWidget(ProviderScope(
            key: UniqueKey(),
            overrides: [syncStatusProvider.overrideWith(() => _Fixed(status))],
            child: MaterialApp(
              theme: theme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(2), disableAnimations: true),
                child: Scaffold(body: SizedBox(width: 280, child: SyncStatusChip())),
              ),
            ),
          ));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('sync-status')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      });
    }

    testWidgets('takes no space while sync is disabled', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [syncStatusProvider.overrideWith(() => _Fixed(const SyncStatus()))],
        child: const MaterialApp(home: Center(child: SyncStatusChip())),
      ));
      expect(tester.getSize(find.byType(SyncStatusChip)), Size.zero);
    });
  });
}

class _Fixed extends SyncController {
  _Fixed(this.status);

  final SyncStatus status;

  @override
  SyncStatus build() => status;
}
