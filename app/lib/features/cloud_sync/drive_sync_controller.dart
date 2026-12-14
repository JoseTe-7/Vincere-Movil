import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/device_id.dart';
import '../../core/media/media_store.dart';
import '../../core/preferences.dart';
import '../analysis/data/analysis_repository.dart';
import '../library/library_providers.dart';
import '../playlists/dossier.dart';
import '../profile/analyst_profile.dart';
import '../profile/cloud_auth.dart';
import '../profile/drive_provider.dart';
import '../profile/google_drive_service.dart';
import '../quicktag/quick_tag.dart';
import '../teams/team_catalog.dart';
import 'data/drive_sync_remote.dart';
import 'data/sync_engine.dart';
import 'domain/sync_envelope.dart';
import 'domain/sync_remote.dart';
import 'sync_providers.dart';

const syncAccountKey = 'cloudSync.accountId';
const syncLastKey = 'cloudSync.lastSyncAt';
const syncDeviceKey = deviceIdKey;

/// Safety copies kept, oldest first, as `ISO time|media ref`.
const syncBackupsKey = 'cloudSync.backups';
const syncBackupsKept = 5;

/// Stable id of this install, the author of its changes.
String syncDeviceId(SharedPreferences prefs) => installDeviceId(prefs);

/// The remote the engine writes to; tests swap it for a fake.
final syncRemoteProvider = Provider<SyncRemote>(
  (ref) => DriveSyncRemote(
    ref.watch(googleDriveServiceProvider),
    deviceId: syncDeviceId(ref.read(sharedPreferencesProvider)),
  ),
);

/// Delays of the automatic triggers; tests shorten them.
class SyncTimings {
  const SyncTimings({
    this.start = const Duration(seconds: 2),
    this.journal = const Duration(seconds: 2),
    this.debounce = const Duration(seconds: 10),
    this.periodic = const Duration(minutes: 5),
  });

  final Duration start;
  final Duration journal;
  final Duration debounce;
  final Duration periodic;
}

final syncTimingsProvider = Provider<SyncTimings>((_) => const SyncTimings());

/// What a failed pass means for the user, and whether to try again by itself.
({SyncPhase phase, String? code, bool retry}) classifySyncError(Object error) {
  ({SyncPhase phase, String? code, bool retry}) failed(String code, {bool retry = false}) =>
      (phase: SyncPhase.error, code: code, retry: retry);
  const needsAuth = (phase: SyncPhase.needsAuthorization, code: null, retry: false);
  const offline = (phase: SyncPhase.offline, code: null, retry: true);

  if (error is CloudAuthException) return error.needsGesture ? needsAuth : failed('failed');
  if (error is GoogleDriveException) {
    return switch (error.kind) {
      DriveErrorKind.unauthorized => needsAuth,
      DriveErrorKind.rateLimited || DriveErrorKind.server => failed('throttled', retry: true),
      DriveErrorKind.storageFull => failed('driveFull'),
      _ => failed('failed'),
    };
  }
  if (error is SyncFormatException) {
    return failed(error.problem == SyncFormatProblem.newerVersion ? 'updateApp' : 'corrupt');
  }
  if (error is SyncConflictException) return failed('conflict', retry: true);
  if (error is http.ClientException || error is TimeoutException) return offline;
  final text = '$error';
  if (text.contains('SocketException')) return offline;
  // Downloads report the status only in their text.
  final status = int.tryParse(RegExp(r'\((\d{3})\)').firstMatch(text)?[1] ?? '');
  if (status == 401) return needsAuth;
  if (status != null && (status == 429 || status >= 500)) return failed('throttled', retry: true);
  return failed('failed');
}

