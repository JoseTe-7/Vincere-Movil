import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../app/theme.dart';
import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../club/club_author_chip.dart';
import '../../club/club_providers.dart';
import '../../library/library_providers.dart';
import '../../teams/active_team_provider.dart';
import '../club_public_providers.dart';
import '../domain/club_publish_repository.dart';
import 'club_public_folder_card.dart';
import 'public_errors.dart';
import 'public_player_page.dart';

/// "Pública del club" tab of the library: what the staff of the club published, with filters by
/// author, team and category. It lists only the published metadata (the local cache of the shared
/// folder), never anything of the private library.
class ClubPublicView extends ConsumerStatefulWidget {
  const ClubPublicView({super.key});

  @override
  ConsumerState<ClubPublicView> createState() => _ClubPublicViewState();
}

class _ClubPublicViewState extends ConsumerState<ClubPublicView> {
  final _busy = <String>{};

  @override
  void initState() {
    super.initState();
    // Opening the tab refreshes (at most once a minute); no polling after that.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(publicRefreshProvider.notifier).refresh();
    });
  }

  Future<void> _refresh() => ref.read(publicRefreshProvider.notifier).refresh(force: true);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = ref.watch(publishedClipsProvider).value ?? const <PublishedClip>[];
    final filter = ref.watch(publicFilterProvider);
    final refresh = ref.watch(publicRefreshProvider);
    final shown = [for (final c in all) if (filter.matches(c)) c];

    final authors = ({for (final c in all) if ((c.authorName ?? '').trim().isNotEmpty) c.authorName!.trim()}.toList()..sort());
    final categories = ({for (final c in all) ?c.category}.toList()..sort());
    final teams = <String, String>{
      for (final c in all) c.teamId ?? PublicFilter.clubWide: c.teamName ?? l10n.clubPublicWholeClub,
    };
    final skipped = refresh.last?.skipped ?? 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 56,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          children: [
            _FilterButton(
              key: const ValueKey('public-filter-author'),
              label: l10n.clubPublicFilterAuthor,
              value: filter.author,
              onTap: () async {
                final r = await showAppPicker<String>(
                  context,
                  title: l10n.clubPublicFilterAuthor,
                  items: [for (final a in authors) PickerItem(value: a, label: a)],
                  selected: filter.author,
                  noneLabel: l10n.clubPublicFilterAll,
                );
                if (r != null) ref.read(publicFilterProvider.notifier).set(filter.copyWith(author: () => r.value));
              },
            ),
            const SizedBox(width: 8),
            _FilterButton(
              key: const ValueKey('public-filter-team'),
              label: l10n.clubPublicFilterTeam,
              value: filter.teamId == null ? null : teams[filter.teamId],
              onTap: () async {
                final r = await showAppPicker<String>(
                  context,
                  title: l10n.clubPublicFilterTeam,
                  items: [for (final e in teams.entries) PickerItem(value: e.key, label: e.value)],
                  selected: filter.teamId,
                  noneLabel: l10n.clubPublicFilterAll,
                );
                if (r != null) ref.read(publicFilterProvider.notifier).set(filter.copyWith(teamId: () => r.value));
              },
            ),
            const SizedBox(width: 8),
            _FilterButton(
              key: const ValueKey('public-filter-category'),
              label: l10n.clubPublicFilterCategory,
              value: filter.category,
              onTap: () async {
                final r = await showAppPicker<String>(
                  context,
                  title: l10n.clubPublicFilterCategory,
                  items: [for (final c in categories) PickerItem(value: c, label: c)],
                  selected: filter.category,
                  noneLabel: l10n.clubPublicFilterAll,
                );
                if (r != null) ref.read(publicFilterProvider.notifier).set(filter.copyWith(category: () => r.value));
              },
            ),
            const SizedBox(width: 8),
            IconButton(
              key: const ValueKey('public-folder-settings'),
              tooltip: l10n.clubPublicFolderTitle,
              icon: const Icon(Icons.folder_shared_outlined),
              onPressed: () => showClubPublicFolderSheet(context),
            ),
          ],
        ),
      ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: refresh.loading ? const LinearProgressIndicator(key: ValueKey('public-loading')) : const SizedBox(key: ValueKey('public-idle'), height: 4),
      ),
      if (refresh.error != null)
        _ErrorBanner(
          key: const ValueKey('public-error'),
          message: clubPublicErrorMessage(l10n, refresh.error!),
          onRetry: _refresh,
        )
      else if (skipped > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Text(l10n.clubPublicRefreshSkipped(skipped), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: shown.isEmpty
              ? ListView(
                  key: const ValueKey('public-empty'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(32),
                  children: [
                    const SizedBox(height: 48),
                    Icon(Icons.groups_outlined, size: 56, color: theme.colorScheme.primary),
                    const SizedBox(height: 12),
                    Text(all.isEmpty ? l10n.clubPublicEmpty : l10n.clubPublicNoMatches,
                        textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
                    if (all.isEmpty) ...[
                      const SizedBox(height: 6),
                      Text(l10n.clubPublicEmptyHint,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ],
                )
              : ListView.builder(
                  key: const ValueKey('public-list'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                  itemCount: shown.length,
                  itemBuilder: (context, i) => _PublishedTile(
                    key: ValueKey('public-clip-${shown[i].id}'),
                    clip: shown[i],
                    busy: _busy.contains(shown[i].id),
                    onTap: () => _actions(shown[i]),
                  ),
                ),
        ),
      ),
    ]);
  }

  // region Actions

  Future<void> _actions(PublishedClip clip) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(clubPublishRepositoryProvider);
    if (repo == null) return;
    final actor = ref.read(publishActorProvider);
    final action = await showActionSheet<String>(
      context,
      title: clip.title,
      items: [
        ActionSheetItem(label: l10n.clubPublicPlay, icon: Icons.play_circle_outline, value: 'play'),
        if (!clip.downloaded)
          ActionSheetItem(label: l10n.clubPublicDownload, icon: Icons.download_rounded, value: 'download')
        else
          ActionSheetItem(label: l10n.clubPublicInLibrary, icon: Icons.check_circle_outline, value: 'have'),
        if (repo.canUnpublish(clip, actor))
          ActionSheetItem(label: l10n.clubPublicUnpublish, icon: Icons.cloud_off_outlined, value: 'unpublish', destructive: true),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'play':
        await _guard(clip, () => _play(clip));
      case 'download':
        await _guard(clip, () async {
          await _import(clip);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.clubPublicDownloadDone)));
        });
      case 'unpublish':
        final ok = await showConfirmDialog(
          context,
          title: l10n.clubPublicUnpublish,
          message: l10n.clubPublicUnpublishConfirm(clip.title),
          confirmLabel: l10n.clubPublicUnpublish,
          danger: true,
          confirmKey: const ValueKey('confirm-unpublish'),
        );
        if (!ok || !mounted) return;
        await _guard(clip, () async {
          await repo.unpublish(clip.id, actor: actor);
          HapticFeedback.lightImpact();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.clubPublicUnpublished)));
        });
    }
  }

  /// Runs [op] with the tile marked busy; every failure becomes a clear message with a retry.
  Future<void> _guard(PublishedClip clip, Future<void> Function() op) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.add(clip.id));
    try {
      await op();
    } catch (error) {
      messenger.showSnackBar(SnackBar(
        content: Text(clubPublicErrorMessage(l10n, error)),
        action: SnackBarAction(label: l10n.clubPublicRetry, onPressed: () => _guard(clip, op)),
      ));
    } finally {
      if (mounted) setState(() => _busy.remove(clip.id));
    }
  }

  /// A local copy to play: the library one when imported, else a cached download.
  Future<void> _play(PublishedClip clip) async {
    final repo = ref.read(clubPublishRepositoryProvider)!;
    String? path;
    final localId = clip.localClipId;
    if (clip.downloaded && localId != null) {
      final local = await ref.read(libraryDatabaseProvider).clip(localId);
      if (local != null && await File(local.filePath).exists()) path = local.filePath;
    }
    if (path == null) {
      final cache = await _cachePath(clip);
      if (!await File(cache).exists()) await repo.download(clip.id, destinationPath: cache);
      path = cache;
    }
    final playable = path;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicPlayerPage(path: playable, title: clip.title)));
  }

  Future<String> _cachePath(PublishedClip clip) async {
    final dir = await getTemporaryDirectory();
    return p.join(dir.path, 'club_public', '${clip.id.replaceAll('/', '_')}.mp4');
  }

  Future<void> _import(PublishedClip clip) async {
    final l10n = AppLocalizations.of(context);
    final importer = ref.read(publicClipImporterProvider);
    final link = ref.read(publicFolderLinkProvider);
    if (importer == null || link == null) throw const ClubPublicException(ClubPublicErrorKind.notLinked);
    final cached = File(await _cachePath(clip));
    await importer.import(
      clip,
      sessionName: l10n.clubPublicSessionName(clip.collectionName ?? clip.teamName ?? l10n.clubPublicWholeClub),
      templateName: l10n.clubPublicTemplateName,
      clubId: link.clubId,
      teamId: _localTeam(clip),
      verifiedCopy: await cached.exists() ? cached : null,
    );
  }

  /// The team of this device's library the copy is filed under: the published team when the coach
  /// sees it, else their active team (so the copy is visible to them under the usual rules).
  String? _localTeam(PublishedClip clip) {
    final visible = ref.read(visibleTeamIdsProvider);
    final published = clip.teamId;
    if (published != null && (visible == null || visible.contains(published))) return published;
    return ref.read(activeTeamIdProvider) ?? visible?.firstOrNull;
  }

  // endregion
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({super.key, required this.label, required this.value, required this.onTap});

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = value != null;
    return ActionChip(
      label: Text(active ? '$label: $value' : label),
      avatar: Icon(active ? Icons.filter_alt : Icons.filter_alt_outlined, size: 18),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: onTap,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = VincerePalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: palette.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(kControlRadius),
      ),
      child: Row(children: [
        Icon(Icons.cloud_off_outlined, color: palette.danger),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: theme.textTheme.bodyMedium)),
        TextButton(
          key: const ValueKey('public-retry'),
          onPressed: onRetry,
          child: Text(AppLocalizations.of(context).clubPublicRetry),
        ),
      ]),
    );
  }
}

