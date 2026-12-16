import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../club/club_providers.dart';
import '../library/data/library_database.dart' show ContentLinkRow;
import '../library/library_providers.dart';
import '../profile/drive_provider.dart';
import '../teams/active_team_provider.dart';
import 'data/club_folder_layout.dart';
import 'data/club_thumbnail_cache.dart';
import 'data/drive_club_publish_repository.dart';
import 'data/drive_public_storage.dart';
import 'data/public_clip_importer.dart';
import 'data/public_folder_service.dart';
import 'data/public_storage.dart';
import 'domain/club_publish_repository.dart';

/// The shared medium of the public library. Overridden in tests with a fake.
final publicStorageProvider = Provider<PublicStorage>((ref) => DrivePublicStorage(ref.read(googleDriveServiceProvider)));

/// The shared folder this device has linked for its club.
@immutable
class PublicFolderLink {
  const PublicFolderLink({required this.clubId, required this.folderId, this.folderName});
  final String clubId;
  final String folderId;
  final String? folderName;

  @override
  bool operator ==(Object other) =>
      other is PublicFolderLink && other.clubId == clubId && other.folderId == folderId && other.folderName == folderName;

  @override
  int get hashCode => Object.hash(clubId, folderId, folderName);
}

/// Null while the club has no linked folder (or there is no library, as on the web).
final publicFolderLinkProvider = Provider<PublicFolderLink?>((ref) {
  if (!ref.watch(libraryEnabledProvider)) return null;
  final club = ref.watch(clubProvider).value;
  final folder = club?.publicFolderId;
  if (club == null || folder == null || folder.isEmpty) return null;
  return PublicFolderLink(clubId: club.id, folderId: folder, folderName: club.publicFolderName);
});

/// Whether the public library exists for this user: they belong to a club with a linked folder.
final clubPublicAvailableProvider = Provider<bool>((ref) => ref.watch(publicFolderLinkProvider) != null);

/// Thumbnails of the public library in the temp directory, capped at 50 MB (LRU). Housekeeping
/// (also deleting what older versions left there: whole videos cached to play them) runs on each
/// refresh of the public library.
final clubThumbnailCacheProvider = Provider<ClubThumbnailCache>((ref) => ClubThumbnailCache(tempRoot: getTemporaryDirectory));

/// Wait before retrying a transient Drive failure (grows per attempt). Tests override it.
final clubPublishRetryDelayProvider = Provider<Duration>((ref) => const Duration(milliseconds: 600));

/// Teams indexed first on every refresh: the active team and the teams this coach may see (an
/// administrator sees all, so no team is favoured then).
Set<String> _priorityTeams(Ref ref) {
  try {
    return {?ref.read(activeTeamIdProvider), ...?ref.read(visibleTeamIdsProvider)};
  } catch (_) {
    return const {};
  }
}

/// The folder tree of the club on the shared storage (`Equipos/`, `Compartido_Club`,
/// `Recursos_y_Metodologia`) and the "Preparar estructura" action. Null without a linked folder.
final clubFolderLayoutProvider = Provider<ClubFolderLayout?>((ref) {
  final link = ref.watch(publicFolderLinkProvider);
  if (link == null) return null;
  return ClubFolderLayout(
    db: ref.read(libraryDatabaseProvider),
    storage: ref.read(publicStorageProvider),
    rootFolderId: link.folderId,
    retryDelay: ref.read(clubPublishRetryDelayProvider),
  );
});

/// Links of a library item (document <-> video/session) in either direction, from the local mirror
/// of the folders' `_links.json`.
final contentLinksProvider = StreamProvider.family<List<ContentLinkRow>, String>(
  (ref, id) => ref.read(libraryDatabaseProvider).watchLinksOf(id),
);

final clubPublishRepositoryProvider = Provider<ClubPublishRepository?>((ref) {
  final link = ref.watch(publicFolderLinkProvider);
  if (link == null) return null;
  return DriveClubPublishRepository(
    db: ref.read(libraryDatabaseProvider),
    storage: ref.read(publicStorageProvider),
    clubId: link.clubId,
    rootFolderId: link.folderId,
    thumbnails: ref.read(clubThumbnailCacheProvider),
    retryDelay: ref.read(clubPublishRetryDelayProvider),
    priorityTeamIds: () => _priorityTeams(ref),
    layout: ref.read(clubFolderLayoutProvider),
  );
});

final publicFolderServiceProvider = Provider<PublicFolderService>(
  (ref) => PublicFolderService(db: ref.read(libraryDatabaseProvider), storage: ref.read(publicStorageProvider)),
);

/// Imports published clips into the local library.
final publicClipImporterProvider = Provider<PublicClipImporter?>((ref) {
  final repo = ref.watch(clubPublishRepositoryProvider);
  if (repo == null) return null;
  return PublicClipImporter(
    db: ref.read(libraryDatabaseProvider),
    repository: repo,
    libraryRoot: ref.read(libraryRootProvider),
  );
});

/// Every publication of the club in the local cache (filters are applied by the view).
final publishedClipsProvider = StreamProvider<List<PublishedClip>>((ref) {
  final repo = ref.watch(clubPublishRepositoryProvider);
  return repo == null ? Stream.value(const []) : repo.watch();
});

