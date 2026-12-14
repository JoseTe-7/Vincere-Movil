import 'sync_json.dart';
import 'sync_record.dart';

/// Pure merge by id: the greater `updatedAt` wins; on a tie the tombstone, then the greater
/// `deviceId`, then the greater canonical content (so the result never depends on the order).
///
/// Fields only the losing side has (written by a newer app version) are kept in the winner.
class SyncMerger {
  static const futureTolerance = Duration(minutes: 5);
  static const tombstoneRetention = Duration(days: 180);

  static Map<String, SyncRecord> merge(Map<String, SyncRecord> local, Map<String, SyncRecord> remote) => {
        for (final id in {...local.keys, ...remote.keys})
          id: switch ((local[id], remote[id])) {
            (final SyncRecord a, final SyncRecord b) => _pick(a, b),
            (final a, final b) => (a ?? b)!,
          },
      };

  static SyncRecord _pick(SyncRecord a, SyncRecord b) {
    final aWins = _compare(a, b) >= 0;
    final winner = aWins ? a : b;
    final loser = aWins ? b : a;
    return winner.copyWith(
      // Also into a tombstone: it then carries the last known row, to revive it (see [reviveParents]).
      data: {...loser.data, ...winner.data},
      extra: {...loser.extra, ...winner.extra},
    );
  }

  static int _compare(SyncRecord a, SyncRecord b) {
    var c = a.updatedAt.compareTo(b.updatedAt);
    if (c != 0) return c;
    c = (a.isDeleted ? 1 : 0).compareTo(b.isDeleted ? 1 : 0);
    if (c != 0) return c;
    c = a.deviceId.compareTo(b.deviceId);
    if (c != 0) return c;
    c = _compareShared(a.data, b.data);
    return c != 0 ? c : _compareShared(a.extra, b.extra);
  }

  /// Only the fields both have: filling the winner with the other's extra ones then cannot change
  /// who wins a later merge.
  static int _compareShared(Map<String, Object?> a, Map<String, Object?> b) {
    for (final k in a.keys.where(b.containsKey).toList()..sort()) {
      final c = canonicalJson(a[k]).compareTo(canonicalJson(b[k]));
      if (c != 0) return c;
    }
    return 0;
  }

  /// Cuts dates from a clock that runs ahead to [serverNowMs] plus [futureTolerance].
  static Map<String, SyncRecord> clampFuture(Map<String, SyncRecord> records, int serverNowMs) {
    final max = serverNowMs + futureTolerance.inMilliseconds;
    int cut(int v) => v > max ? max : v;
    return {
      for (final e in records.entries)
        e.key: e.value.updatedAt <= max && (e.value.deletedAt ?? 0) <= max
            ? e.value
            : e.value.copyWith(
                updatedAt: cut(e.value.updatedAt),
                deletedAt: e.value.deletedAt == null ? null : cut(e.value.deletedAt!),
              ),
    };
  }

  /// Forgets tombstones older than [tombstoneRetention].
  static Map<String, SyncRecord> dropExpired(Map<String, SyncRecord> records, int nowMs) {
    final limit = nowMs - tombstoneRetention.inMilliseconds;
    return {
      for (final e in records.entries)
        if (e.value.deletedAt == null || e.value.deletedAt! >= limit) e.key: e.value,
    };
  }
}

/// A live child keeps its parent alive: [field] of the records of [children] points at [parents].
class SyncParentRule {
  const SyncParentRule(this.children, this.field, this.parents, {this.onlyNewer = false});

  final String children;
  final String field;
  final String parents;

  /// Revive only for a child changed after the parent was deleted.
  final bool onlyNewer;
}

/// Data would be lost if a parent deleted on one device took with it children another device added
/// and the first one never saw. Such a parent comes back.
const syncParentRules = [
  SyncParentRule('coaches', 'clubId', 'clubs'),
  SyncParentRule('assignments', 'clubId', 'clubs'),
  SyncParentRule('players', 'teamId', 'teams', onlyNewer: true),
  SyncParentRule('exercises', 'teamId', 'teams', onlyNewer: true),
  SyncParentRule('tags', 'templateId', 'templates'),
  SyncParentRule('clips', 'sessionId', 'sessions'),
  SyncParentRule('linkedMoments', 'sessionId', 'analysisProjects', onlyNewer: true),
];

/// Applies [syncParentRules] to the merged collections of one file: a parent with a live child
/// turns live again, stamped now, with the data its tombstone carries.
Map<String, Map<String, SyncRecord>> reviveParents(
  Map<String, Map<String, SyncRecord>> collections, {
  required int nowMs,
  required String deviceId,
}) {
  final out = {for (final e in collections.entries) e.key: {...e.value}};
  for (final rule in syncParentRules) {
    final parents = out[rule.parents];
    if (parents == null) continue;
    for (final child in (out[rule.children] ?? const <String, SyncRecord>{}).values) {
      if (child.isDeleted) continue;
      final parent = parents[child.data[rule.field]];
      if (parent == null || !parent.isDeleted || parent.data.isEmpty) continue;
      if (rule.onlyNewer && child.updatedAt <= parent.deletedAt!) continue;
      parents[parent.id] = SyncRecord(
        id: parent.id,
        deviceId: deviceId,
        updatedAt: nowMs > parent.updatedAt ? nowMs : parent.updatedAt + 1,
        data: parent.data,
        extra: parent.extra,
      );
    }
  }
  return out;
}
