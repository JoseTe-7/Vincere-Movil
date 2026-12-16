import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/cloud_auth.dart';
import '../sync_providers.dart';

/// Sync state for the profile page and the navigation panel, and the one tap each state needs
/// (sync now, resume, review). Takes no space while sync is disabled.
class SyncStatusChip extends ConsumerWidget {
  const SyncStatusChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    if (status.phase == SyncPhase.disabled) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = VincerePalette.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final controller = ref.read(syncStatusProvider.notifier);

    final syncing = status.phase == SyncPhase.syncing;
    final review = status.phase == SyncPhase.idle && status.preview != null;
    final (icon, color) = switch (status.phase) {
      SyncPhase.offline => (Icons.cloud_off_outlined, scheme.onSurfaceVariant),
      SyncPhase.needsAuthorization => (Icons.lock_reset, palette.warn),
      SyncPhase.accountMismatch => (Icons.switch_account_outlined, palette.warn),
      SyncPhase.needsConnection => (Icons.add_link, scheme.primary),
      SyncPhase.error => (Icons.sync_problem, palette.danger),
      SyncPhase.syncing => (Icons.cloud_sync_outlined, scheme.primary),
      _ when review => (Icons.cloud_sync_outlined, scheme.primary),
      _ => (Icons.cloud_done_outlined, status.lastSyncAt == null ? scheme.onSurfaceVariant : palette.success),
    };
    final (title, detail) = switch (status.phase) {
      SyncPhase.syncing => (l.cloudSyncSyncing, null),
      SyncPhase.offline => (l.cloudSyncOffline, l.cloudSyncOfflineHint),
      SyncPhase.needsAuthorization => (l.cloudSyncResume, l.cloudSyncResumeHint),
      SyncPhase.accountMismatch => (l.cloudSyncAccountTitle, l.cloudSyncAccountHint),
      SyncPhase.needsConnection => (l.cloudSyncConnect, l.cloudSyncConnectHint),
      SyncPhase.error => (
          l.cloudSyncError,
          switch (status.errorCode) {
            'driveFull' => l.cloudSyncErrorDriveFull,
            'throttled' => l.cloudSyncErrorThrottled,
            'updateApp' => l.cloudSyncErrorUpdateApp,
            'corrupt' => l.cloudSyncErrorCorrupt,
            _ => l.cloudSyncErrorRetry,
          },
        ),
      _ when review => (l.cloudSyncFirstTitle, l.cloudSyncFirstHint(status.preview!.local, status.preview!.remote)),
      _ => (
          status.lastSyncAt == null ? l.cloudSyncReady : l.cloudSyncSynced,
          status.pending > 0
              ? l.cloudSyncPending(status.pending)
              : status.lastSyncAt == null
                  ? null
                  : l.cloudSyncLast(_when(context, status.lastSyncAt!)),
        ),
    };

    // Started straight from the tap: browsers only open Google's window for a user gesture.
    Future<void> resume() async {
      final messenger = ScaffoldMessenger.maybeOf(context);
      try {
        await ref.read(cloudAuthProvider).authorize(DriveAccess.appFiles);
        await controller.syncNow();
      } catch (e) {
        debugPrint('Could not resume sync: $e');
        messenger?.showSnackBar(SnackBar(content: Text(l.cloudSyncResumeFailed)));
      }
    }

    final VoidCallback? onTap = switch (status.phase) {
      SyncPhase.syncing => null,
      SyncPhase.needsAuthorization || SyncPhase.needsConnection => () => unawaited(resume()),
      SyncPhase.accountMismatch => () => unawaited(_askAccount(context, controller)),
      _ when review => () => unawaited(_askFirstSync(context, controller, status.preview!)),
      _ => () => unawaited(controller.syncNow()),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Material(
        key: const ValueKey('sync-status'),
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: onTap != null,
          hint: status.phase == SyncPhase.idle && !review ? l.cloudSyncNow : null,
          liveRegion: true,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  SizedBox.square(
                    dimension: 20,
                    child: AnimatedSwitcher(
                      duration: still ? Duration.zero : const Duration(milliseconds: 200),
                      child: syncing && !still
                          ? CircularProgressIndicator(key: const ValueKey('spin'), strokeWidth: 2, color: color)
                          : Icon(icon, key: ValueKey(icon), size: 20, color: color),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurface)),
                        if (detail != null)
                          Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _when(BuildContext context, DateTime at) {
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final today = at.year == now.year && at.month == now.month && at.day == now.day;
    return (today ? DateFormat.Hm(locale) : DateFormat.MMMd(locale).add_Hm()).format(at);
  }

  static Future<void> _askAccount(BuildContext context, SyncController controller) async {
    final l = AppLocalizations.of(context);
    final choice = await showDialog<AccountSwitch>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l.cloudSyncAccountTitle),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.cloudSyncAccountBody),
            const SizedBox(height: AppTheme.space16),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, AccountSwitch.uploadLocal),
              child: Text(l.cloudSyncAccountUpload, textAlign: TextAlign.center),
            ),
            const SizedBox(height: AppTheme.space8),
            OutlinedButton(
              onPressed: () => Navigator.pop(dialog, AccountSwitch.replaceLocal),
              child: Text(l.cloudSyncAccountReplace, textAlign: TextAlign.center),
            ),
            const SizedBox(height: AppTheme.space8),
            TextButton(
              onPressed: () => Navigator.pop(dialog, AccountSwitch.cancel),
              child: Text(l.cloudSyncAccountCancel, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    if (choice != AccountSwitch.replaceLocal) return controller.resolveAccount(choice);
    // Replacing deletes data here: show what goes before doing it.
    final preview = await controller.previewReplace();
    if (preview == null || !context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l.cloudSyncReplaceTitle),
        content: Text(
          preview.remoteIncomplete
              ? l.cloudSyncReplaceIncomplete
              : preview.deletions.isEmpty
                  ? l.cloudSyncReplaceNothing
                  : l.cloudSyncReplaceBody(preview.sessions, preview.clips, preview.teams, preview.others),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l.cloudSyncFirstLater)),
          FilledButton(
            key: const ValueKey('sync-replace-confirm'),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.cloudSyncReplaceConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.resolveAccount(choice, confirmed: preview);
  }

  static Future<void> _askFirstSync(BuildContext context, SyncController controller, SyncPreview preview) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l.cloudSyncFirstTitle),
        content: Text(l.cloudSyncFirstBody(preview.local, preview.remote)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l.cloudSyncFirstLater)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(l.cloudSyncFirstConfirm)),
        ],
      ),
    );
    if (confirmed == true) await controller.confirmFirstSync();
  }
}
