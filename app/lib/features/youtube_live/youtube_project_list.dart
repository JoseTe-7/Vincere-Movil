import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import '../teams/team_catalog.dart';
import 'youtube_projects.dart';

/// "Continue a saved project": the latest three, or all of them. Empty without a library.
class YoutubeProjectList extends ConsumerStatefulWidget {
  const YoutubeProjectList({super.key});

  static const collapsed = 3;

  @override
  ConsumerState<YoutubeProjectList> createState() => _YoutubeProjectListState();
}

class _YoutubeProjectListState extends ConsumerState<YoutubeProjectList> {
  bool _all = false;

  @override
  void initState() {
    super.initState();
    // Marks saved before projects existed (or received from an older app) get theirs.
    ref.read(analysisRepositoryProvider)?.ensureProjectsForOrphans().catchError((Object e) {
      debugPrint('Could not recover projects: $e');
      return 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (ref.watch(analysisRepositoryProvider) == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(l10n.ytpLibraryUnavailable, textAlign: TextAlign.center),
      );
    }
    final projects = ref.watch(analysisProjectsProvider).value;
    if (projects == null) return const SizedBox.shrink();
    final teams = {for (final t in ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[]) t.id: t.name};
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag());
    final shown = _all ? projects : projects.take(YoutubeProjectList.collapsed).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader.editorial(_all ? l10n.ytpAllTitle : l10n.ytpContinueTitle),
      if (projects.isEmpty)
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(l10n.ytpNoProjects)),
      for (final summary in shown) ...[
        FlatListRow(
          key: ValueKey('ytp-project-${summary.project.id}'),
          icon: summary.project.kind == AnalysisKind.live ? Icons.sports_handball_rounded : Icons.smart_display_outlined,
          title: summary.project.title,
          titleMaxLines: 2,
          meta: [
            teams[summary.project.teamId] ?? l10n.ytpNoTeam,
            l10n.ytpMarkCount(summary.markCount),
            date.format(summary.project.updatedAt),
          ],
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openYoutubeProject(context, summary.project.id, liveInProgress: summary.project.isMatchActive),
        ),
        const FlatDivider(),
      ],
      if (projects.length > YoutubeProjectList.collapsed)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('ytp-see-all'),
              onPressed: () => setState(() => _all = !_all),
              child: Text(_all ? l10n.ytpSeeLess : l10n.ytpSeeAll),
            ),
          ),
        ),
    ]);
  }
}
