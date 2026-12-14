import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../library/data/library_database.dart';
import '../../teams/team_catalog.dart';
import '../domain/sync_envelope.dart';
import '../domain/sync_json.dart';
import '../domain/sync_merger.dart';
import '../domain/sync_record.dart';
import '../domain/sync_remote.dart';
import '../domain/sync_status.dart';
import 'drift_sync_stores.dart';
import 'drive_sync_remote.dart';
import 'local_sync_store.dart';
import 'prefs_sync_stores.dart';
import 'sync_journal.dart';

typedef SyncCollections = Map<String, Map<String, SyncRecord>>;

/// Another device kept writing the same file while we tried to.
class SyncConflictException implements Exception {
  const SyncConflictException(this.file);

  final String file;

  @override
  String toString() => 'SyncConflictException($file)';
}

/// The local side: every synced table and preference, parents before children.
List<LocalSyncStore> buildSyncStores(LibraryDatabase db, SharedPreferences prefs) {
  final tables = DriftSyncStores(
    db,
    onSessionTeam: (session, team) async {
      final raw = prefs.getString(TeamCatalog.sessionTeamsKey);
      final map = raw == null ? <String, dynamic>{} : jsonDecode(raw) as Map<String, dynamic>;
      if (map[session] == team) return;
      if (team == null) {
        map.remove(session);
      } else {
        map[session] = team;
      }
      await prefs.setString(TeamCatalog.sessionTeamsKey, jsonEncode(map));
    },
    onTeamDeleted: (team) => TeamItemSyncStore.removeTeam(prefs, team),
  );
  return [
    ProfileSyncStore(prefs),
    tables.clubs,
    tables.coaches,
    tables.teams,
    tables.assignments,
    ...TeamItemSyncStore.all(prefs, db),
    tables.templates,
    tables.tags,
    QuickTagSyncStore(prefs),
    tables.sessions,
    tables.clips,
    tables.clipTags,
    DossierSyncStore(prefs),
    tables.analysisProjects,
    tables.linkedMoments,
    tables.media,
  ];
}

