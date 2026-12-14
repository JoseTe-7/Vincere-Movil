import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/media/media_store.dart';
import 'package:vincere_handball/features/cloud_sync/data/sync_engine.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_remote.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/profile/cloud_auth.dart';

class FakeSyncRemote implements SyncRemote {
  final files = <String, String>{};
  final revisions = <String, int>{};
  final writes = <String>[];

  /// Thrown by every call while set.
  Object? failure;

  /// Runs once, right before the next revision check: another device writing meanwhile.
  Future<void> Function()? beforeRevision;

  String? _revision(String file) => revisions[file]?.toString();

  @override
  Future<({String? content, String? revision})> read(String file) async {
    if (failure != null) throw failure!;
    return (content: files[file], revision: _revision(file));
  }

  @override
  Future<String?> revision(String file) async {
    if (failure != null) throw failure!;
    final hook = beforeRevision;
    beforeRevision = null;
    await hook?.call();
    return _revision(file);
  }

  /// Runs once, right after the next write: another device writing over it.
  Future<void> Function()? afterWrite;

  @override
  Future<String?> write(String file, String content) async {
    if (failure != null) throw failure!;
    files[file] = content;
    revisions[file] = (revisions[file] ?? 0) + 1;
    writes.add(file);
    final written = _revision(file);
    final hook = afterWrite;
    afterWrite = null;
    await hook?.call();
    return written;
  }

  /// The records of a collection, by id.
  Map<String, Map<String, dynamic>> records(String file, String collection) {
    final json = jsonDecode(files[file]!) as Map<String, dynamic>;
    return {
      for (final r in ((json['collections'] as Map)[collection] as List? ?? const []))
        (r as Map<String, dynamic>)['id'] as String: r,
    };
  }
}

class FakeCloudAuth implements CloudAuth {
  FakeCloudAuth([String accountId = 'one']) : _state = ready(accountId);

  static CloudAuthState ready(String id) => CloudAuthState(
        status: CloudAuthStatus.ready,
        account: CloudAccount(id: id, email: '$id@example.com'),
        granted: const {DriveAccess.appFiles},
      );

  CloudAuthState _state;
  final _changes = StreamController<CloudAuthState>.broadcast();

  void set(CloudAuthState next) {
    _state = next;
    _changes.add(next);
  }

  @override
  CloudAuthState get state => _state;
  @override
  Stream<CloudAuthState> get changes => _changes.stream;
  @override
  Future<void> restore() async {}
  @override
  Future<void> signIn() async {}
  @override
  Future<void> authorize(DriveAccess access) async {}
  @override
  Future<String> accessToken(DriveAccess access, {bool forceRefresh = false}) async => 'token';
  @override
  Future<void> signOut() async => set(const CloudAuthState(status: CloudAuthStatus.signedOut));
}

class FakeMediaStore implements MediaStore {
  final written = <String, String>{};

  @override
  Future<String> write(String key, Stream<List<int>> bytes) async {
    written[key] = utf8.decode([for (final chunk in await bytes.toList()) ...chunk]);
    return key;
  }

  @override
  Stream<List<int>> read(String ref) => Stream.value(utf8.encode(written[ref]!));

  @override
  Future<void> delete(String ref) async => written.remove(ref);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('$invocation');
}

/// A preferences instance of its own, so two devices can live in one test.
Future<SharedPreferences> devicePrefs([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

class Device {
  Device._(this.db, this.prefs, this.engine, this.backups);

  final LibraryDatabase db;
  final SharedPreferences prefs;
  final SyncEngine engine;
  final Map<String, String> backups;

  static Future<Device> create(
    String id,
    SyncRemote remote, {
    Map<String, Object> values = const {},
    DateTime Function()? now,
  }) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final prefs = await devicePrefs(values);
    final db = LibraryDatabase(NativeDatabase.memory());
    final backups = <String, String>{};
    final engine = SyncEngine(
      db: db,
      prefs: prefs,
      remote: remote,
      deviceId: id,
      now: now,
      backup: (name, content) async => backups[name] = content,
    );
    // The journal registers what is there on first launch.
    await engine.scan();
    return Device._(db, prefs, engine, backups);
  }

  Future<void> sync() async {
    // Stamps are milliseconds: keep changes of consecutive steps apart.
    await Future<void>.delayed(const Duration(milliseconds: 3));
    for (final file in SyncEngine.files) {
      await engine.syncFile(file, accountId: 'one');
    }
  }

  Future<void> addClip(String id, String sessionId, {String path = '/videos/clip.mp4'}) {
    final now = DateTime(2026, 5, 1);
    return db.addClip(ClipsCompanion.insert(
      id: id,
      sessionId: sessionId,
      requestedAt: now,
      filePath: path,
      sizeBytes: 10,
      title: Value('Clip $id'),
      createdAt: now,
      updatedAt: now,
    ));
  }
}
