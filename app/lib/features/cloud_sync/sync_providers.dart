import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/build_flavor.dart';
import 'domain/sync_status.dart';
import 'drive_sync_controller.dart';

export 'domain/sync_status.dart';

/// The sync state and its actions. This base does nothing: it is what the LAN Viewer gets, so the
/// engine is left out of that bundle.
class SyncController extends Notifier<SyncStatus> {
  @override
  SyncStatus build() => const SyncStatus();

  /// Forces a sync pass now.
  Future<void> syncNow() async {}

  /// What [AccountSwitch.replaceLocal] would delete; null when it could not be worked out.
  Future<ReplacePreview?> previewReplace() async => null;

  /// Answers [SyncPhase.accountMismatch]. [AccountSwitch.replaceLocal] only deletes what [confirmed]
  /// (from [previewReplace]) lists.
  Future<void> resolveAccount(AccountSwitch choice, {ReplacePreview? confirmed}) async {}

  /// When the last safety copy was made; null when there is none.
  DateTime? get lastBackupAt => null;

  /// Brings back the last safety copy; false when there is none or it could not be read.
  Future<bool> restoreLastBackup() async => false;

  /// Answers [SyncStatus.preview].
  Future<void> confirmFirstSync() async {}
}

final syncStatusProvider =
    NotifierProvider<SyncController, SyncStatus>(() => kIsLanViewer ? SyncController() : DriveSyncController());

class SyncRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Bumped after a sync changed local data: screens that keep their own copy must read again.
final syncAppliedProvider = NotifierProvider<SyncRevision, int>(SyncRevision.new);

/// Bumped by screens that write synced preferences directly, so the journal notices.
final localDataRevisionProvider = NotifierProvider<SyncRevision, int>(SyncRevision.new);
