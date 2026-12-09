import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../club/club_providers.dart';
import '../library/library_providers.dart';
import '../profile/drive_provider.dart';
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

final clubPublishRepositoryProvider = Provider<ClubPublishRepository?>((ref) {
  final link = ref.watch(publicFolderLinkProvider);
  if (link == null) return null;
  return DriveClubPublishRepository(
    db: ref.read(libraryDatabaseProvider),
    storage: ref.read(publicStorageProvider),
    clubId: link.clubId,
    rootFolderId: link.folderId,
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
  final stamp = ref.watch(authorStampProvider);
  final isAdmin = ref.watch(clubScopeProvider.select((s) => s.isClubAdmin));
  return PublishActor(name: stamp?.name ?? '', role: stamp?.role, deviceId: stamp?.deviceId, isClubAdmin: isAdmin);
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
      state = PublicRefreshState(error: ClubPublicException(ClubPublicErrorKind.unknown, '$e'), lastRefresh: last);
    }
  }
}

final publicRefreshProvider = NotifierProvider<PublicRefreshNotifier, PublicRefreshState>(PublicRefreshNotifier.new);
