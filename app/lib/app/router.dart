import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/capabilities.dart';
import 'app_drawer.dart' show kClubRoute;
import '../features/camera/camera_page.dart';
import '../features/club/presentation/club_management_page.dart';
import '../features/lab/lab_page.dart';
import '../features/library/presentation/library_page.dart';
import '../features/library/presentation/templates_page.dart';
import '../features/role/role_gate_page.dart';
import '../features/profile/profile_page.dart';
import '../features/settings/settings_page.dart';
import '../features/teams/teams_page.dart';
import '../features/viewer/viewer_page.dart';
import '../features/youtube_live/youtube_live_page.dart';
import '../features/youtube_live/youtube_section_page.dart';
import '../features/youtube_live/youtube_finished_video_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const RoleGatePage()),
      GoRoute(path: '/camera', builder: (_, _) => const CameraPage()),
      GoRoute(
        path: '/youtube',
        builder: (_, _) => const YoutubeSectionPage(),
        routes: [
          GoRoute(path: 'live', builder: (_, _) => const YoutubeLivePage()),
          GoRoute(path: 'finished', builder: (_, _) => const YoutubeFinishedVideoPage()),
        ],
      ),
      GoRoute(path: kClubRoute, builder: (_, _) => const ClubManagementPage()),
      GoRoute(path: '/teams', builder: (_, _) => const TeamsPage()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(
        path: '/library',
        builder: (_, _) => const LibraryPage(),
        routes: [
          GoRoute(path: 'collections', builder: (_, _) => const LibraryPage(initialTab: 1)),
          GoRoute(path: 'templates', builder: (_, _) => const TemplatesPage()),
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
        final path when path.startsWith('/youtube') && !caps.canUseYoutube => '/',
        final path when path.startsWith('/library') && !caps.hasPersistentLibrary => '/',
        '/lab' when !(kDebugMode && caps.canCapture) => '/',
        _ => null,
      };
    },
  );
  ref.onDispose(router.dispose);
  return router;
});
