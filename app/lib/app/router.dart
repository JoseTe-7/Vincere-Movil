import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/capabilities.dart';
import '../core/preferences.dart' show degradedRetryProvider;
import 'app_drawer.dart' show kClubRoute;
import 'boot/degraded_page.dart';
import 'navigation_leading.dart' show navL10n;
import 'web_pending_page.dart';
import '../features/camera/camera_page.dart';
import '../features/club/presentation/club_management_page.dart';
import '../features/lab/lab_page.dart';
import '../features/library/presentation/library_page.dart';
import '../features/library/library_providers.dart' show libraryStorageAvailableProvider;
import '../features/library/presentation/templates_page.dart';
import '../features/live_tagging/live_tag_page.dart';
import '../features/role/role_gate_page.dart';
import '../features/profile/profile_page.dart';
import '../features/settings/settings_page.dart';
import '../features/teams/teams_page.dart';
import '../features/viewer/viewer_page.dart';
import '../features/youtube_live/youtube_live_page.dart';
import '../features/youtube_live/youtube_project_page.dart';
import '../features/youtube_live/youtube_section_page.dart';
import '../features/youtube_live/youtube_web_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const RoleGatePage()),
      GoRoute(path: '/camera', builder: (_, _) => const CameraPage()),
      GoRoute(
        path: '/youtube',
        builder: (_, _) => Consumer(
          builder: (_, ref, _) =>
              ref.watch(capabilitiesProvider).canCaptureYoutube ? const YoutubeSectionPage() : const YoutubeWebPage(),
        ),
        routes: [
          GoRoute(path: 'live', builder: (_, _) => const YoutubeLivePage()),
          // Removed screen: old links land on the section.
          GoRoute(path: 'finished', redirect: (_, _) => '/youtube'),
          GoRoute(
            path: 'project/:id',
            builder: (_, state) => YoutubeProjectPage(projectId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/live-tag',
        builder: (_, _) => const LiveTagPage(),
        routes: [
          GoRoute(path: ':id', builder: (_, state) => LiveTagPage(projectId: state.pathParameters['id'])),
        ],
      ),
      GoRoute(path: kClubRoute, builder: (_, _) => const _NeedsLibrary(ClubManagementPage())),
      GoRoute(path: '/teams', builder: (_, _) => const TeamsPage()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(
        path: '/library',
        builder: (_, _) => const _NeedsLibrary(LibraryPage()),
        routes: [
          GoRoute(path: 'collections', builder: (_, _) => const _NeedsLibrary(LibraryPage(initialTab: 1))),
          GoRoute(path: 'templates', builder: (_, _) => const _NeedsLibrary(TemplatesPage())),
        ],
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      GoRoute(
        path: '/viewer',
        builder: (_, _) => const ViewerPage(),
        routes: [GoRoute(path: 'settings', builder: (_, _) => const SettingsPage())],
      ),
      GoRoute(path: '/lab', builder: (_, _) => const LabPage()),
    ],
    redirect: (_, state) {
      final caps = ref.read(capabilitiesProvider);
      return switch (state.matchedLocation) {
        // The menu is the normal landing screen. A saved role is used when the user
        // explicitly selects it from the menu, not to bypass the menu on next launch.
        '/' => null,
        '/camera' when !caps.canCapture => '/',
        final path when path.startsWith('/youtube') && !caps.canUseYoutubeSection => '/',
        '/youtube/live' when !caps.canCaptureYoutube => '/youtube',
        final path when path.startsWith('/live-tag') && !caps.canTagLive => '/',
        final path when path.startsWith('/library') && !caps.hasPersistentLibrary => '/',
        '/lab' when !(kDebugMode && caps.canCapture) => '/',
        _ => null,
      };
    },
  );
  ref.onDispose(router.dispose);
  return router;
});

/// [page] once the library database works on this build; until then (the Web App) a clear notice.
/// After a degraded start the notice says so and offers to retry.
class _NeedsLibrary extends ConsumerWidget {
  const _NeedsLibrary(this.page);

  final Widget page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(libraryStorageAvailableProvider)) return page;
    final l10n = navL10n(context);
    final retry = ref.watch(degradedRetryProvider);
    if (retry != null) return DegradedPage(title: l10n.navLibrary, onRetry: retry);
    return WebPendingPage(title: l10n.navLibrary, message: l10n.webShellLibraryPending);
  }
}
