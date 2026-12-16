import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/ui_kit.dart';
import '../../../app/vincere_app_bar.dart';
import '../../../core/capabilities.dart';
import '../../../l10n/app_localizations.dart';
import '../../analysis/analysis_providers.dart';
import '../../analysis/presentation/mark_history.dart';
import '../../analysis/presentation/mark_labels.dart';
import '../../data_export/data_export_actions.dart';
import '../../data_export/export_rows.dart';
import '../../library/data/library_database.dart';
import '../../library/library_providers.dart';
import '../../teams/team_catalog.dart';
import '../../viewer/tags/tags.dart';
import '../live_match_controller.dart';

/// The finished match: counts, synchronization with its video, data export and its marks.
class LiveSummaryView extends ConsumerWidget {
  const LiveSummaryView({super.key, required this.project});

  final AnalysisProjectRow project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final match = ref.read(liveMatchProvider.notifier);
    final marks = ref.watch(projectMarksProvider(project.id)).value ?? const <LinkedMomentRow>[];
    final tags = ref.watch(libraryEnabledProvider)
        ? ref.watch(libraryLabelsProvider).value ?? const <String, ViewerTag>{}
        : const <String, ViewerTag>{};
    final players = ref.watch(playerDirectoryProvider);
    final teams = ref.watch(allTeamsProvider).value ?? const <TeamSummary>[];
    final team = teams.where((t) => t.id == project.teamId).firstOrNull?.name ?? '';
    final canSync = ref.watch(capabilitiesProvider).canUseYoutubeSection;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final counts = <String, int>{};
    for (final mark in marks) {
      for (final id in markTagIds(mark.tagIdsJson)) {
        final name = tags[id]?.label(l10n);
        if (name != null) counts[name] = (counts[name] ?? 0) + 1;
      }
    }

    void export(DataExportFormat format) => exportRows(context, ref, name: project.title, format: format, rows: [
          for (final mark in marks)
            () {
              final player = players[markTagIds(mark.playerIdsJson).firstOrNull];
              final video = project.videoId;
              // Recomputed: the stored window may come from a version that only knew two periods.
              final window = resolveMarkWindow(mark, project);
              return ExportRow(
                clipId: mark.id,
                session: project.title,
                sessionDate: project.createdAt,
                team: team,
                opponent: project.opponent ?? '',
                startSeconds: window.startMs / 1000,
                durationSeconds: (window.endMs - window.startMs) / 1000,
                period: markPeriod(mark),
                tags: [
                  for (final id in markTagIds(mark.tagIdsJson))
                    if (tags[id] case final tag?) ExportTag(name: tag.label(l10n), color: tag.color),
                ],
                player: player?.name ?? '',
                number: player?.number,
                rating: markRating(mark.rating)?.label ?? '',
                note: [
                  mark.note ?? mark.title ?? '',
                  if (video != null && project.anchorFirstMs != null)
                    'https://youtu.be/$video?t=${window.startMs ~/ 1000}',
                ].where((s) => s.isNotEmpty).join(' '),
              );
            }(),
        ]);

    Future<void> reopen() async {
      final messenger = ScaffoldMessenger.of(context);
      final ok = await showConfirmDialog(
        context,
        title: l10n.livetagReopenTitle,
        message: l10n.livetagReopenBody,
        confirmLabel: l10n.livetagReopen,
        cancelLabel: l10n.livetagCancel,
        confirmKey: const Key('live-reopen-confirm'),
      );
      if (ok && !await match.reopen()) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.livetagOneActive)));
      }
    }

    Future<void> delete() async {
      final router = GoRouter.of(context);
      final ok = await showConfirmDialog(
        context,
        title: l10n.livetagDeleteTitle,
        message: l10n.livetagDeleteBody(marks.length),
        confirmLabel: l10n.livetagDeleteConfirm,
        cancelLabel: l10n.livetagCancel,
        danger: true,
      );
      if (!ok) return;
      router.go('/live-tag');
      await match.delete(project.id);
    }

    return Scaffold(
      appBar: VincereAppBar(
        title: Text(l10n.livetagSummaryTitle),
        onBack: () => context.go('/live-tag'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(key: const Key('live-summary'), padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(project.title,
                      style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text(
                    [team, project.opponent ?? '', l10n.livetagMarkCount(marks.length)]
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                    style: muted,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('live-sync'),
                    onPressed: canSync ? () => context.push('/youtube/project/${project.id}') : null,
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(l10n.livetagSyncYoutube),
                  ),
                  if (!canSync)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(l10n.livetagSyncUnavailable, style: muted),
                    ),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                    OutlinedButton.icon(
                      key: const Key('live-export-csv'),
                      onPressed: marks.isEmpty ? null : () => export(DataExportFormat.csv),
                      icon: const Icon(Icons.description_outlined),
                      label: Text(l10n.dataExportCsv),
                    ),
                    OutlinedButton.icon(
                      key: const Key('live-export-xml'),
                      onPressed: marks.isEmpty ? null : () => export(DataExportFormat.xml),
                      icon: const Icon(Icons.code),
                      label: Text(l10n.dataExportXml),
                    ),
                  ]),
                ]),
              ),
              if (counts.isNotEmpty) ...[
                SectionHeader(l10n.livetagSummaryByTag),
                for (final e in counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Row(children: [
                      Expanded(child: Text(e.key, style: theme.textTheme.bodyLarge)),
                      Text('${e.value}', style: theme.textTheme.titleMedium),
                    ]),
                  ),
              ],
              SectionHeader(l10n.livetagHistoryTitle),
              MarkHistory(projectId: project.id),
              const SizedBox(height: 16),
              Center(
                child: TextButton.icon(
                  key: const Key('live-reopen'),
                  onPressed: reopen,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: Text(l10n.livetagReopen),
                ),
              ),
              Center(
                child: TextButton.icon(
                  onPressed: delete,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.livetagDelete),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
