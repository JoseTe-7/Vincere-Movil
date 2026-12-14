import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../sync_providers.dart';

/// "Restore the last copy" for the profile page. Takes no space while there is no copy.
class SyncBackupTile extends ConsumerWidget {
  const SyncBackupTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Copies are made by sync passes: rebuild as its state changes.
    ref.watch(syncStatusProvider);
    final controller = ref.read(syncStatusProvider.notifier);
    final at = controller.lastBackupAt;
    if (at == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final when = DateFormat.yMMMd(Localizations.localeOf(context).toString()).add_Hm().format(at);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: OutlinedButton.icon(
        key: const ValueKey('sync-restore'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusCard)),
        ),
        onPressed: () => _restore(context, controller, when),
        icon: const Icon(Icons.restore),
        label: Text(l.cloudSyncRestore(when), textAlign: TextAlign.center),
      ),
    );
  }

  static Future<void> _restore(BuildContext context, SyncController controller, String when) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l.cloudSyncRestoreTitle),
        content: Text(l.cloudSyncRestoreBody(when)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l.cloudSyncFirstLater)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(l.cloudSyncRestoreConfirm)),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await controller.restoreLastBackup();
    messenger?.showSnackBar(SnackBar(content: Text(ok ? l.cloudSyncRestoreDone : l.cloudSyncRestoreFailed)));
  }
}
