import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/theme.dart';

/// Entry point for the two independent YouTube workflows.
class YoutubeSectionPage extends StatelessWidget {
  const YoutubeSectionPage({super.key});

  static const _red = Color(0xFFFF6268);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: const VincereNavigationLeading(),
          leadingWidth: 104,
          title: const Text('YouTube'),
        ),
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            _YoutubeOption(
              icon: Icons.live_tv_rounded,
              title: 'Directo de YouTube',
              description: 'Conéctate a un directo y guarda jugadas mientras se emite.',
              accent: _red,
              onTap: () => context.push('/youtube/live'),
            ),
            const SizedBox(height: 14),
            _YoutubeOption(
              icon: Icons.video_library_rounded,
              title: 'Vídeo terminado de YouTube',
              description: 'Introduce la URL de un vídeo, revísalo a distintas velocidades y crea cortes etiquetados.',
              accent: const Color(0xFF38C7A5),
              onTap: () => context.push('/youtube/finished'),
            ),
          ],
        ),
      );
}

class _YoutubeOption extends StatelessWidget {
  const _YoutubeOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VincerePalette.of(context);
    return Material(
        color: palette.heroSurface,
        borderRadius: BorderRadius.circular(19),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 116),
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
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: accent, size: 29),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: palette.onHero,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.onHeroMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: palette.onHeroMuted),
              ],
            ),
          ),
        ),
    );
  }
}
