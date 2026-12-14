import '../domain/sync_store.dart';

/// A [SyncStore] plus what the journal and the engine need to know about its rows.
abstract class LocalSyncStore extends SyncStore {
  /// Stamp of a row that already existed when the journal started. Old on purpose, so data already
  /// in the cloud wins over it; 0 for built-in rows.
  int baselineStamp(String id, Map<String, Object?> data) => 1;

  /// Whether a row that disappears was deleted by the user (and must disappear elsewhere).
  bool tracksDelete(String id) => true;

  /// False when the storage behind the rows is missing: nothing is then taken as deleted.
  Future<bool> get available async => true;

  /// The part of a row that tells whether it changed.
  Map<String, Object?> hashedData(Map<String, Object?> data) => data;

  /// Preference keys [apply] writes, restored if a sync fails halfway.
  Set<String> get preferenceKeys => const {};

  @override
  Stream<void> get changes => const Stream.empty();
}