/// Who is acting, for the "remove from the public library" rule. Read at action time.
final publishActorProvider = Provider.autoDispose<PublishActor>((ref) {
  // The scope first: it loads the club, so the stamp names the active coach.
  final isAdmin = ref.watch(clubScopeProvider.select((s) => s.isClubAdmin));
  final stamp = ref.watch(authorStampProvider);
  return PublishActor(name: stamp?.name ?? '', role: stamp?.role, deviceId: stamp?.deviceId, isClubAdmin: isAdmin);
});

/// [all] without what belongs to teams outside [visible] (null: everything). A team publication
/// whose team is unknown (a folder matching no team) is only listed for who sees every team.
List<PublishedClip> visibleToCoach(List<PublishedClip> all, Set<String>? visible) => visible == null
    ? all
    : [
        for (final c in all)
          if (c.scope != PublishScope.team || (c.teamId != null && visible.contains(c.teamId))) c,
      ];

/// Every publication this coach may see. Teams they may not see are left out (interface
/// visibility; the real limit is Drive's permissions on each team folder):
/// `visibleTeamIdsProvider` null means everything.
final visiblePublishedClipsProvider = Provider<AsyncValue<List<PublishedClip>>>((ref) {
  final visible = ref.watch(visibleTeamIdsProvider);
  return ref.watch(publishedClipsProvider).whenData((all) => visibleToCoach(all, visible));
});

/// [visiblePublishedClipsProvider] filtered by [publicFilterProvider] (scope, kind, team, author,
/// category).
final filteredPublishedClipsProvider = Provider<AsyncValue<List<PublishedClip>>>((ref) {
  final filter = ref.watch(publicFilterProvider);
  return ref.watch(visiblePublishedClipsProvider).whenData((all) => [
        for (final c in all)
          if (filter.matches(c)) c,
      ]);
});

class PublicFilterNotifier extends Notifier<PublicFilter> {
  @override
  PublicFilter build() {
    // A different folder is a different library: filters do not carry over.
    ref.watch(publicFolderLinkProvider);
    return PublicFilter.none;
  }

  void set(PublicFilter filter) => state = filter;
}

final publicFilterProvider = NotifierProvider<PublicFilterNotifier, PublicFilter>(PublicFilterNotifier.new);

/// Where the user is in the club tree of the tab: null team = list of teams; team without group =
/// that team's sessions/collections; both = the clips of that group. Keys come from `club_tree.dart`.
@immutable
class PublicNav {
  const PublicNav({this.teamKey, this.groupKey});
  static const root = PublicNav();
  final String? teamKey;
  final String? groupKey;

  @override
  bool operator ==(Object other) => other is PublicNav && other.teamKey == teamKey && other.groupKey == groupKey;

  @override
  int get hashCode => Object.hash(teamKey, groupKey);
}

class PublicNavNotifier extends Notifier<PublicNav> {
  @override
  PublicNav build() {
    ref.watch(publicFolderLinkProvider);
    return PublicNav.root;
  }

  void set(PublicNav nav) => state = nav;
}

final publicNavProvider = NotifierProvider<PublicNavNotifier, PublicNav>(PublicNavNotifier.new);

@immutable
class PublicRefreshState {
  const PublicRefreshState({this.loading = false, this.error, this.lastRefresh, this.last});
  final bool loading;
  final ClubPublicException? error;
  final DateTime? lastRefresh;
  final PublicRefreshResult? last;
}

/// Pulls the shared folder on demand: when the tab opens (not more than once a minute) and on
/// pull-to-refresh. There is no polling.
class PublicRefreshNotifier extends Notifier<PublicRefreshState> {
  static const minInterval = Duration(minutes: 1);

  @override
  PublicRefreshState build() {
    ref.watch(clubPublishRepositoryProvider);
    return const PublicRefreshState();
  }

  Future<void> refresh({bool force = false}) async {
    final repo = ref.read(clubPublishRepositoryProvider);
    if (repo == null || state.loading) return;
    final last = state.lastRefresh;
    if (!force && last != null && DateTime.now().difference(last) < minInterval && state.error == null) return;
    state = PublicRefreshState(loading: true, lastRefresh: last, last: state.last);
    try {
      final result = await repo.refresh();
      state = PublicRefreshState(lastRefresh: DateTime.now(), last: result);
    } on ClubPublicException catch (e) {
      state = PublicRefreshState(error: e, lastRefresh: last, last: state.last);
    } catch (e) {
      state = PublicRefreshState(error: ClubPublicException(ClubPublicErrorKind.unknown, '$e'), lastRefresh: last, last: state.last);
    }
  }
}

final publicRefreshProvider = NotifierProvider<PublicRefreshNotifier, PublicRefreshState>(PublicRefreshNotifier.new);

/// Thumbnail file of a published clip, fetched once per session and kept in the cache. The key is
/// `(id, thumbnailRef)`, so a republished thumbnail is fetched again.
final publishedThumbnailProvider = FutureProvider.family<File?, ({String id, String? ref})>((ref, key) async {
  final repo = ref.watch(clubPublishRepositoryProvider);
  return repo?.thumbnail(key.id);
});
