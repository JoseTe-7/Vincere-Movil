import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../app/ui_kit.dart';
import '../../../core/widgets/text_input_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../../club/club_providers.dart';
import '../../library/library_providers.dart';
import '../../profile/drive_folder_picker.dart';
import '../../profile/drive_provider.dart';
import '../club_public_providers.dart';
import '../data/drive_public_storage.dart';
import '../domain/club_publish_repository.dart';
import 'public_errors.dart';

/// Links this device to the club's shared Drive folder (the public library).
///
/// Administrators can pick or create the folder; every coach can link it by pasting the folder link
/// or code the administrator gives them. The code is just the Drive folder id.
class ClubPublicFolderCard extends ConsumerStatefulWidget {
  const ClubPublicFolderCard({super.key});

  @override
  ConsumerState<ClubPublicFolderCard> createState() => _ClubPublicFolderCardState();
}

class _ClubPublicFolderCardState extends ConsumerState<ClubPublicFolderCard> {
  bool _busy = false;
  ({int done, int total})? _preparing;
  String? _prepareResult;

  /// Creates `Equipos/<team>`, Compartido_Club and Recursos_y_Metodologia (safe to repeat).
  Future<void> _prepare() async {
    final l10n = AppLocalizations.of(context);
    final layout = ref.read(clubFolderLayoutProvider);
    if (layout == null) return;
    setState(() {
      _busy = true;
      _prepareResult = null;
    });
    String text;
    try {
      final teams = await ref.read(libraryDatabaseProvider).allTeams();
      if (mounted) setState(() => _preparing = (done: 0, total: teams.length));
      final result = await layout.prepareStructure(teams, onProgress: (done, total) {
        if (mounted) setState(() => _preparing = (done: done, total: total));
      });
      final error = result.error;
      text = error == null && result.failed.isEmpty
          ? l10n.clubLayoutPrepareDone(result.prepared)
          : l10n.clubLayoutPreparePartial(
              result.prepared,
              result.failed.join(', '),
              clubPublicErrorMessage(l10n, error ?? const ClubPublicException(ClubPublicErrorKind.unknown)),
            );
      HapticFeedback.lightImpact();
    } catch (error) {
      text = clubPublicErrorMessage(l10n, mapDriveError(error));
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _preparing = null;
        _prepareResult = text;
      });
    }
  }

  Future<void> _run(Future<String?> Function() op) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final done = await op();
      if (done != null) {
        HapticFeedback.lightImpact();
        messenger.showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (error) {
      final mapped = mapDriveError(error);
      messenger.showSnackBar(SnackBar(
        content: Text(mapped.detail == 'invalid-folder-link'
            ? l10n.clubPublicFolderInvalid
            : clubPublicErrorMessage(l10n, mapped)),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose(String clubId) => _run(() async {
        final l10n = AppLocalizations.of(context);
        final drive = ref.read(googleDriveServiceProvider);
        if (await drive.restoreAccount() == null) return l10n.clubPublicFolderConnectFirst;
        if (!mounted) return null;
        final folder = await showDriveFolderPicker(context, drive, title: l10n.clubPublicFolderPickerTitle);
        final id = folder?.id;
        if (id == null) return null;
        final linked = await ref.read(publicFolderServiceProvider).linkExisting(clubId, id, knownName: folder!.name);
        return l10n.clubPublicFolderLinkedSnack(linked.name);
      });

  Future<void> _create(String clubId, String clubName) => _run(() async {
        final l10n = AppLocalizations.of(context);
        final folder = await ref
            .read(publicFolderServiceProvider)
            .createAndLink(clubId, l10n.clubPublicFolderDefaultName(clubName.trim().isEmpty ? 'VincereHandball' : clubName.trim()));
        return l10n.clubPublicFolderLinkedSnack(folder.name);
      });

  Future<void> _paste(String clubId) async {
    final l10n = AppLocalizations.of(context);
    final input = await showTextInputDialog(
      context: context,
      title: l10n.clubPublicFolderPaste,
      label: l10n.clubPublicFolderPasteLabel,
      initialValue: '',
      cancelLabel: MaterialLocalizations.of(context).cancelButtonLabel,
      confirmLabel: l10n.clubPublicFolderLinkAction,
    );
    if (input == null || input.trim().isEmpty || !mounted) return;
    await _run(() async {
      final folder = await ref.read(publicFolderServiceProvider).linkFromInput(clubId, input);
      return l10n.clubPublicFolderLinkedSnack(folder.name);
    });
  }

  Future<void> _unlink(String clubId) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDialog(
      context,
      title: l10n.clubPublicFolderUnlink,
      message: l10n.clubPublicFolderUnlinkConfirm,
      confirmLabel: l10n.clubPublicFolderUnlink,
      danger: true,
    );
    if (!ok || !mounted) return;
    await _run(() async {
      await ref.read(publicFolderServiceProvider).unlink(clubId);
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final club = ref.watch(clubProvider).value;
    final link = ref.watch(publicFolderLinkProvider);
    final last = ref.watch(publicRefreshProvider.select((s) => s.last));
    final noAccess = [for (final n in last?.noAccess ?? const <String>[]) if (n.isNotEmpty) n];
    final isAdmin = ref.watch(clubScopeProvider.select((s) => s.isClubAdmin));
    if (club == null) return const SizedBox.shrink();

    return Column(
      key: const ValueKey('club-public-folder-card'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(link == null ? Icons.folder_off_outlined : Icons.folder_shared_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l10n.clubPublicFolderTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  Text(
                    link == null ? l10n.clubPublicFolderNotLinked : l10n.clubPublicFolderLinked(link.folderName ?? link.folderId),
                    key: const ValueKey('club-public-folder-status'),
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  if (link != null && last != null && last.folders > 0)
                    Text(
                      '${l10n.clubIndexSummary(last.indexed, last.folders)}${last.truncated ? ' · ${l10n.clubIndexTruncated}' : ''}',
                      key: const ValueKey('club-public-folder-index'),
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                ]),
              ),
            ]),
            if (link != null) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Text(
                    '${l10n.clubPublicFolderCode}: ${link.folderId}',
                    key: const ValueKey('club-public-folder-code'),
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  key: const ValueKey('club-public-folder-copy'),
                  tooltip: l10n.clubPublicFolderCopy,
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: link.folderId));
                    HapticFeedback.selectionClick();
                    messenger.showSnackBar(SnackBar(content: Text(l10n.clubPublicFolderCopied)));
                  },
                ),
              ]),
            ],
            const SizedBox(height: 8),
            Text(l10n.clubPublicFolderHowTo, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            const SizedBox(height: 4),
            Text(l10n.clubPublicPermissionsNote, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            if (link != null && isAdmin) ...[
              const SizedBox(height: 4),
              Text(l10n.clubLayoutPermissionsNote, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ],
            if (link != null && noAccess.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l10n.clubLayoutNoAccessWarning(noAccess.join(', ')),
                key: const ValueKey('club-public-folder-no-access'),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.tertiary),
              ),
            ],
            const SizedBox(height: 12),
            if (_busy)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_preparing case final p?) ...[
                    Text(l10n.clubLayoutPreparing(p.done, p.total), style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                  ],
                  LinearProgressIndicator(value: switch (_preparing) { final p? when p.total > 0 => p.done / p.total, _ => null }),
                ]),
              ),
            if (_prepareResult case final text?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(text, key: const ValueKey('club-public-folder-prepare-result'), style: theme.textTheme.bodyMedium),
                ),
              ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (isAdmin) ...[
                FilledButton.tonalIcon(
                  key: const ValueKey('club-public-folder-choose'),
                  onPressed: _busy ? null : () => _choose(club.id),
                  icon: const Icon(Icons.folder_open_outlined),
                  label: Text(l10n.clubPublicFolderChoose),
                ),
                FilledButton.tonalIcon(
                  key: const ValueKey('club-public-folder-create'),
                  onPressed: _busy ? null : () => _create(club.id, club.name),
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: Text(l10n.clubPublicFolderCreate),
                ),
              ],
              if (isAdmin && link != null)
                FilledButton.tonalIcon(
                  key: const ValueKey('club-public-folder-prepare'),
                  onPressed: _busy ? null : _prepare,
                  icon: const Icon(Icons.account_tree_outlined),
                  label: Text(l10n.clubLayoutPrepare),
                ),
              FilledButton.tonalIcon(
                key: const ValueKey('club-public-folder-paste'),
                onPressed: _busy ? null : () => _paste(club.id),
                icon: const Icon(Icons.link_rounded),
                label: Text(l10n.clubPublicFolderPaste),
              ),
              if (link != null)
                TextButton.icon(
                  key: const ValueKey('club-public-folder-unlink'),
                  onPressed: _busy ? null : () => _unlink(club.id),
                  icon: const Icon(Icons.link_off_rounded),
                  label: Text(l10n.clubPublicFolderUnlink),
                  style: TextButton.styleFrom(foregroundColor: VincerePalette.of(context).danger),
                ),
            ]),
          ]),
        ),
        ),
        const FlatDivider(),
      ],
    );
  }
}

/// Opens the folder card as a sheet (coaches who are not administrators reach it from the library).
Future<void> showClubPublicFolderSheet(BuildContext context) => showAppSheet<void>(
      context,
      builder: (_) => const Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ClubPublicFolderCard(),
      ),
    );