/// Runs the sync engine: at startup, after local changes, every few minutes while in the
/// foreground and on demand. The journal is kept up to date even while signed out.
class DriveSyncController extends SyncController {
  SyncEngine? _engine;
  CloudAuth? _auth;
  Timer? _startTimer, _journalTimer, _debounce, _periodic, _retry;
  AppLifecycleListener? _lifecycle;
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// Journal scans and passes run one after another.
  Future<void> _queue = Future.value();
  bool _confirmed = false;
  int _failures = 0;
  String? _accountId;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  SyncStatus build() {
    _engine = null;
    _confirmed = false;
    _failures = 0;
    // Without a library there is no journal, so nothing to sync.
    if (!ref.watch(libraryEnabledProvider)) return const SyncStatus();
    final auth = ref.watch(cloudAuthProvider);
    _auth = auth;
    _accountId = auth.state.account?.id;
    final authSub = auth.changes.listen(_onAuth);
    ref.listen(analystProfileProvider, (_, _) => _onLocalChange());
    ref.listen(dossiersProvider, (_, _) => _onLocalChange());
    ref.listen(quickTagProvider, (_, _) => _onLocalChange());
    ref.listen(localDataRevisionProvider, (_, _) => _onLocalChange());
    _startTimer = Timer(ref.read(syncTimingsProvider).start, _start);
    ref.onDispose(() {
      for (final t in [_startTimer, _journalTimer, _debounce, _periodic, _retry]) {
        t?.cancel();
      }
      _lifecycle?.dispose();
      _lifecycle = null;
      unawaited(authSub.cancel());
      for (final s in _subscriptions) {
        unawaited(s.cancel());
      }
      _subscriptions.clear();
    });
    return _resting(auth.state);
  }

  int? get _lastSyncMs => _prefs.getInt(syncLastKey);

  DateTime? get _lastSyncAt => switch (_lastSyncMs) {
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
        null => null,
      };

  /// The state between passes, from the account alone.
  SyncStatus _resting(CloudAuthState auth, {int pending = 0}) {
    final account = auth.account;
    final stored = _prefs.getString(syncAccountKey);
    final phase = switch (auth.status) {
      CloudAuthStatus.signedOut when auth.granted.isNotEmpty => SyncPhase.needsConnection,
      CloudAuthStatus.unavailable || CloudAuthStatus.signedOut => SyncPhase.disabled,
      _ when account == null => SyncPhase.disabled,
      _ when stored != null && stored != account.id => SyncPhase.accountMismatch,
      // Never allowed Drive: nothing to resume, the account section asks for it.
      CloudAuthStatus.needsAuthorization when auth.granted.isEmpty => SyncPhase.disabled,
      CloudAuthStatus.needsAuthorization => SyncPhase.needsAuthorization,
      CloudAuthStatus.ready => SyncPhase.idle,
    };
    return SyncStatus(phase: phase, lastSyncAt: _lastSyncAt, pending: pending);
  }

  SyncEngine _ensureEngine() => _engine ??= SyncEngine(
        db: ref.read(libraryDatabaseProvider),
        prefs: _prefs,
        remote: ref.read(syncRemoteProvider),
        deviceId: syncDeviceId(_prefs),
        backup: _saveBackup,
      );

  List<String> get _backups => _prefs.getStringList(syncBackupsKey) ?? const [];

  Future<void> _saveBackup(String name, String content) async {
    final media = ref.read(mediaStoreProvider);
    final saved = await media.write(name, Stream.value(utf8.encode(content)));
    final list = [..._backups, '${DateTime.now().toIso8601String()}|$saved'];
    while (list.length > syncBackupsKept) {
      final old = list.removeAt(0);
      try {
        await media.delete(old.substring(old.indexOf('|') + 1));
      } catch (e) {
        debugPrint('Could not delete an old sync copy: $e');
      }
    }
    await _prefs.setStringList(syncBackupsKey, list);
  }

  @override
  DateTime? get lastBackupAt =>
      _backups.isEmpty ? null : DateTime.tryParse(_backups.last.substring(0, _backups.last.indexOf('|')));

