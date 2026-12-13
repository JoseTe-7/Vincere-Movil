import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../club/club_providers.dart';
import '../../library/data/library_database.dart' show SessionRow;
import '../../library/library_providers.dart';
import '../../teams/active_team_provider.dart';
import '../../teams/team_catalog.dart';
import '../../teams/team_switcher.dart';
import '../club_public_providers.dart';
import '../data/club_folder_layout.dart';
import '../domain/club_publish_repository.dart';
import '../domain/club_tree.dart';
import 'club_public_folder_card.dart';
import 'club_tree_widgets.dart';
import 'linked_documents.dart';
import 'public_document_page.dart';
import 'public_errors.dart';
import 'public_player_page.dart';

/// "Pública del club" tab of the library: the club's shared library, split by scope (my teams, the
/// whole club, general resources). My teams is a tree you walk through: team ->
/// session/collection (or "loose clips") -> items; the other scopes start at the groups.
///
/// Navigation state lives in [publicNavProvider] and is shown with a breadcrumb, a back button
/// and the system back gesture. When the user filters (author / team / category) or searches, the
/// tree is replaced by ONE flat list of the matching clips at any depth: it is the fastest way to
/// reach a clip and reads clearly ("Results"); clearing the filters returns to where they were.
/// Picking a team only narrows the tree to that team.
///
/// Only published metadata and cached thumbnails are shown; nothing is downloaded by browsing or
/// playing. Saving to the library is always an explicit, confirmed action (per clip or group).
class ClubPublicView extends ConsumerStatefulWidget {
  const ClubPublicView({super.key, this.onOpenSession});

  /// Opens a session of the local library (where an imported copy lands).
  final void Function(SessionRow session)? onOpenSession;

  @override
  ConsumerState<ClubPublicView> createState() => _ClubPublicViewState();
}

class _ClubPublicViewState extends ConsumerState<ClubPublicView> {
  final _busy = <String>{};
  final _searchController = TextEditingController();
  String _query = '';
  Timer? _debounce;

  /// Grouping of the last list built: typing and busy tiles rebuild without regrouping.
  ({List<PublishedClip> all, PublishScope scope, String wholeClub})? _treeKey;
  late ({List<PublishedClip> scoped, List<ClubTeam> tree, List<ClubGroup> groups, List<String> authors, List<String> categories}) _treeMemo;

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
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(publicRefreshProvider.notifier).refresh(force: true);