class _PublishedTile extends StatelessWidget {
  const _PublishedTile({super.key, required this.clip, required this.busy, required this.onTap});

  final PublishedClip clip;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final seconds = ((clip.durationMs ?? 0) / 1000).round();
    final author = (clip.authorName ?? '').trim();
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kControlRadius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(kChipRadius)),
              child: busy
                  ? const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(clip.downloaded ? Icons.check_circle_outline : Icons.play_arrow_rounded, color: scheme.onPrimaryContainer, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(clip.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  [
                    if (seconds > 0) l10n.viewerClipDuration(seconds),
                    DateFormat.yMMMd(l10n.localeName).format(clip.publishedAt),
                    if (clip.collectionName != null) clip.collectionName!,
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (author.isNotEmpty) ClubAuthorChip(key: ValueKey('public-author-${clip.id}'), name: author, role: clip.authorRole),
                  _Pill(icon: Icons.groups_outlined, text: l10n.clubPublicFromTeam(clip.teamName ?? l10n.clubPublicWholeClub)),
                  if (clip.category != null) _Pill(icon: Icons.sell_outlined, text: clip.category!),
                  if (clip.downloaded) _Pill(icon: Icons.download_done_rounded, text: l10n.clubPublicInLibrary),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall)),
        ]),
      ),
    );
  }
}
