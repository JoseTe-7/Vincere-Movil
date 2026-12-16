/// [needsConnection]: this install had Drive connected but its account could not be restored
/// without showing Google's screens.
enum SyncPhase { disabled, idle, syncing, offline, needsAuthorization, needsConnection, accountMismatch, error }

/// What to do when another account signs in on a device that already synced.
enum AccountSwitch { uploadLocal, replaceLocal, cancel }

/// Counts shown before the first sync of an account when both sides already hold data.
class SyncPreview {
  const SyncPreview({required this.local, required this.remote});

  final int local;
  final int remote;
}

/// What replacing the local data with the account's would delete.
class ReplacePreview {
  const ReplacePreview({this.deletions = const {}, this.remoteIncomplete = false});

  /// `collection/id` of each record that would go.
  final Set<String> deletions;

  /// The account is empty or lacks a sync file, so nothing is deleted.
  final bool remoteIncomplete;

  int countOf(String collection) => deletions.where((k) => k.startsWith('$collection/')).length;

  int get sessions => countOf('sessions');
  int get clips => countOf('clips');
  int get teams => countOf('teams');

  /// Everything else (players, exercises, tags, dossiers...).
  int get others => deletions.length - sessions - clips - teams;
}

class SyncStatus {
  const SyncStatus({this.phase = SyncPhase.disabled, this.lastSyncAt, this.pending = 0, this.errorCode, this.preview});

  final SyncPhase phase;
  final DateTime? lastSyncAt;
  final int pending;

  /// `driveFull`, `throttled`, `corrupt`, `updateApp`, `conflict` or `failed`.
  final String? errorCode;

  /// Non-null while the first sync waits for the user's confirmation.
  final SyncPreview? preview;

  @override
  bool operator ==(Object other) =>
      other is SyncStatus &&
      other.phase == phase &&
      other.lastSyncAt == lastSyncAt &&
      other.pending == pending &&
      other.errorCode == errorCode &&
      other.preview == preview;

  @override
  int get hashCode => Object.hash(phase, lastSyncAt, pending, errorCode, preview);
}