  /// Clears search and filters; the chosen scope stays.
  void _clearFilters() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    ref.read(publicFilterProvider.notifier).set(PublicFilter(scope: ref.read(publicFilterProvider).scope));
  }

  /// Searching waits for a pause in the typing; clearing the field applies at once.
  void _onSearch(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() => _query = value);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _query = value);
    });
  }

  ({List<PublishedClip> scoped, List<ClubTeam> tree, List<ClubGroup> groups, List<String> authors, List<String> categories}) _group(
    List<PublishedClip> all,
    PublishScope scope,
    String wholeClub,
  ) {
    final key = _treeKey;
    if (key != null && identical(key.all, all) && key.scope == scope && key.wholeClub == wholeClub) return _treeMemo;
    _treeKey = (all: all, scope: scope, wholeClub: wholeClub);
    final scoped = [for (final c in all) if (c.scope == scope) c];
    return _treeMemo = (
      scoped: scoped,
      tree: scope == PublishScope.team
          ? buildClubTree(scoped, wholeClubName: wholeClub, clubWideKey: PublicFilter.clubWide)
          : const <ClubTeam>[],
      groups: scope == PublishScope.team ? const <ClubGroup>[] : buildClubGroups(scoped),
      authors: {for (final c in scoped) if ((c.authorName ?? '').trim().isNotEmpty) c.authorName!.trim()}.toList()..sort(),
      categories: {for (final c in scoped) ?c.category}.toList()..sort(),
    );
  }

  void _selectScope(PublishScope scope) {
    final filter = ref.read(publicFilterProvider);
    // Team and category belong to the scope they were picked in.
    ref.read(publicFilterProvider.notifier).set(PublicFilter(scope: scope, kind: filter.kind, author: filter.author));
    _go(PublicNav.root);
  }

  void _filterBy(PublicFilter filter) => ref.read(publicFilterProvider.notifier).set(filter);

  void _go(PublicNav nav) => ref.read(publicNavProvider.notifier).set(nav);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final clipsAsync = ref.watch(visiblePublishedClipsProvider);
    final all = clipsAsync.value ?? const <PublishedClip>[];
    final filter = ref.watch(publicFilterProvider);
    final refresh = ref.watch(publicRefreshProvider);
    final nav = ref.watch(publicNavProvider);
    final link = ref.watch(publicFolderLinkProvider);
    final myTeams = ref.watch(myTeamsProvider);
    final offline = refresh.error?.kind == ClubPublicErrorKind.offline;

    // Until one is chosen, show the first scope that has something.
    final scope = filter.scope ?? PublishScope.values.where((s) => all.any((c) => c.scope == s)).firstOrNull ?? PublishScope.team;
    final memo = _group(all, scope, l10n.clubPublicWholeClub);
    final scoped = memo.scoped;
    final teamFilter = scope == PublishScope.team ? filter.teamId : null;
    final flat = filter.author != null || filter.category != null || filter.kind != null || _query.trim().isNotEmpty;

    final tree = memo.tree;
    // A stale path (its team/group was removed meanwhile) falls back to the closest valid level.
    final team = tree.where((t) => t.key == (teamFilter ?? nav.teamKey)).firstOrNull;
    final groups = scope == PublishScope.team ? (team?.groups ?? const <ClubGroup>[]) : memo.groups;
    final group = groups.where((g) => g.key == nav.groupKey).firstOrNull;
    final depth = flat ? 0 : (group != null ? (scope == PublishScope.team ? 2 : 1) : (team != null ? 1 : 0));

    final authors = memo.authors;
    final categories = memo.categories;
    final skipped = refresh.last?.skipped ?? 0;
    // A restricted coach is not told about the folders of teams they are not assigned to.
    final restricted = ref.watch(visibleTeamIdsProvider) != null;
    final ownFolders = {
      ClubFolderLayout.normClub,
      ClubFolderLayout.normResources,
      for (final t in myTeams) ClubFolderLayout.norm(t.name),
    };
    final noAccess = [
      for (final n in refresh.last?.noAccess ?? const <String>[])
        if (n.isNotEmpty && (!restricted || ownFolders.contains(ClubFolderLayout.norm(n)))) n,
    ];
    final firstLoad = clipsAsync.isLoading || (refresh.loading && all.isEmpty && refresh.lastRefresh == null);

    final hasSync = refresh.lastRefresh != null && all.isNotEmpty;
    final showSwitcher = scope == PublishScope.team && myTeams.isNotEmpty;

    Widget note(String text, {Key? key, Color? color}) => Padding(
          key: key,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: color ?? muted)),
        );

    final header = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LibraryScopeBar(
        key: const ValueKey('library-scope-bar'),
        items: [
          for (final (s, label) in [
            (PublishScope.team, l10n.clubScopeMine),
            (PublishScope.club, l10n.clubScopeClub),
            (PublishScope.resource, l10n.clubScopeResources),
          ])
            ScopeBarItem(key: ValueKey('library-scope-${s.name}'), label: label, selected: scope == s, onTap: () => _selectScope(s)),
          ScopeBarItem(
            key: const ValueKey('library-scope-collections'),
            label: l10n.clubScopeCollections,
            icon: Icons.playlist_play_rounded,
            onTap: () => DefaultTabController.maybeOf(context)?.animateTo(1),
          ),
        ],
      ),
      LibraryToolbar(
        moreLabel: l10n.toolbarMore,
        search: LibrarySearch(
          key: const ValueKey('public-search'),
          controller: _searchController,
          hint: l10n.clubTreeSearch,
          clearTooltip: l10n.libraryClearSearch,
          onChanged: _onSearch,
        ),
        filters: [
          if (scope == PublishScope.team && myTeams.length > 1) _teamChip(l10n, filter, myTeams),
          for (final (kind, label) in [
            (null, l10n.clubKindAll),
            ('video', l10n.clubKindVideo),
            ('document', l10n.clubKindDocument),
            ('image', l10n.clubKindImage),
          ])
            ToolbarFilter(
              key: ValueKey('public-kind-${kind ?? 'all'}'),
              label: label,
              selected: filter.kind == kind,
              onTap: () => _filterBy(filter.copyWith(scope: () => scope, kind: () => kind)),
            ),
          if (authors.isNotEmpty || filter.author != null)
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
                if (r != null) _filterBy(filter.copyWith(scope: () => scope, author: () => r.value));
              },
            ),
          if (categories.isNotEmpty || filter.category != null)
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
                if (r != null) _filterBy(filter.copyWith(scope: () => scope, category: () => r.value));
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
        note(l10n.clubPublicRefreshSkipped(skipped)),
      if (noAccess.isNotEmpty)
        note(l10n.clubLayoutNoAccessWarning(noAccess.join(', ')), key: const ValueKey('public-no-access'), color: theme.colorScheme.tertiary),
      if (scope == PublishScope.resource && !flat && depth == 0)
        note(l10n.clubScopeResourcesHelp, key: const ValueKey('public-resources-help')),
      if (!flat && depth == 0 && (hasSync || showSwitcher))
        Padding(
          key: const ValueKey('public-last-sync'),
          padding: const EdgeInsets.fromLTRB(4, 0, 16, 4),
          child: Row(children: [
            if (showSwitcher) const TeamSwitcher(),
            if (!showSwitcher) const SizedBox(width: 12),
            if (hasSync)
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    l10n.clubTreeLastSync(_ago(l10n, refresh.lastRefresh!)),
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                  if (refresh.last != null && refresh.last!.folders > 0)
                    Text(
                      '${link?.folderName ?? link?.folderId ?? ''} · ${l10n.clubIndexSummary(refresh.last!.indexed, refresh.last!.folders)}',
                      key: const ValueKey('public-index-summary'),
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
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
          ]),
        ),
    ]);

    final breadcrumb = !flat && depth == 0
        ? null
        : _Breadcrumb(
            flat: flat,
            crumbs: [
              (
                label: switch (scope) {
                  PublishScope.team => l10n.clubScopeMine,
                  PublishScope.club => l10n.clubTreeRoot,
                  PublishScope.resource => l10n.clubScopeResources,
                },
                onTap: flat ? _clearFilters : () => _root(teamFilter),
              ),
              if (flat)
                (label: l10n.clubTreeResults, onTap: null)
              else ...[
                if (team != null) (label: team.name, onTap: group != null ? () => _go(PublicNav(teamKey: team.key)) : null),
                if (group != null) (label: clubGroupTitle(l10n, group), onTap: null),
              ],
            ],
            onBack: () => _back(flat: flat, group: group, team: team, teamFilter: teamFilter),
          );

    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      child: KeyedSubtree(
        key: ValueKey('public-level-${scope.name}-${flat ? 'flat' : '${team?.key}|${group?.key}'}'),
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: _content(
            l10n: l10n,
            all: all,
            scoped: scoped,
            scope: scope,
            filter: filter,
            teamFilterName: teamFilter == null ? null : myTeams.where((t) => t.id == teamFilter).firstOrNull?.name,
            tree: tree,
            groups: groups,
            team: team,
            group: group,
            flat: flat,
            firstLoad: firstLoad,
            offline: offline,
            error: all.isEmpty ? refresh.error : null,
          ),
        ),
      ),
    );

    return PopScope(
      canPop: !flat && depth == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _back(flat: flat, group: group, team: team, teamFilter: teamFilter);
      },
      // The header never takes more than 55 % of the height: with large text it scrolls instead of
      // squeezing the list out. The breadcrumb (and its back button) is always in sight.
      child: LayoutBuilder(
        builder: (context, constraints) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .55),
            child: SingleChildScrollView(key: const ValueKey('public-header'), child: header),
          ),
          ?breadcrumb,
          Expanded(child: content),
        ]),
      ),
    );
  }

  /// "Team" chip: a searchable list of the coach's own teams that narrows the tree to one.
  ToolbarFilter _teamChip(AppLocalizations l10n, PublicFilter filter, List<TeamSummary> teams) {
    final selected = teams.where((t) => t.id == filter.teamId).firstOrNull;
    return _filterOf(
      key: const ValueKey('public-filter-team'),
      label: l10n.clubScopeTeamFilter,
      value: selected?.name,
      onTap: () async {
        final r = await showAppPicker<String>(
          context,
          title: l10n.clubScopeTeamFilter,
          searchable: teams.length > 6,
          searchHint: l10n.clubTeamsSearch,
          emptyLabel: l10n.clubTeamsNoResults,
          items: [for (final t in teams) PickerItem(value: t.id, label: t.name, subtitle: t.category)],
          selected: filter.teamId,
          noneLabel: l10n.clubScopeAllTeams,
        );
        if (r == null) return;
        _filterBy(filter.copyWith(scope: () => PublishScope.team, teamId: () => r.value));
        _go(PublicNav.root);
      },
    );
  }

  void _root(String? teamFilter) {
    if (teamFilter != null) _filterBy(ref.read(publicFilterProvider).copyWith(teamId: () => null));
    _go(PublicNav.root);
  }

  void _back({required bool flat, ClubGroup? group, ClubTeam? team, String? teamFilter}) {
    if (flat) {
      _clearFilters();
    } else if (group != null && team != null) {
      _go(PublicNav(teamKey: team.key));
    } else {
      _root(teamFilter);
    }
  }

  Widget _content({
    required AppLocalizations l10n,
    required List<PublishedClip> all,
    required List<PublishedClip> scoped,
    required PublishScope scope,
    required PublicFilter filter,
    required String? teamFilterName,
    required List<ClubTeam> tree,
    required List<ClubGroup> groups,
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
      final narrowed = filter.copyWith(scope: () => scope, teamId: scope == PublishScope.team ? null : () => null);
      final shown = [for (final c in scoped) if (narrowed.matches(c) && clubClipMatchesQuery(c, _query)) c]
        ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
      if (shown.isEmpty) {
        return _MessageList(
          key: const ValueKey('public-empty'),
          icon: Icons.filter_alt_off_outlined,
          title: l10n.clubPublicNoMatches,
          action: TextButton(key: const ValueKey('public-clear-filters'), onPressed: _clearFilters, child: Text(l10n.clubTreeClearFilters)),
        );
      }
      return _clipList(shown, showTeam: scope == PublishScope.team, offline: offline);
    }

    if (group != null) return _clipList(group.clips, showTeam: false, header: group, offline: offline);

    // Nothing in this scope (or for the picked team).
    if (scope == PublishScope.team ? (tree.isEmpty || (teamFilterName != null && team == null)) : groups.isEmpty) {
      return _MessageList(
        key: const ValueKey('public-scope-empty'),
        icon: switch (scope) {
          PublishScope.team => Icons.groups_outlined,
          PublishScope.club => Icons.apartment_rounded,
          PublishScope.resource => Icons.menu_book_outlined,
        },
        title: teamFilterName != null
            ? l10n.clubScopeEmptyTeam(teamFilterName)
            : switch (scope) {
                PublishScope.team => l10n.clubScopeEmptyMine,
                PublishScope.club => l10n.clubScopeEmptyClub,
                PublishScope.resource => l10n.clubScopeEmptyResources,
              },
        body: scope == PublishScope.resource ? null : l10n.clubScopeEmptyHint,
      );
    }

    if (scope == PublishScope.team && team == null) {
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

    return ListView.builder(
      key: const ValueKey('public-groups-list'),
      physics: scroll,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      itemCount: groups.length,
      itemBuilder: (_, i) {
        final g = groups[i];
        final pending = clubVideosOf(g.clips).where((c) => !c.downloaded).toList();
        return ClubGroupCard(
          key: ValueKey('public-group-${g.key}'),
          group: g,
          onTap: () => _go(PublicNav(teamKey: team?.key, groupKey: g.key)),
          saveKey: ValueKey('public-group-save-${g.key}'),
          onSave: pending.isEmpty || offline ? null : () => _saveClips(pending),
        );
      },
    );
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
          final pending = clubVideosOf(header.clips).where((c) => !c.downloaded).toList();
          final head = ClubGroupHeader(group: header, onSave: offline ? null : () => _saveClips(pending));
          // A published session: its linked documents, the same on every device.
          if (header.kind != clubKindSession || !header.key.startsWith('c1:')) return head;
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            head,
            LinkedDocumentsSection(key: ValueKey('group-docs-${header.key}'), targetIds: [header.key], targetKind: 'session'),
          ]);
        }
        final clip = clips[i - extra];
        return ClubClipTile(
          key: ValueKey('public-clip-${clip.id}'),
          clip: clip,
          showTeam: showTeam,
          busy: _busy.contains(clip.id),
          onTap: () => _actions(clip),
          onImport: () => _importCopy(clip),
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
    // Documents and images are never played: they have their own page.
    if (clip.kind != 'video') {
      await Navigator.of(context).push(PublicDocumentPage.route(clip.id));
      return;
    }
    final actor = ref.read(publishActorProvider);
    final action = await showActionSheet<String>(
      context,
      title: clip.title,
      items: [
        ActionSheetItem(label: l10n.clubPublicPlay, icon: Icons.play_circle_outline, value: 'play'),
        ActionSheetItem(label: l10n.clubImportCopyAction, icon: Icons.library_add_outlined, value: 'import'),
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
      case 'import':
        await _importCopy(clip);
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
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicPlayerPage(source: source, title: clip.title, clipId: clip.id)));
  }

  /// An independent copy of [clip] to edit (trim, draw, tag): the shared original is never touched.
  Future<void> _importCopy(PublishedClip clip) async {
    if (_busy.contains(clip.id)) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (_offline) return _notice(l10n.clubTreeOfflinePlay);
    final importer = ref.read(publicClipImporterProvider);
    final link = ref.read(publicFolderLinkProvider);
    if (importer == null || link == null) {
      return _notice(clubPublicErrorMessage(l10n, const ClubPublicException(ClubPublicErrorKind.notLinked)));
    }
    final db = ref.read(libraryDatabaseProvider);
    final navigator = Navigator.of(context, rootNavigator: true);
    final teamId = _localTeam(clip);
    final sessionName = l10n.clubImportCopySession(clip.teamName ?? l10n.clubPublicWholeClub);
    final onOpen = widget.onOpenSession;
    setState(() => _busy.add(clip.id));
    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          key: const ValueKey('public-import-progress'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.clubImportCopyProgress),
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ]),
        ),
      ),
    );
    Object? failure;
    SessionRow? session;
    try {
      final id = await importer.importForEditing(
        clip,
        sessionName: sessionName,
        templateName: l10n.clubPublicTemplateName,
        clubId: link.clubId,
        teamId: teamId,
      );
      final copy = await db.clip(id);
      session = copy == null ? null : await db.session(copy.sessionId);
    } catch (e) {
      failure = e;
    }
    navigator.pop();
    await dialog;
    if (mounted) setState(() => _busy.remove(clip.id));
    final error = failure;
    if (error != null) {
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.clubImportCopyFailed(clubPublicErrorMessage(l10n, error))),
        action: SnackBarAction(label: l10n.clubPublicRetry, onPressed: () { if (mounted) _importCopy(clip); }),
      ));
      return;
    }
    HapticFeedback.lightImpact();
    final opened = session;
    messenger.showSnackBar(SnackBar(
      content: Text(l10n.clubImportCopyDone),
      persist: false,
      action: opened == null || onOpen == null
          ? null
          : SnackBarAction(label: l10n.clubImportCopyOpen, onPressed: () { if (mounted) onOpen(opened); }),
    ));
  }

  /// Saves [clips] (one clip or a whole session/collection) to the library: explicit confirmation
  /// showing the approximate size, then a progress dialog that can be stopped between clips. The
  /// ones already in the library are skipped. Failures never abort the rest.
  Future<void> _saveClips(List<PublishedClip> clips) async {
    final l10n = AppLocalizations.of(context);
    final pending = [for (final c in clips) if (!c.downloaded && c.kind == 'video') c];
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
