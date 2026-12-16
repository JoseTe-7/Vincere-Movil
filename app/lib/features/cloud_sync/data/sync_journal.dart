import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../library/data/library_database.dart';
import '../domain/sync_json.dart';
import '../domain/sync_record.dart';
import 'local_sync_store.dart';

/// Side journal of the synced rows ([SyncEntries]): when each one last changed or was deleted, and
/// by which device. It is filled by comparing content hashes, also while signed out.
class SyncJournal {
  SyncJournal({required this.db, required this.prefs, required this.deviceId, required this.now});

  /// Collections whose existing rows were already registered.
  static const baselinedKey = 'cloudSync.baselined';

  /// Server time minus this device's clock, as last measured.
  static const clockOffsetKey = 'cloudSync.clockOffsetMs';

  /// Smaller differences are noise: the server's `Date` header has a resolution of one second.
  static const clockToleranceMs = 2000;

  final LibraryDatabase db;
  final SharedPreferences prefs;
  final String deviceId;
  final DateTime Function() now;

  int get clockOffsetMs => prefs.getInt(clockOffsetKey) ?? 0;

  /// Now, on the server's clock as far as known.
  int nowMs() => now().millisecondsSinceEpoch + clockOffsetMs;

  /// True when the entry changed here since the last sync.
  static bool isUnsynced(SyncEntryRow e) =>
      e.baseUpdatedAt == null || e.baseUpdatedAt != e.updatedAt || e.baseDeviceId != e.deviceId;

  /// Takes a newly [measured] server offset, moving the changes not synced yet (made offline with
  /// the old one) onto the server's clock.
  Future<void> adoptClockOffset(int measured) async {
    final next = measured.abs() < clockToleranceMs ? 0 : measured;
    final delta = next - clockOffsetMs;
    if (delta.abs() < clockToleranceMs) return;
    await db.transaction(() async {
      for (final e in await db.select(db.syncEntries).get()) {
        // 0 and 1 are the deliberately old stamps of rows that were already there.
        if (!isUnsynced(e) || e.updatedAt <= 1) continue;
        final base = e.baseUpdatedAt;
        var at = e.updatedAt + delta;
        if (base != null && at <= base) at = base + 1;
        await (db.update(db.syncEntries)
              ..where((t) => t.collection.equals(e.collection) & t.syncId.equals(e.syncId)))
            .write(SyncEntriesCompanion(
          updatedAt: Value(at),
          deletedAt: e.deletedAt == null ? const Value.absent() : Value(at),
        ));
      }
    });
    await prefs.setInt(clockOffsetKey, next);
  }

  static String hashOf(Map<String, Object?> data) => sha256.convert(utf8.encode(canonicalJson(data))).toString();

  Future<Map<String, SyncEntryRow>> entries(String collection) async => {
        for (final e in await (db.select(db.syncEntries)..where((t) => t.collection.equals(collection))).get())
          e.syncId: e,
      };

  /// [base] is the stamp of the version the account holds; left as it was when null.
  Future<void> put(String collection, String id,
          {required String hash, required int updatedAt, int? deletedAt, String? device, SyncRecord? base}) =>
      db.into(db.syncEntries).insertOnConflictUpdate(SyncEntriesCompanion.insert(
            collection: collection,
            syncId: id,
            contentHash: hash,
            updatedAt: updatedAt,
            // Written even when null: a row that comes back must stop being a tombstone.
            deletedAt: Value(deletedAt),
            deviceId: device ?? deviceId,
            baseUpdatedAt: base == null ? const Value.absent() : Value(base.updatedAt),
            baseDeviceId: base == null ? const Value.absent() : Value(base.deviceId),
          ));

  Future<void> remove(String collection, String id) =>
      (db.delete(db.syncEntries)..where((t) => t.collection.equals(collection) & t.syncId.equals(id))).go();

  Future<void> clear() => db.delete(db.syncEntries).go();

  /// Forgets what the account held: needed before syncing with another one.
  Future<void> clearBases() => db.update(db.syncEntries).write(
      const SyncEntriesCompanion(baseUpdatedAt: Value(null), baseDeviceId: Value(null)));

  /// Forgets deletions, so they are not carried to another account.
  Future<void> clearTombstones() => (db.delete(db.syncEntries)..where((t) => t.deletedAt.isNotNull())).go();

  /// Brings the journal up to date and returns the local records of each collection, tombstones
  /// included.
  Future<Map<String, Map<String, SyncRecord>>> scan(List<LocalSyncStore> stores) async {
    final result = <String, Map<String, SyncRecord>>{};
    final baselined = {...?prefs.getStringList(baselinedKey)};
    final fresh = <String>{};
    await db.transaction(() async {
      final stamp = nowMs();
      for (final store in stores) {
        final name = store.collection;
        final available = await store.available;
        final rows = await store.readAll();
        final known = await entries(name);
        final records = <String, SyncRecord>{};
        for (final MapEntry(key: id, value: data) in rows.entries) {
          final hash = hashOf(store.hashedData(data));
          final old = known[id];
          var updatedAt = old?.updatedAt ?? 0;
          var device = old?.deviceId ?? deviceId;
          if (old == null || old.deletedAt != null || old.contentHash != hash) {
            // Seeded rows (fixed `seed…` ids) and built-ins are old whenever they appear: a fresh
            // install must not win over what the user changed elsewhere.
            final initial = old == null &&
                (!baselined.contains(name) || id.startsWith('seed') || store.baselineStamp(id, data) == 0);
            updatedAt = initial ? store.baselineStamp(id, data) : stamp;
            // Never older than what it replaces, even if the clock went back.
            if (old != null && updatedAt <= old.updatedAt) updatedAt = old.updatedAt + 1;
            device = deviceId;
            await put(name, id, hash: hash, updatedAt: updatedAt);
          }
          records[id] = SyncRecord(id: id, deviceId: device, updatedAt: updatedAt, data: data);
        }
        for (final old in known.values) {
          final id = old.syncId;
          if (rows.containsKey(id)) continue;
          if (old.deletedAt != null) {
            records[id] = SyncRecord(id: id, deviceId: old.deviceId, updatedAt: old.updatedAt, deletedAt: old.deletedAt);
          } else if (available && store.tracksDelete(id)) {
            final at = stamp > old.updatedAt ? stamp : old.updatedAt + 1;
            await put(name, id, hash: '', updatedAt: at, deletedAt: at);
            records[id] = SyncRecord(id: id, deviceId: deviceId, updatedAt: at, deletedAt: at);
          }
        }
        result[name] = records;
        fresh.add(name);
      }
    });
    if (!baselined.containsAll(fresh)) await prefs.setStringList(baselinedKey, [...baselined, ...fresh]);
    return result;
  }
}
