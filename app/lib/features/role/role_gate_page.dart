import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/capabilities.dart';
import '../../l10n/app_localizations.dart';
import 'role.dart';
import 'package:vincere_handball/app/theme.dart';

class RoleGatePage extends ConsumerWidget {
  const RoleGatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final caps = ref.watch(capabilitiesProvider);
    final theme = Theme.of(context);
    final text = theme.textTheme;

    Future<void> choose(AppRole role) async {
      await ref.read(roleProvider.notifier).select(role);
      if (context.mounted) context.go('/${role.name}');
    }

    final palette = VincerePalette.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth = constraints.maxWidth > 860 ? 860.0 : constraints.maxWidth;
              final innerWidth = contentWidth - 44;
              final columns = innerWidth >= 576 ? 2 : 1;
              final gap = 14.0;
              final tileWidth = (innerWidth - gap * (columns - 1)) / columns;
              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: contentWidth),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: palette.heroColors,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: palette.heroBorder.withValues(alpha: .65)),
                          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 22, offset: Offset(0, 10))],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: palette.heroSurface.withValues(alpha: .55),
                                borderRadius: BorderRadius.circular(19),
                              ),
                              child: Image.asset('assets/branding/vincere_mark.png', fit: BoxFit.contain),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('VincereHandball', style: text.headlineSmall?.copyWith(color: palette.onHero, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                                  const SizedBox(height: 5),
                                  Text(l10n.brandTagline, style: text.labelMedium?.copyWith(color: const Color(0xFF8EDCFF), fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text(l10n.roleGateTitle, style: text.titleLarge?.copyWith(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(l10n.roleGateSubtitle, style: text.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          if (caps.canCapture)
                            _DashboardTile(
                              width: tileWidth,
                              icon: Icons.videocam_rounded,
                              title: l10n.roleCamera,
                              subtitle: l10n.roleCameraDescription,
                              accent: const Color(0xFF22B8D6),
                              onTap: () => choose(AppRole.camera),
                            ),
                          _DashboardTile(
                            width: tileWidth,
                            icon: Icons.play_circle_fill_rounded,
                            title: l10n.roleViewer,
                            subtitle: l10n.roleViewerDescription,
                            accent: const Color(0xFF8878F8),
                            onTap: () => choose(AppRole.viewer),
                          ),
                          if (caps.canUseYoutube)
                            _DashboardTile(
                              width: tileWidth,
                              icon: Icons.smart_display_rounded,
                              title: 'YouTube',
                              subtitle: 'Directos y vídeos terminados',
                              accent: const Color(0xFFFF6268),
                              onTap: () => context.push('/youtube'),
                            ),
                          if (caps.hasPersistentLibrary)
                            _DashboardTile(
                              width: tileWidth,
                              icon: Icons.video_library_rounded,
                              title: l10n.roleLibrary,
                              subtitle: 'Entrenamientos, clips y exportaciones',
                              accent: const Color(0xFF38C7A5),
                              onTap: () => context.push('/library'),
                            ),
                          _DashboardTile(
                            width: tileWidth,
                            icon: Icons.groups_rounded,
                            title: 'Equipos y jugadores',
                            subtitle: 'Plantillas y catálogo de equipo',
                            accent: const Color(0xFFFFB454),
                            onTap: () => context.push('/teams'),
                          ),
                          _DashboardTile(
                            width: tileWidth,
                            icon: Icons.account_circle_rounded,
                            title: 'Usuario / Perfil',
                            subtitle: 'Datos de usuario y conexión con Drive',
                            accent: const Color(0xFF55A9F5),
                            onTap: () => context.push('/profile'),
                          ),
                          _DashboardTile(
                            width: tileWidth,
                            icon: Icons.settings_rounded,
                            title: 'Configuración',
                            subtitle: 'Preferencias de grabación, biblioteca y exportación',
                            accent: const Color(0xFF8EDCFF),
                            onTap: () => context.push('/settings'),
                          ),
                        ],
                      ),
                      if (kDebugMode && caps.canCapture) ...[
                        const SizedBox(height: 20),
                        Align(
                          alignment: Alignment.center,
                          child: TextButton.icon(
                            icon: const Icon(Icons.science_outlined),
                            label: Text(l10n.labEntry),
                            onPressed: () => context.push('/lab'),
                            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.width,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VincerePalette.of(context);
    return SizedBox(
      width: width,
      height: 116,
      child: Material(
        color: palette.heroSurface,
        borderRadius: BorderRadius.circular(19),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: accent.withValues(alpha: .48)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: palette.heroColors,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(color: accent.withValues(alpha: .16), borderRadius: BorderRadius.circular(16)),
                  child: Icon(icon, color: accent, size: 29),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: palette.onHero, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.onHeroMuted, height: 1.25)),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: palette.onHeroMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
