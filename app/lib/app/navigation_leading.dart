import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/capabilities.dart';

/// Shared navigation controls placed inside each page's own app bar.
/// The back button and the hamburger therefore never float above page controls.
class VincereNavigationLeading extends StatelessWidget {
  const VincereNavigationLeading({super.key, this.prefix, this.showBack = true, this.onBack});

  final Widget? prefix;
  final bool showBack;
  final VoidCallback? onBack;

  static const _items = <(String, String, IconData)>[
    ('/', 'Menú principal', Icons.home_outlined),
    ('/camera', 'Cámara', Icons.videocam_outlined),
    ('/viewer', 'Repetición', Icons.replay),
    ('/youtube', 'YouTube', Icons.smart_display_outlined),
    ('/library', 'Biblioteca', Icons.video_library_outlined),
    ('/teams', 'Equipos y jugadores', Icons.groups_outlined),
    ('/profile', 'Perfil', Icons.account_circle_outlined),
    ('/settings', 'Configuración', Icons.settings_outlined),
  ];

  /// Entries this platform cannot run (Camera and YouTube are Android-only) are not offered.
  static bool _available(String path) {
    final caps = Capabilities.current;
    return switch (path) {
      '/camera' => caps.canCapture,
      '/youtube' => caps.canUseYoutube,
      '/library' => caps.hasPersistentLibrary,
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final showBackButton = showBack;
    return SizedBox(
      width: 104,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (prefix != null) prefix!,
        if (prefix == null && showBackButton)
          IconButton(
            tooltip: 'Volver',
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
        PopupMenuButton<String>(
          tooltip: 'Abrir navegación',
          icon: const Icon(Icons.menu),
          onSelected: (path) => GoRouter.of(context).go(path),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          itemBuilder: (context) => [
            for (final item in _items.where((item) => _available(item.$1)))
              PopupMenuItem<String>(
                value: item.$1,
                height: 48,
                child: Row(children: [
                  Icon(item.$3, size: 24),
                  const SizedBox(width: 14),
                  Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
          ],
        ),
      ]),
    );
  }
}