  @override
  Future<bool> restoreLastBackup() async {
    var restored = false;
    await _enqueue(() async {
      if (_backups.isEmpty) return;
      final entry = _backups.last;
      final bytes = await ref.read(mediaStoreProvider).read(entry.substring(entry.indexOf('|') + 1)).toList();
      await _ensureEngine().restoreBackup(utf8.decode([for (final chunk in bytes) ...chunk]));
      restored = true;
      await _adoptOrphanMarks();
      _notifyApplied();
    });
    if (restored) await _run();
    return restored;
  }

  @override
  Future<ReplacePreview?> previewReplace() async {
    ReplacePreview? preview;
    await _enqueue(() async {
      try {
        preview = await _ensureEngine().previewReplace();
      } catch (e) {
        _fail(e);
      }
    });
    return preview;
  }

  Future<void> _enqueue(Future<void> Function() job) => _queue = _queue.then((_) async {
        if (!ref.mounted) return;
        try {
          await job();
        } catch (e) {
          debugPrint('Sync: $e');
        }
      });

  Future<void> _start() async {
    if (!ref.mounted) return;
    try {
      final db = ref.read(libraryDatabaseProvider);
      _subscriptions.add(db
          .tableUpdates(TableUpdateQuery.onAllTables([
            db.clubs,
            db.coachProfiles,
            db.teams,
            db.teamAssignments,
            db.tagTemplates,
            db.tags,
            db.sessions,
            db.clips,
            db.clipTags,
            db.analysisProjects,
            db.linkedMoments,
            db.mediaAssets,
          ]))
          .listen((_) => _onLocalChange()));
      _lifecycle = AppLifecycleListener(
        onShow: () {
          _startPeriodic();
          unawaited(_run());
        },
        onHide: () => _periodic?.cancel(),
      );
      _startPeriodic();
    } catch (e) {
      debugPrint('Sync could not start: $e');
      return;
    }
    await _run();
  }

  void _startPeriodic() {
    _periodic?.cancel();
    _periodic = Timer.periodic(ref.read(syncTimingsProvider).periodic, (_) => unawaited(_run()));
  }

  void _onAuth(CloudAuthState auth) {
    if (!ref.mounted) return;
    if (auth.account?.id != _accountId) {
      _accountId = auth.account?.id;
      _confirmed = false;
    }
    if (state.phase == SyncPhase.syncing) return;
    state = _resting(auth, pending: state.pending);
    if (auth.status == CloudAuthStatus.ready && _engine != null) unawaited(_run());
  }

  void _onLocalChange() {
    if (!ref.mounted || _lifecycle == null) return;
    final timings = ref.read(syncTimingsProvider);
    _journalTimer?.cancel();
    _journalTimer = Timer(timings.journal, () {
      unawaited(_enqueue(() async {
        final engine = _ensureEngine();
        await engine.scan();
        final pending = await engine.pendingSince(_lastSyncMs);
        if (!ref.mounted) return;
        state = SyncStatus(
          phase: state.phase,
          lastSyncAt: state.lastSyncAt,
          pending: pending,
          errorCode: state.errorCode,
          preview: state.preview,
        );
        // Changes the sync itself made are not pending, so they start nothing.
        if (pending == 0 || state.phase == SyncPhase.disabled) return;
        _debounce?.cancel();
        _debounce = Timer(timings.debounce, () => unawaited(_run()));
      }));
    });
  }

  @override
  Future<void> syncNow() {
    _failures = 0;
    return _run();
  }

  @override
  Future<void> confirmFirstSync() {
    _confirmed = true;
    return _run();
  }

  @override
  Future<void> resolveAccount(AccountSwitch choice, {ReplacePreview? confirmed}) async {
    final auth = _auth;
    final account = auth?.state.account;
    if (auth == null || account == null) return;
    if (choice == AccountSwitch.cancel) {
      await auth.signOut();
      return;
    }
    var done = false;
    await _enqueue(() async {
      state = SyncStatus(phase: SyncPhase.syncing, lastSyncAt: state.lastSyncAt);
      try {
        final engine = _ensureEngine();
        if (choice == AccountSwitch.replaceLocal) {
          await engine.replaceLocal(confirmed: confirmed?.deletions ?? const {});
          await _adoptOrphanMarks();
          _notifyApplied();
        } else {
          await engine.backupLocal();
          await engine.scan();
          await engine.journal.clearTombstones();
          await engine.journal.clearBases();
        }
        await _prefs.setString(syncAccountKey, account.id);
        _confirmed = true;
        done = true;
      } catch (e) {
        _fail(e);
      }
    });
    if (done) await _run();
  }

