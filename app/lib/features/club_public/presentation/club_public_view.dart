import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../club/club_providers.dart';
import '../../teams/active_team_provider.dart';
import '../club_public_providers.dart';
import '../domain/club_publish_repository.dart';
import '../domain/club_tree.dart';
import 'club_public_folder_card.dart';
import 'club_tree_widgets.dart';
import 'public_errors.dart';
import 'public_player_page.dart';

/// "Pública del club" tab of the library: what the staff of the club published, as a tree you
/// walk through: Club -> team -> session/collection (or "loose clips") -> clips.
///
/// Navigation state lives in [publicNavProvider] and is shown with a breadcrumb, a back button
/// and the system back gesture. When the user filters (author / team / category) or searches, the
/// tree is replaced by ONE flat list of the matching clips at any depth: it is the fastest way to
/// reach a clip and reads clearly ("Results"); clearing the filters returns to where they were.
///
/// Only published metadata and cached thumbnails are shown; nothing is downloaded by browsing or
/// playing. Saving to the library is always an explicit, confirmed action (per clip or group).
class ClubPublicView extends ConsumerStatefulWidget {
  const ClubPublicView({super.key});

  @override
  ConsumerState<ClubPublicView> createState() => _ClubPublicViewState();
}

class _ClubPublicViewState extends ConsumerState<ClubPublicView> {
  final _busy = <String>{};
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Opening the tab refreshes (at most once a minute); no polling after that.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(publicRefreshProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(publicRefreshProvider.notifier).refresh(force: true);

  void _clearFilters() {
    _searchController.clear();
    setState(() => _query = '');
    ref.read(publicFilterProvider.notifier).set(PublicFilter.none);
  }

  void _go(PublicNav nav) => ref.read(publicNavProvider.notifier).set(nav);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final clipsAsync = ref.watch(publishedClipsProvider);
    final all = clipsAsync.value ?? const <PublishedClip>[];
    final filter = ref.watch(publicFilterProvider);
    final refresh = ref.watch(publicRefreshProvider);
    final nav = ref.watch(publicNavProvider);
    final link = ref.watch(publicFolderLinkProvider);
    final offline = refresh.error?.kind == ClubPublicErrorKind.offline;

    final flat = !filter.isEmpty || _query.trim().isNotEmpty;
    final tree = buildClubTree(all, wholeClubName: l10n.clubPublicWholeClub, clubWideKey: PublicFilter.clubWide);
    // A stale path (its team/group was removed meanwhile) falls back to the closest valid level.
    final team = tree.where((t) => t.key == nav.teamKey).firstOrNull;
    final group = team?.groups.where((g) => g.key == nav.groupKey).firstOrNull;
    final depth = flat ? 0 : (group != null ? 2 : (team != null ? 1 : 0));

    final authors = ({for (final c in all) if ((c.authorName ?? '').trim().isNotEmpty) c.authorName!.trim()}.toList()..sort());
    final categories = ({for (final c in all) ?c.category}.toList()..sort());
    final teams = <String, String>{
      for (final c in all) c.teamId ?? PublicFilter.clubWide: c.teamName ?? l10n.clubPublicWholeClub,
    };
    final skipped = refresh.last?.skipped ?? 0;
    final firstLoad = clipsAsync.isLoading || (refresh.loading && all.isEmpty && refresh.lastRefresh == null);

    return PopScope(
      canPop: !flat && depth == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _back(flat: flat, group: group, team: team);
      },
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LibraryToolbar(
          moreLabel: l10n.toolbarMore,
          search: LibrarySearch(
            key: const ValueKey('public-search'),
            controller: _searchController,
            hint: l10n.clubTreeSearch,
            clearTooltip: l10n.libraryClearSearch,
            onChanged: (v) => setState(() => _query = v),
          ),
          filters: [
            _filterOf(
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
            _filterOf(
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
            _filterOf(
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
          ],
          actions: [
            ToolbarAction(
              key: const ValueKey('public-folder-settings'),
              tooltip: l10n.clubPublicFolderTitle,
              icon: Icons.folder_shared_outlined,
              onPressed: () => showClubPublicFolderSheet(context),
            ),
          ],
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: refresh.loading ? const LinearProgressIndicator(key: ValueKey('public-loading')) : const SizedBox(key: ValueKey('public-idle'), height: 4),
        ),
        if (refresh.error != null && all.isNotEmpty)
          _ErrorBanner(
            key: const ValueKey('public-error'),
            message: offline
                ? '${clubPublicErrorMessage(l10n, refresh.error!)} ${l10n.clubTreeOfflineCached}'
                : clubPublicErrorMessage(l10n, refresh.error!),
            onRetry: _refresh,
          )
        else if (skipped > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(l10n.clubPublicRefreshSkipped(skipped), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        if (flat || depth > 0)
          _Breadcrumb(
            flat: flat,
            crumbs: [
              (label: l10n.clubTreeRoot, onTap: flat ? _clearFilters : () => _go(PublicNav.root)),
              if (flat)
                (label: l10n.clubTreeResults, onTap: null)
              else ...[
                (label: team!.name, onTap: depth == 2 ? () => _go(PublicNav(teamKey: team.key)) : null),
                if (group != null) (label: clubGroupTitle(l10n, group), onTap: null),
              ],
            ],
            onBack: () => _back(flat: flat, group: group, team: team),
          )
        else if (refresh.lastRefresh != null && all.isNotEmpty)
          Padding(
            key: const ValueKey('public-last-sync'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                l10n.clubTreeLastSync(_ago(l10n, refresh.lastRefresh!)),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (refresh.last != null && refresh.last!.folders > 0)
                Text(
                  '${link?.folderName ?? link?.folderId ?? ''} · ${l10n.clubIndexSummary(refresh.last!.indexed, refresh.last!.folders)}',
                  key: const ValueKey('public-index-summary'),
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              if (refresh.last?.truncated ?? false)
                Text(
                  l10n.clubIndexTruncated,
                  key: const ValueKey('public-index-truncated'),
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.tertiary),
                ),
            ]),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey('public-level-${flat ? 'flat' : '${team?.key}|${group?.key}'}'),
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: _content(
                  l10n: l10n,
                  all: all,
                  filter: filter,
                  tree: tree,
                  team: team,
                  group: group,
                  flat: flat,
                  firstLoad: firstLoad,
                  offline: offline,
                  error: all.isEmpty ? refresh.error : null,
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  void _back({required bool flat, ClubGroup? group, ClubTeam? team}) {
    if (flat) {
      _clearFilters();
    } else if (group != null) {
      _go(PublicNav(teamKey: team!.key));
    } else {
      _go(PublicNav.root);
    }
  }

  Widget _content({
    required AppLocalizations l10n,
    required List<PublishedClip> all,
    required PublicFilter filter,
    required List<ClubTeam> tree,
    required ClubTeam? team,
    required ClubGroup? group,
    required bool flat,
    required bool firstLoad,
    required bool offline,
    required ClubPublicException? error,
  }) {
    const scroll = AlwaysScrollableScrollPhysics();
    if (all.isEmpty) {
      if (firstLoad) return const ClubSkeleton();
      if (error != null) {
        return _MessageList(
          key: const ValueKey('public-error'),
          icon: offline ? Icons.cloud_off_outlined : Icons.error_outline_rounded,
          title: l10n.clubTreeLoadError,
          body: clubPublicErrorMessage(l10n, error),
          action: TextButton(key: const ValueKey('public-retry'), onPressed: _refresh, child: Text(l10n.clubPublicRetry)),
        );
      }
      final link = ref.read(publicFolderLinkProvider);
      if (link != null && ref.read(publicRefreshProvider).lastRefresh != null) {
        return _MessageList(
          key: const ValueKey('public-empty'),
          icon: Icons.video_library_outlined,
          title: l10n.clubIndexEmpty(link.folderName ?? link.folderId),
          body: l10n.clubIndexEmptyHint,
        );
      }
      return _MessageList(key: const ValueKey('public-empty'), icon: Icons.groups_outlined, title: l10n.clubPublicEmpty, body: l10n.clubPublicEmptyHint);
    }

    if (flat) {
      final shown = [for (final c in all) if (filter.matches(c) && clubClipMatchesQuery(c, _query)) c]
        ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
      if (shown.isEmpty) {
        return _MessageList(
          key: const ValueKey('public-empty'),
          icon: Icons.filter_alt_off_outlined,
          title: l10n.clubPublicNoMatches,
          action: TextButton(key: const ValueKey('public-clear-filters'), onPressed: _clearFilters, child: Text(l10n.clubTreeClearFilters)),
        );
      }
      return _clipList(shown, showTeam: true, offline: offline);
    }

    if (team == null) {
      return ListView.builder(
        key: const ValueKey('public-teams-list'),
        physics: scroll,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: tree.length,
        itemBuilder: (_, i) => ClubTeamCard(
          key: ValueKey('public-team-${tree[i].key}'),
          team: tree[i],
          onTap: () => _go(PublicNav(teamKey: tree[i].key)),
        ),
      );
    }

    if (group == null) {
      return ListView.builder(
        key: const ValueKey('public-groups-list'),
        physics: scroll,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: team.groups.length,
        itemBuilder: (_, i) {
          final g = team.groups[i];
          final pending = g.clips.where((c) => !c.downloaded).toList();
          return ClubGroupCard(
            key: ValueKey('public-group-${g.key}'),
            group: g,
            onTap: () => _go(PublicNav(teamKey: team.key, groupKey: g.key)),
            saveKey: ValueKey('public-group-save-${g.key}'),
            onSave: pending.isEmpty || offline ? null : () => _saveClips(pending),
          );
        },
      );
    }

    return _clipList(group.clips, showTeam: false, header: group, offline: offline);
  }

  Widget _clipList(List<PublishedClip> clips, {required bool showTeam, ClubGroup? header, required bool offline}) {
    final extra = header == null ? 0 : 1;
    return ListView.builder(
      key: const ValueKey('public-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      itemCount: clips.length + extra,
      itemBuilder: (_, i) {
        if (header != null && i == 0) {
          final pending = header.clips.where((c) => !c.downloaded).toList();
          return ClubGroupHeader(group: header, onSave: offline ? null : () => _saveClips(pending));
        }
        final clip = clips[i - extra];
        return ClubClipTile(
          key: ValueKey('public-clip-${clip.id}'),
          clip: clip,
          showTeam: showTeam,
          busy: _busy.contains(clip.id),
          onTap: () => _actions(clip),
        );
      },
    );
  }

  // region Actions

  bool get _offline => ref.read(publicRefreshProvider).error?.kind == ClubPublicErrorKind.offline;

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
          ActionSheetItem(label: l10n.clubCloudSaveToLibrary, icon: Icons.download_rounded, value: 'download')
        else
          ActionSheetItem(label: l10n.clubPublicInLibrary, icon: Icons.check_circle_outline, value: 'have'),
        if (repo.canUnpublish(clip, actor))
          ActionSheetItem(label: l10n.clubPublicUnpublish, icon: Icons.cloud_off_outlined, value: 'unpublish', destructive: true),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'play':
        if (_offline && !clip.downloaded) return _notice(l10n.clubTreeOfflinePlay);
        await _guard(clip, () => _play(clip));
      case 'download':
        if (_offline) return _notice(l10n.clubTreeOfflinePlay);
        await _saveClips([clip]);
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

  void _notice(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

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

  /// Plays without saving anything: the library copy when there is one, else a stream. Saving to
  /// the library is the separate, explicit "save" action.
  Future<void> _play(PublishedClip clip) async {
    final repo = ref.read(clubPublishRepositoryProvider);
    if (repo == null) return _notice(AppLocalizations.of(context).clubPublicErrNotLinked);
    final source = await repo.playbackSource(clip.id);
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicPlayerPage(source: source, title: clip.title)));
  }

  /// Saves [clips] (one clip or a whole session/collection) to the library: explicit confirmation
  /// showing the approximate size, then a progress dialog that can be stopped between clips. The
  /// ones already in the library are skipped. Failures never abort the rest.
  Future<void> _saveClips(List<PublishedClip> clips) async {
    final l10n = AppLocalizations.of(context);
    final pending = [for (final c in clips) if (!c.downloaded) c];
    if (pending.isEmpty) return _notice(l10n.clubTreeNothingToSave);
    final importer = ref.read(publicClipImporterProvider);
    final link = ref.read(publicFolderLinkProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    if (importer == null || link == null) {
      messenger.showSnackBar(SnackBar(content: Text(clubPublicErrorMessage(l10n, const ClubPublicException(ClubPublicErrorKind.notLinked)))));
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: l10n.clubTreeSaveTitle(pending.length),
      message: l10n.clubTreeSaveMessage(clubSizeLabel(l10n, pending)),
      confirmLabel: l10n.clubTreeSaveConfirm,
      confirmKey: const ValueKey('confirm-save'),
    );
    if (!ok || !mounted) return;

    // Everything the loop needs is captured now: the tab may be disposed while it runs.
    final jobs = [
      for (final c in pending)
        (
          clip: c,
          session: l10n.clubPublicSessionName(c.collectionName ?? c.teamName ?? l10n.clubPublicWholeClub),
          team: _localTeam(c),
        ),
    ];
    final template = l10n.clubPublicTemplateName;
    final done = ValueNotifier<int>(0);
    var stop = false;
    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _SaveProgressDialog(done: done, total: jobs.length, onStop: () => stop = true),
    );
    var saved = 0;
    var failed = 0;
    Object? firstError;
    for (final job in jobs) {
      if (stop) break;
      try {
        await importer.import(job.clip, sessionName: job.session, templateName: template, clubId: link.clubId, teamId: job.team);
        saved++;
      } catch (e) {
        failed++;
        firstError ??= e;
      }
      done.value++;
    }
    navigator.pop();
    await dialog;
    done.dispose();
    HapticFeedback.lightImpact();
    final text = failed > 0
        ? l10n.clubTreeSavePartial(saved, failed, firstError == null ? '' : clubPublicErrorMessage(l10n, firstError))
        : stop && saved < jobs.length
            ? l10n.clubTreeSaveStopped(saved)
            : l10n.clubTreeSaveDone(saved);
    messenger.showSnackBar(SnackBar(content: Text(text)));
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

/// "5 min ago" style age of the last sync.
String _ago(AppLocalizations l10n, DateTime at) {
  final d = DateTime.now().difference(at);
  if (d.inMinutes < 1) return l10n.clubTreeAgoNow;
  if (d.inHours < 1) return l10n.clubTreeAgoMinutes(d.inMinutes);
  if (d.inDays < 1) return l10n.clubTreeAgoHours(d.inHours);
  return l10n.clubTreeAgoDays(d.inDays);
}

ToolbarFilter _filterOf({
  required Key key,
  required String label,
  required String? value,
  required VoidCallback onTap,
}) {
  final active = value != null;
  return ToolbarFilter(
    key: key,
    kind: ToolbarFilterKind.menu,
    label: active ? '$label: $value' : label,
    icon: active ? Icons.filter_alt_rounded : Icons.filter_alt_outlined,
    selected: active,
    onTap: onTap,
  );
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.crumbs, required this.onBack, required this.flat});

  final List<({String label, VoidCallback? onTap})> crumbs;
  final VoidCallback onBack;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 12, 4),
      child: Row(children: [
        ToolbarIconButton(
          action: ToolbarAction(
            key: const ValueKey('public-back'),
            icon: Icons.arrow_back_rounded,
            tooltip: flat ? l10n.clubTreeClearFilters : l10n.clubTreeBack,
            onPressed: onBack,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(children: [
              for (final (i, c) in crumbs.indexed) ...[
                if (i > 0) Icon(Icons.chevron_right_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
                InkWell(
                  key: ValueKey('public-crumb-$i'),
                  onTap: c.onTap,
                  borderRadius: BorderRadius.circular(kChipRadius),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    child: Text(
                      c.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: c.onTap == null ? FontWeight.w700 : FontWeight.w500,
                        color: c.onTap == null ? theme.colorScheme.onSurface : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({super.key, required this.icon, required this.title, this.body, this.action});

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Icon(icon, size: 56, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        if (body != null) ...[
          const SizedBox(height: 6),
          Text(body!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
        if (action != null) ...[const SizedBox(height: 12), Center(child: action)],
      ],
    );
  }
}

class _SaveProgressDialog extends StatelessWidget {
  const _SaveProgressDialog({required this.done, required this.total, required this.onStop});

  final ValueNotifier<int> done;
  final int total;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        key: const ValueKey('public-save-progress'),
        content: ValueListenableBuilder<int>(
          valueListenable: done,
          builder: (context, value, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.clubTreeSaving((value + 1).clamp(1, total), total)),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: total == 0 ? null : value / total),
          ]),
        ),
        actions: [TextButton(key: const ValueKey('public-save-stop'), onPressed: onStop, child: Text(l10n.clubTreeStop))],
      ),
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
