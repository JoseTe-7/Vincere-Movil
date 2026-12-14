import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'youtube_media_gateway.dart';
import 'youtube_project_list.dart';
import 'youtube_web_page.dart';

/// Entry point for the two independent YouTube workflows.
class YoutubeSectionPage extends ConsumerStatefulWidget {
  const YoutubeSectionPage({super.key});

  @override
  ConsumerState<YoutubeSectionPage> createState() => _YoutubeSectionPageState();
}

class _YoutubeSectionPageState extends ConsumerState<YoutubeSectionPage> {
  @override
  void initState() {
    super.initState();
    if (ref.read(capabilitiesProvider).canCaptureYoutube && !YoutubeNativeUse.downloading) {
      ref.read(youtubeMediaGatewayProvider).deleteStaleDownloads().catchError((Object e) {
        debugPrint('Could not clean old downloads: $e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final hero = VincerePalette.of(context).heroSurface;
    // Accents live on the always-dark hero cards, so they are lightness-adjusted for contrast there.
    final liveAccent = AppTheme.readableOn(hero, scheme.error);
    final finishedAccent = AppTheme.readableOn(hero, scheme.primary);
    return Scaffold(
        appBar: AppBar(
          leading: const VincereNavigationLeading(),
          leadingWidth: 104,
          title: const Text('YouTube'),
        ),
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _YoutubeOption(
              icon: Icons.live_tv_rounded,
              title: l10n.l10nFixYtLiveTitle,
              description: l10n.l10nFixYtSectionLiveDesc,
              accent: liveAccent,
              onTap: () => context.push('/youtube/live'),
            ),
            const SizedBox(height: 16),
            _YoutubeOption(
              icon: Icons.video_library_rounded,
              title: l10n.l10nFixYtFinishedTitle,
              description: l10n.l10nFixYtSectionFinishedDesc,
              accent: finishedAccent,
              onTap: () => context.push('/youtube/finished'),
            ),
            const SizedBox(height: 16),
            _YoutubeOption(
              key: const ValueKey('ytp-mark-video'),
              icon: Icons.bookmarks_rounded,
              title: l10n.ytpSectionMarkTitle,
              description: l10n.ytpSectionMarkDesc,
              accent: finishedAccent,
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const YoutubeWebPage())),
            ),
            const SizedBox(height: 8),
            const YoutubeProjectList(),
          ],
        ),
      );
  }
}

class _YoutubeOption extends StatelessWidget {
  const _YoutubeOption({
    super.key,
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
    return Semantics(
      button: true,
      label: '$title. $description',
      excludeSemantics: true,
      child: Material(
        color: palette.heroSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 116),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: palette.onHeroMuted.withValues(alpha: .24)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: palette.heroColors,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
                const SizedBox(width: 16),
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
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 4),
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
      ),
    );
  }
}