  /// One full pass, if the account allows it.
  Future<void> _run() => _enqueue(() async {
        final auth = _auth;
        if (auth == null) return;
        _debounce?.cancel();
        _retry?.cancel();
        final engine = _ensureEngine();
        await engine.scan();
        if (!ref.mounted) return;
        final account = auth.state.account;
        final resting = _resting(auth.state, pending: await engine.pendingSince(_lastSyncMs));
        if (!ref.mounted) return;
        if (account == null || auth.state.status != CloudAuthStatus.ready || resting.phase != SyncPhase.idle) {
          state = resting;
          return;
        }
        state = SyncStatus(phase: SyncPhase.syncing, lastSyncAt: resting.lastSyncAt, pending: resting.pending);
        final startedMs = DateTime.now().millisecondsSinceEpoch;
        var applied = false;
        try {
          if (_prefs.getString(syncAccountKey) == null) {
            final preview = await engine.preview();
            if (!ref.mounted) return;
            if (!_confirmed && preview.local > 0 && preview.remote > 0) {
              state = SyncStatus(phase: SyncPhase.idle, pending: resting.pending, preview: preview);
              return;
            }
            if (preview.local > 0) await engine.backupLocal();
          }
          Future<void> pass() async {
            for (final file in SyncEngine.files) {
              // The user may have signed out or switched accounts meanwhile.
              if (auth.state.account?.id != account.id) break;
              applied = await engine.syncFile(file, accountId: account.id) || applied;
            }
          }

          await pass();
          // Another install's default club may just have arrived: fold it in and send the result.
          if (auth.state.account?.id == account.id && await engine.consolidateClubs()) {
            applied = true;
            await pass();
          }
          if (auth.state.account?.id == account.id) {
            await _prefs.setString(syncAccountKey, account.id);
            await _prefs.setInt(syncLastKey, startedMs);
          }
          _failures = 0;
          if (!ref.mounted) return;
          state = _resting(auth.state, pending: await engine.pendingSince(_lastSyncMs));
        } catch (e) {
          _fail(e);
        } finally {
          // Files applied before a failure stay applied.
          if (applied) {
            await _adoptOrphanMarks();
            _notifyApplied();
          }
        }
      });

  /// Marks received without their project (from an older app) get one, sent on the next pass.
  Future<void> _adoptOrphanMarks() async {
    if (!ref.mounted) return;
    try {
      await AnalysisRepository(ref.read(libraryDatabaseProvider)).ensureProjectsForOrphans();
    } catch (e) {
      debugPrint('Could not create the projects of synced marks: $e');
    }
  }

  void _fail(Object error) {
    debugPrint('Sync failed: $error');
    if (!ref.mounted) return;
    final kind = classifySyncError(error);
    state = SyncStatus(
      phase: kind.phase,
      lastSyncAt: _lastSyncAt,
      pending: state.pending,
      errorCode: kind.code,
    );
    if (!kind.retry) return;
    final seconds = min(60, 2 << min(_failures++, 5));
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds, milliseconds: Random().nextInt(1000)), () => unawaited(_run()));
  }

  void _notifyApplied() {
    if (!ref.mounted) return;
    ref.invalidate(analystProfileProvider);
    ref.invalidate(dossiersProvider);
    ref.invalidate(quickTagProvider);
    ref.invalidate(teamRostersProvider);
    ref.invalidate(sessionTeamAssignmentsProvider);
    ref.read(syncAppliedProvider.notifier).bump();
  }
}
