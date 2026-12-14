import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/capabilities.dart';
import '../l10n/app_localizations.dart';
import 'app_drawer.dart';
import 'ui_kit.dart';

/// Localizations for navigation chrome. Tolerates hosts without the app delegates (embedding, bare
/// tests) by falling back to Spanish instead of throwing.
AppLocalizations navL10n(BuildContext context) =>
    Localizations.of<AppLocalizations>(context, AppLocalizations) ?? lookupAppLocalizations(const Locale('es'));

/// Shared navigation controls placed inside each page's own app bar.
/// The back button and the hamburger therefore never float above page controls.
class VincereNavigationLeading extends StatelessWidget {
  const VincereNavigationLeading({super.key, this.prefix, this.showBack = true, this.onBack});

  final Widget? prefix;
  final bool showBack;
  final VoidCallback? onBack;

  /// Every destination (path, icon), before platform filtering. Labels come from l10n.
  static const allDestinations = <(String, IconData)>[
    ('/', Icons.home_outlined),
    ('/camera', Icons.videocam_outlined),
    ('/viewer', Icons.replay),
    ('/youtube', Icons.smart_display_outlined),
    ('/live-tag', Icons.timer_outlined),
    ('/library', Icons.video_library_outlined),
    ('/teams', Icons.groups_outlined),
    ('/profile', Icons.account_circle_outlined),
    ('/settings', Icons.settings_outlined),
  ];

  static String _labelFor(String path, AppLocalizations l10n) => switch (path) {
        '/' => l10n.navHome,
        '/camera' => l10n.navCamera,
        '/viewer' => l10n.navViewer,
        '/youtube' => l10n.navYoutube,
        '/live-tag' => l10n.livetagNav,
        '/library' => l10n.navLibrary,
        '/teams' => l10n.navTeams,
        '/profile' => l10n.navProfile,
        '/settings' => l10n.navSettings,
        _ => path,
      };

  /// Destinations (path, label, icon) this platform can run; shared with the wide-screen sidebar.
  static List<(String, String, IconData)> destinationsFor(Capabilities caps, AppLocalizations l10n) =>
      [
        for (final item in allDestinations)
          if (_available(item.$1, caps))
            (item.$1, item.$1 == '/viewer' && caps.connectsByRelayOnly ? l10n.webConnectNav : _labelFor(item.$1, l10n), item.$2),
      ];

  /// Entries this platform cannot run (e.g. Camera is Android-only) are not offered.
  static bool _available(String path, Capabilities caps) {
    return switch (path) {
      '/camera' => caps.canCapture,
      '/youtube' => caps.canUseYoutubeSection,
      '/live-tag' => caps.canTagLive,
      '/library' => caps.hasPersistentLibrary,
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = navL10n(context);
    final showBackButton = showBack;
    return SizedBox(
      width: 104,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        ?prefix,
        if (prefix == null && showBackButton)
          IconButton(
            tooltip: l10n.navBack,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.arrow_back),
            onPressed: onBack ?? () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).maybePop();
              } else {
                GoRouter.of(context).go('/');
              }
            },
          ),
        IconButton(
          tooltip: l10n.navOpen,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.menu),
          onPressed: () => _openNavigation(context),
        ),
      ]),
    );
  }

  /// Scaffold drawer when the page has one; otherwise the same navigation list slides in from the
  /// left (see [showAppDrawer]); a bottom action sheet is the last resort without a router.
  Future<void> _openNavigation(BuildContext context) async {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.hasDrawer) {
      scaffold.openDrawer();
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      await showAppDrawer(context);
      return;
    }
    final l10n = navL10n(context);
    final path = await showActionSheet<String>(
      context,
      title: l10n.navTitle,
      items: [
        for (final item in destinationsFor(Capabilities.current, l10n))
          ActionSheetItem<String>(label: item.$2, icon: item.$3, value: item.$1),
      ],
    );
    if (path != null && context.mounted) GoRouter.maybeOf(context)?.go(path);
  }
}
