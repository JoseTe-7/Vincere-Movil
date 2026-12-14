import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/navigation_leading.dart';
import '../../app/ui_kit.dart';
import '../../core/capabilities.dart';
import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import '../library/data/library_database.dart';
import '../library/library_providers.dart';
import '../library/presentation/library_page.dart' show SessionClipsPage;
import '../playlists/dossier.dart';
import '../profile/analyst_profile.dart';
import '../teams/active_team_provider.dart';
import '../teams/team_catalog.dart';
import 'role.dart';

/// Editorial Home: greeting, active team, map of every tool (Live, Analysis) and recent activity.
/// Reads only public providers (read-only for library and playlists).
class RoleGatePage extends ConsumerWidget {
  const RoleGatePage({super.key});

  static String greeting(AppLocalizations l10n, int hour) => hour < 6
      ? l10n.homeGreetingNight
      : hour < 13
          ? l10n.homeGreetingMorning
          : hour < 21
              ? l10n.homeGreetingAfternoon
              : l10n.homeGreetingNight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final caps = ref.watch(capabilitiesProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final profile = ref.watch(analystProfileProvider);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final activeId = ref.watch(activeTeamProvider)?.id;
    final sessions = ref.watch(libraryEnabledProvider)
        ? (ref.watch(librarySessionsProvider).value ?? const <SessionSummary>[])
        : const <SessionSummary>[];
    final dossiers = [...ref.watch(dossiersProvider)]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // The match whose clock runs on this device, to get back to it in one tap.
    final runningMatch = caps.canTagLive && ref.watch(libraryEnabledProvider)
        ? (ref.watch(analysisProjectsProvider).value ?? const <AnalysisProjectSummary>[])
            .map((s) => s.project)
            .where((p) =>
                p.kind == AnalysisKind.live && p.isMatchActive && p.ownerDeviceId == ref.read(analysisDeviceIdProvider))
            .firstOrNull
        : null;

    Future<void> choose(AppRole role) async {
      await ref.read(roleProvider.notifier).select(role);
      if (context.mounted) context.go('/${role.name}');
    }

    final latest = sessions.isEmpty ? null : sessions.first;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(greeting(l10n, DateTime.now().hour),
            key: const Key('home-greeting'),
            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -.4)),
        const SizedBox(height: 2),
        Text(profile.authorLabel, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        PickerField<String>(
          key: const Key('home-active-team'),
          label: l10n.navActiveTeam,
          title: l10n.navActiveTeam,
          placeholder: teams.isEmpty ? l10n.homeNoTeams : l10n.homeSelectTeam,
          enabled: teams.isNotEmpty,
          searchable: teams.length > 8,
          selected: activeId,
          items: [for (final t in teams) PickerItem<String>(value: t.id, label: t.name, icon: Icons.groups_outlined)],
          onChanged: (id) => ref.read(activeTeamIdProvider.notifier).select(id),
        ),
        if (runningMatch != null) ...[
          const SizedBox(height: 4),
          AppListRow(
            key: const Key('home-live-resume'),
            icon: Icons.timer_rounded,
            title: l10n.livetagResumeBanner(runningMatch.title),
            subtitle: l10n.livetagResume,
            trailing: Icon(Icons.chevron_right_rounded, color: scheme.outline),
            divider: false,
            onTap: () => context.push('/live-tag/${runningMatch.id}'),
          ),
        ],
        if (latest != null) ...[
          const SizedBox(height: 4),
          AppListRow(
            key: const Key('home-last-session'),
            icon: Icons.history_rounded,
            title: l10n.homeLastSession,
            subtitle: '${latest.session.name} · ${_when(latest.session.startedAt)}',
            trailing: Icon(Icons.chevron_right_rounded, color: scheme.outline),
            divider: false,
            onTap: () => Navigator.of(context).push(SessionClipsPage.route(latest.session)),
          ),
        ],
      ]),
    );

    Widget tool(Key key, IconData icon, String title, String description, VoidCallback onTap, {bool divider = true}) =>
        AppListRow(
          key: key,
          icon: icon,
          title: title,
          subtitle: description,
          trailing: Icon(Icons.chevron_right_rounded, color: scheme.outline),
          divider: divider,
          onTap: onTap,
        );

    Widget block(String title, List<Widget> rows) => rows.isEmpty
        ? const SizedBox.shrink()
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionHeader.editorial(title),
            ...rows,
          ]);

    List<Widget> withDividers(List<Widget Function(bool divider)> builders) =>
        [for (var i = 0; i < builders.length; i++) builders[i](i < builders.length - 1)];

    final liveBlock = block(l10n.homeSectionLive, withDividers([
      if (caps.canCapture)
        (d) => tool(const Key('home-tool-camera'), Icons.videocam_rounded, l10n.roleCamera, l10n.roleCameraDescription,
            () => choose(AppRole.camera), divider: d),
      (d) => tool(
          const Key('home-tool-viewer'),
          Icons.sensors_rounded,
          caps.connectsByRelayOnly ? l10n.webConnectTitle : l10n.roleViewer,
          caps.connectsByRelayOnly ? l10n.webConnectDescription : l10n.roleViewerDescription,
          () => choose(AppRole.viewer), divider: d),
      if (caps.canUseYoutubeSection)
        (d) => tool(
            const Key('home-tool-youtube'),
            Icons.smart_display_rounded,
            caps.canCaptureYoutube ? 'YouTube Live' : 'YouTube',
            caps.canCaptureYoutube ? l10n.homeYoutubeDescription : l10n.webShellYoutubeDescription,
            () => context.push('/youtube'),
            divider: d),
      if (caps.canTagLive)
        (d) => tool(const Key('home-tool-livetag'), Icons.timer_outlined, l10n.livetagNav, l10n.livetagNavDescription,
            () => context.push('/live-tag'), divider: d),
    ]));

    final analysisBlock = block(l10n.homeSectionAnalysis, withDividers([
      if (caps.hasPersistentLibrary)
        (d) => tool(const Key('home-tool-library'), Icons.video_library_outlined, l10n.roleLibrary,
            l10n.homeLibraryDescription, () => context.push('/library'), divider: d),
      if (caps.hasPersistentLibrary)
        (d) => tool(const Key('home-tool-collections'), Icons.playlist_play_rounded, l10n.homeCollections,
            l10n.homeCollectionsDescription, () => context.push('/library/collections'), divider: d),
      (d) => tool(const Key('home-tool-teams'), Icons.groups_outlined, l10n.navTeams, l10n.homeTeamsDescription,
          () => context.push('/teams'), divider: d),
      if (caps.hasPersistentLibrary)
        (d) => tool(const Key('home-tool-templates'), Icons.sell_outlined, l10n.libraryTemplatesTitle,
            l10n.homeTemplatesDescription, () => context.push('/library/templates'), divider: d),
    ]));

    final recent = <_Recent>[
      for (final s in sessions.take(5))
        _Recent(
          date: s.session.startedAt,
          title: s.session.name,
          subtitle: '${_typeLabel(l10n, s.session.type)} · ${l10n.homeClipCount(s.clipCount)} · ${_when(s.session.startedAt)}',
          icon: switch (s.session.type) {
            SessionType.match => Icons.sports_handball_rounded,
            SessionType.training => Icons.fitness_center_rounded,
            SessionType.other => Icons.video_library_rounded,
          },
          onTap: () => Navigator.of(context).push(SessionClipsPage.route(s.session)),
        ),
      for (final d in dossiers.take(5))
        _Recent(
          date: d.createdAt,
          title: d.name,
          subtitle: '${l10n.homePlaylist} · ${l10n.homeClipCount(d.items.length)} · ${_when(d.createdAt)}',
          icon: Icons.playlist_play_rounded,
          onTap: () => context.push('/library/collections'),
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));
    final shown = recent.take(5).toList();

    final recentSection = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader.editorial(
        l10n.homeRecentActivity,
        trailing: caps.hasPersistentLibrary
            ? TextButton(onPressed: () => context.push('/library'), child: Text(l10n.homeSeeAll))
            : null,
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(children: [
            Icon(Icons.inbox_outlined, color: scheme.outline),
            const SizedBox(width: 12),
            Expanded(
              child: Text(l10n.homeEmptyActivity,
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            ),
          ]),
        )
      else
        for (var i = 0; i < shown.length; i++)
          AppListRow(
            icon: shown[i].icon,
            title: shown[i].title,
            subtitle: shown[i].subtitle,
            divider: i < shown.length - 1,
            onTap: shown[i].onTap,
          ),
    ]);

    final tools = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [liveBlock, analysisBlock]);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        leadingWidth: 104,
        leading: const VincereNavigationLeading(showBack: false),
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset('assets/branding/vincere_mark.png', width: 22, height: 22, fit: BoxFit.contain),
          const SizedBox(width: 8),
          Flexible(
            child: Text('VincereHandball',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 720;
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  header,
                  const SizedBox(height: 16),
                  if (wide)
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(flex: 3, child: tools),
                      Expanded(flex: 2, child: recentSection),
                    ])
                  else ...[
                    tools,
                    recentSection,
                  ],
                  if (kDebugMode && caps.canCapture)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Center(
                        child: TextButton.icon(
                          icon: const Icon(Icons.science_outlined),
                          label: Text(l10n.labEntry),
                          onPressed: () => context.push('/lab'),
                          style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  static String _typeLabel(AppLocalizations l10n, SessionType t) => switch (t) {
        SessionType.match => l10n.homeSessionMatch,
        SessionType.training => l10n.homeSessionTraining,
        SessionType.other => l10n.homeSessionOther,
      };

  static String _when(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }
}

class _Recent {
  const _Recent({required this.date, required this.title, required this.subtitle, required this.icon, required this.onTap});
  final DateTime date;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
}
