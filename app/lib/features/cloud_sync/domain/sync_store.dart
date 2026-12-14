/// Local side of one synced collection. Each feature's data implements it.
abstract class SyncStore {
  /// Collection name inside [file], e.g. `teams`.
  String get collection;

  /// Sync file it belongs to, e.g. `profile_and_teams.json`.
  String get file;

  /// Current rows by sync id.
  Future<Map<String, Map<String, Object?>>> readAll();

  Future<void> apply(Map<String, Map<String, Object?>> upserts, Set<String> deletes);

  /// Emits whenever the local rows change.
  Stream<void> get changes;
}