/// One sync pass per file: download, merge, check that the file did not change, upload, apply.
/// Any error leaves the local data as it was.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.prefs,
    required this.remote,
    required this.deviceId,
    required this.backup,
    DateTime Function()? now,
  })  : now = now ?? DateTime.now,
        stores = buildSyncStores(db, prefs) {
    journal = SyncJournal(db: db, prefs: prefs, deviceId: deviceId, now: this.now);
  }

  /// In order: what a file refers to is applied before it, and a failure stops there.
  static const files = [profileAndTeamsFile, tagTemplatesFile, sessionsIndexFile];
  static const maxAttempts = 3;

  final LibraryDatabase db;
  final SharedPreferences prefs;
  final SyncRemote remote;
  final String deviceId;
  final DateTime Function() now;

  /// Stores a safety copy of the local data.
  final Future<void> Function(String name, String content) backup;
  final List<LocalSyncStore> stores;
  late final SyncJournal journal;

  List<LocalSyncStore> _storesOf(String file) => [
        for (final s in stores)
          if (s.file == file) s,
      ];

  SyncRemoteDetails? get _details => remote is SyncRemoteDetails ? remote as SyncRemoteDetails : null;

  int get _nowMs => journal.nowMs();

  /// Must run before merging, once the remote has answered something.
  Future<void> _adoptClock() async {
    final measured = _details?.clockOffsetMs;
    if (measured != null) await journal.adoptClockOffset(measured);
  }

  /// Records local changes in the journal (also while signed out).
  Future<SyncCollections> scan() => journal.scan(stores);

  /// Journal entries newer than [sinceMs], a time of this device (all of them when null).
  Future<int> pendingSince(int? sinceMs) async {
    final since = sinceMs == null ? 0 : sinceMs + journal.clockOffsetMs;
    return [
      for (final e in await db.select(db.syncEntries).get())
        if (e.updatedAt > since) e,
    ].length;
  }

  SyncCollections mergeCollections(SyncCollections a, SyncCollections b, int nowMs) => reviveParents(
        {
          for (final name in {...a.keys, ...b.keys})
            name: SyncMerger.dropExpired(
              SyncMerger.merge(
                SyncMerger.clampFuture(a[name] ?? const {}, nowMs),
                SyncMerger.clampFuture(b[name] ?? const {}, nowMs),
              ),
              nowMs,
            ),
        },
        nowMs: nowMs,
        deviceId: deviceId,
      );

  /// Stamps every record of [local] that [changedHere] selects above the version in [other], so a
  /// change made after seeing that version never loses to it, whatever the clocks say.
  static SyncCollections _stampOver(
    SyncCollections local,
    SyncCollections other,
    bool Function(String collection, SyncRecord mine, SyncRecord theirs) changedHere,
  ) =>
      {
        for (final MapEntry(key: name, value: records) in local.entries)
          name: {
            for (final MapEntry(key: id, value: r) in records.entries)
              id: switch (other[name]?[id]) {
                final SyncRecord o when r.updatedAt <= o.updatedAt && changedHere(name, r, o) => r.copyWith(
                    updatedAt: o.updatedAt + 1,
                    deletedAt: r.isDeleted ? o.updatedAt + 1 : null,
                  ),
                _ => r,
              },
          },
      };

  static bool _sameStamp(SyncRecord a, SyncRecord b) => a.updatedAt == b.updatedAt && a.deviceId == b.deviceId;

  /// [local] with the changes made since the last sync over versions the remote has not touched.
  Future<SyncCollections> _overKnown(SyncCollections local, SyncCollections theirs) async {
    final known = {for (final name in local.keys) name: await journal.entries(name)};
    return _stampOver(local, theirs, (name, mine, other) {
      final e = known[name]![mine.id];
      return e != null &&
          e.baseUpdatedAt == other.updatedAt &&
          e.baseDeviceId == other.deviceId &&
          !_sameStamp(mine, other);
    });
  }

  /// True when something changed on this device.
  Future<bool> syncFile(String file, {required String accountId}) async {
    var changed = false;
    // What was merged in an attempt that lost a race: the other writer may not have had it.
    SyncCollections carried = const {};
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final read = await remote.read(file);
      await _adoptClock();
      final envelope = read.content == null
          ? SyncEnvelope(file: SyncEnvelope.baseName(file))
          : SyncEnvelope.decode(read.content!, file);
      final nowMs = _nowMs;
      final local = await journal.scan(_storesOf(file));
      final theirs = carried.isEmpty ? envelope.collections : mergeCollections(carried, envelope.collections, nowMs);
      final merged = mergeCollections(await _overKnown(local, theirs), theirs, nowMs);
      final next = SyncEnvelope(file: envelope.file, collections: merged, extra: envelope.extra);
      var revision = read.revision;
      if (!jsonEquals(next.content, envelope.content)) {
        if (await remote.revision(file) != read.revision) continue;
        final written = await remote.write(file, next.encode(deviceId: deviceId, writtenAt: now()));
        revision = await remote.revision(file);
        // Someone wrote right after us, maybe over our version: merge again. A write that started
        // from the old revision and lands after this check still goes unnoticed; this device then
        // pushes its records again on its next pass (they are newer, or missing in the file).
        if (written != null && revision != written) {
          carried = merged;
          continue;
        }
      }
      final applied = await _apply(file, local, merged, nowMs);
      changed |= applied.changed;
      await _saveState(accountId, file, revision);
      // A deletion was refused here to protect data: push that record again.
      if (!applied.revived) return changed;
    }
    throw SyncConflictException(file);
  }

  Future<void> _saveState(String accountId, String file, String? revision) async {
    final fileId = _details?.fileIdOf(file);
    if (fileId == null) return;
    await db.into(db.syncRemoteState).insertOnConflictUpdate(SyncRemoteStateRow(
          accountId: accountId,
          fileName: file,
          fileId: fileId,
          headRevisionId: revision,
          lastSyncAt: now(),
        ));
  }

  /// Runs [body] in a database transaction, restoring the preferences too if it fails.
  Future<T> _atomically<T>(Future<T> Function() body) async {
    final keys = {
      for (final s in stores) ...s.preferenceKeys,
      TeamCatalog.sessionTeamsKey,
      SyncJournal.baselinedKey,
    };
    final before = {for (final k in keys) k: prefs.get(k)};
    try {
      return await db.transaction(body);
    } catch (_) {
      for (final MapEntry(:key, :value) in before.entries) {
        if (prefs.get(key) == value) continue;
        if (value == null) {
          await prefs.remove(key);
        } else if (value is String) {
          await prefs.setString(key, value);
        } else if (value is List) {
          await prefs.setStringList(key, value.cast<String>());
        }
      }
      rethrow;
    }
  }

  Future<({bool changed, bool revived})> _apply(
    String file,
    SyncCollections before,
    SyncCollections merged,
    int nowMs,
  ) =>
      _atomically(() async {
        final own = _storesOf(file);
        // Merged again with what is here now, so an edit made during the upload is not overwritten.
        final local = await journal.scan(own);
        final target = mergeCollections(
          _stampOver(local, merged, (name, mine, _) {
            final was = before[name]?[mine.id];
            return was == null || !_sameStamp(was, mine);
          }),
          merged,
          nowMs,
        );
        final upserts = <LocalSyncStore, Map<String, Map<String, Object?>>>{};
        final deletes = <LocalSyncStore, Set<String>>{};
        for (final store in own) {
          final mine = local[store.collection] ?? const <String, SyncRecord>{};
          for (final r in (target[store.collection] ?? const <String, SyncRecord>{}).values) {
            final old = mine[r.id];
            if (r.isDeleted) {
              if (old != null && !old.isDeleted) deletes.putIfAbsent(store, () => {}).add(r.id);
            } else if (old == null || old.isDeleted || _differs(old, r)) {
              upserts.putIfAbsent(store, () => {})[r.id] = r.data;
            }
          }
        }
        for (final store in own) {
          if (upserts[store] case final rows?) await store.apply(rows, const {});
        }
        for (final store in own.reversed) {
          if (deletes[store] case final ids?) await store.apply(const {}, ids);
        }
        final revived = await _record(own, target, merged, nowMs);
        return (changed: upserts.isNotEmpty || deletes.isNotEmpty, revived: revived);
      });

  static bool _differs(SyncRecord local, SyncRecord target) =>
      local.data.entries.any((e) => !jsonEquals(e.value, target.data[e.key])) ||
      ((local.updatedAt != target.updatedAt || local.deviceId != target.deviceId) &&
          !jsonEquals(local.data, target.data));

  /// Writes the stamps of [target] into the journal, matching what was actually stored. [theirs] is
  /// what the account now holds.
  Future<bool> _record(List<LocalSyncStore> own, SyncCollections target, SyncCollections theirs, int nowMs) async {
    var revived = false;
    for (final store in own) {
      final rows = await store.readAll();
      final name = store.collection;
      final known = await journal.entries(name);
      final records = target[name] ?? const <String, SyncRecord>{};
      for (final r in records.values) {
        final row = rows[r.id];
        final base = theirs[name]?[r.id];
        if (!r.isDeleted) {
          if (row == null) {
            // Not stored (its parent is missing): no entry, or it would look deleted here.
            if (known.containsKey(r.id)) await journal.remove(name, r.id);
          } else {
            await journal.put(name, r.id,
                hash: SyncJournal.hashOf(store.hashedData(row)), updatedAt: r.updatedAt, device: r.deviceId, base: base);
          }
        } else if (row == null) {
          await journal.put(name, r.id,
              hash: '', updatedAt: r.updatedAt, deletedAt: r.deletedAt, device: r.deviceId, base: base);
        } else if (store.tracksDelete(r.id)) {
          final at = nowMs > r.updatedAt ? nowMs : r.updatedAt + 1;
          await journal.put(name, r.id, hash: SyncJournal.hashOf(store.hashedData(row)), updatedAt: at);
          revived = true;
        }
      }
      for (final old in known.values) {
        if (old.deletedAt != null && !records.containsKey(old.syncId)) await journal.remove(name, old.syncId);
      }
    }
    return revived;
  }

  Future<Map<String, SyncEnvelope>> _readAll() async {
    final result = <String, SyncEnvelope>{};
    for (final file in files) {
      final content = (await remote.read(file)).content;
      result[file] = content == null
          ? SyncEnvelope(file: SyncEnvelope.baseName(file))
          : SyncEnvelope.decode(content, file);
    }
    return result;
  }

  static int _count(Iterable<SyncCollections> all) => [
        for (final collections in all)
          for (final records in collections.values)
            for (final r in records.values)
              if (!r.isDeleted && r.updatedAt > 0) r,
      ].length;

  /// Own records on each side (built-ins not counted), for the first sync of an account.
  Future<SyncPreview> preview() async {
    final there = await _readAll();
    return SyncPreview(
      local: _count([await scan()]),
      remote: _count([for (final e in there.values) e.collections]),
    );
  }

  /// A JSON copy of everything synced, plus where the clip files are.
  Future<void> backupLocal() async {
    final local = await scan();
    final at = now().toUtc();
    await backup(
      'sync_backups/${at.toIso8601String().replaceAll(':', '-')}.json',
      jsonEncode({
        'writtenAt': at.toIso8601String(),
        'collections': {
          for (final c in local.entries)
            c.key: {
              for (final r in c.value.values)
                if (!r.isDeleted) r.id: r.data,
            },
        },
        'clipFiles': {
          for (final c in await db.select(db.clips).get())
            if (c.filePath.isNotEmpty) c.id: c.filePath,
        },
      }),
    );
  }

  /// What [replaceLocal] would delete, to be confirmed by the user. Nothing when the account is
  /// missing a sync file or holds no records: an empty remote is never a reason to delete.
  Future<ReplacePreview> previewReplace() async {
    final contents = <String, String?>{for (final f in files) f: (await remote.read(f)).content};
    await _adoptClock();
    final there = {
      for (final MapEntry(key: file, value: content) in contents.entries)
        file: content == null
            ? SyncEnvelope(file: SyncEnvelope.baseName(file))
            : SyncEnvelope.decode(content, file),
    };
    final incomplete = contents.values.any((c) => c == null) ||
        _count([for (final e in there.values) e.collections]) == 0;
    if (incomplete) return const ReplacePreview(remoteIncomplete: true);
    final local = await scan();
    return ReplacePreview(deletions: {
      for (final store in stores)
        for (final r in (local[store.collection] ?? const <String, SyncRecord>{}).values)
          if (!r.isDeleted && store.tracksDelete(r.id))
            if (there[store.file]!.collections[store.collection]?[r.id] case final other
                when other == null ? r.updatedAt > 0 : other.isDeleted)
              '${store.collection}/${r.id}',
    });
  }

  /// Makes this device hold what the account holds, after saving a copy. Of what is here only the
  /// records [confirmed] by the user are deleted (see [previewReplace]). Video files stay on disk.
  Future<void> replaceLocal({Set<String> confirmed = const {}}) async {
    final plan = await previewReplace();
    final there = await _readAll();
    await backupLocal();
    final nowMs = _nowMs;
    Map<String, SyncRecord> theirsOf(LocalSyncStore s) => there[s.file]!.collections[s.collection] ?? const {};
    await _atomically(() async {
      await scan();
      await journal.clear();
      final upserts = <LocalSyncStore, Map<String, Map<String, Object?>>>{};
      final deletes = <LocalSyncStore, Set<String>>{};
      for (final store in stores) {
        for (final r in theirsOf(store).values) {
          if (!r.isDeleted) upserts.putIfAbsent(store, () => {})[r.id] = r.data;
        }
        final prefix = '${store.collection}/';
        for (final key in plan.deletions.intersection(confirmed)) {
          if (key.startsWith(prefix)) deletes.putIfAbsent(store, () => {}).add(key.substring(prefix.length));
        }
      }
      for (final store in stores.reversed) {
        if (deletes[store] case final ids?) await store.apply(const {}, ids);
      }
      for (final store in stores) {
        if (upserts[store] case final rows?) await store.apply(rows, const {});
      }
      final oldest = nowMs - SyncMerger.tombstoneRetention.inMilliseconds;
      for (final store in stores) {
        final theirs = theirsOf(store);
        final rows = await store.readAll();
        for (final MapEntry(key: id, value: row) in rows.entries) {
          final other = theirs[id];
          // A row that stays although the account deleted it (not confirmed) is stamped above that
          // deletion, or the next pass would remove it anyway.
          final kept = other != null && other.isDeleted;
          await journal.put(store.collection, id,
              hash: SyncJournal.hashOf(store.hashedData(row)),
              updatedAt: other == null
                  ? store.baselineStamp(id, row)
                  : kept
                      ? other.updatedAt + 1
                      : other.updatedAt,
              device: kept ? null : other?.deviceId,
              base: other);
        }
        for (final r in theirs.values) {
          if (r.isDeleted && !rows.containsKey(r.id) && r.deletedAt! > oldest) {
            await journal.put(store.collection, r.id,
                hash: '', updatedAt: r.updatedAt, deletedAt: r.deletedAt, device: r.deviceId, base: r);
          }
        }
      }
    });
  }

  /// Brings back everything in a copy made by [backupLocal]: deleted records return and changed
  /// ones recover their values. Nothing is deleted, and the next sync sends it all to the account.
  Future<void> restoreBackup(String content) async {
    final json = jsonDecode(content) as Map<String, dynamic>;
    final collections = json['collections'] as Map<String, dynamic>;
    final clipFiles = json['clipFiles'] as Map<String, dynamic>? ?? const {};
    await _atomically(() async {
      await scan();
      for (final store in stores) {
        final saved = collections[store.collection] as Map<String, dynamic>?;
        if (saved == null || saved.isEmpty) continue;
        await store.apply({
          for (final e in saved.entries) e.key: (e.value as Map<String, dynamic>),
        }, const {});
      }
      for (final MapEntry(key: id, value: path) in clipFiles.entries) {
        final restored = await (db.update(db.clips)..where((c) => c.id.equals(id) & c.filePath.equals('')))
            .write(ClipsCompanion(filePath: Value(path as String)));
        if (restored > 0) {
          await (db.delete(db.mediaAssets)..where((m) => m.clipId.equals(id) & m.driveFileId.isNull())).go();
        }
      }
      await scan();
    });
  }

  /// Folds duplicated default clubs; true when something changed and should be uploaded.
  Future<bool> consolidateClubs() => db.consolidateDefaultClubs();
}
