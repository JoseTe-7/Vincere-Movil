import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation_leading.dart';
import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../analysis/analysis_providers.dart';
import '../../library/data/library_database.dart' show AnalysisProjectRow;
import '../../teams/active_team_provider.dart';
import '../../teams/team_catalog.dart';
import '../live_match_controller.dart';
import 'live_banner.dart';
import 'take_control.dart';

/// New match form, the match in progress and the previous ones.
class LiveSetupView extends ConsumerStatefulWidget {
  const LiveSetupView({super.key});

  @override
  ConsumerState<LiveSetupView> createState() => _LiveSetupViewState();
}

class _LiveSetupViewState extends ConsumerState<LiveSetupView> {
  final _title = TextEditingController();
  final _opponent = TextEditingController();
  String? _teamId;
  bool _teamPicked = false;
  int _halfMinutes = 30;
  bool _creating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_title.text.isEmpty) {
      final d = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      _title.text = AppLocalizations.of(context).livetagDefaultTitle('${two(d.day)}/${two(d.month)}');
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _opponent.dispose();
    super.dispose();
  }

  Future<void> _create(String? teamId, AnalysisProjectRow? elsewhere) async {
    if (_creating) return;
    setState(() => _creating = true);
    final l10n = AppLocalizations.of(context);
    if (elsewhere != null) {
      final ok = await showConfirmDialog(
        context,
        title: l10n.livetagOtherActiveTitle,
        message: l10n.livetagOtherActiveBody(elsewhere.title),
        confirmLabel: l10n.livetagCreateAnyway,
        cancelLabel: l10n.livetagCancel,
        confirmKey: const Key('live-create-anyway'),
      );
      if (!mounted) return;
      if (!ok) return setState(() => _creating = false);
    }
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final title = _title.text.trim();
    String? id;
    try {
      id = await ref.read(liveMatchProvider.notifier).create(
            title: title.isEmpty ? l10n.livetagTitle : title,
            teamId: teamId,
            opponent: _opponent.text,
            halfDurationMs: _halfMinutes * 60 * 1000,
          );
    } catch (e) {
      debugPrint('Could not create the match: $e');
    }
    if (!mounted) return;
    setState(() => _creating = false);
    if (id == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.livetagCreateFailed)));
    } else {
      router.go('/live-tag/$id');
    }
  }

  Future<void> _takeControl(String id) async {
    final router = GoRouter.of(context);
    if (await confirmTakeControl(context, ref.read(liveMatchProvider.notifier), id)) router.go('/live-tag/$id');
  }

  Future<void> _delete(AnalysisProjectSummary match) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDialog(
      context,
      title: l10n.livetagDeleteTitle,
      message: l10n.livetagDeleteBody(match.markCount),
      confirmLabel: l10n.livetagDeleteConfirm,
      cancelLabel: l10n.livetagCancel,
      danger: true,
    );
    if (ok) await ref.read(liveMatchProvider.notifier).delete(match.project.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final teamId = _teamPicked ? _teamId : ref.watch(activeTeamProvider)?.id;
    final device = ref.read(analysisDeviceIdProvider);
    final matches = [
      for (final m in ref.watch(analysisProjectsProvider).value ?? const <AnalysisProjectSummary>[])
        if (m.project.kind == AnalysisKind.live) m,
    ];
    final state = ref.watch(liveMatchProvider);
    final active = matches
            .where((m) => m.project.isMatchActive && m.project.ownerDeviceId == device)
            .firstOrNull
            ?.project ??
        ((state.project?.isMatchActive ?? false) && state.project!.ownerDeviceId == device ? state.project : null);
    // In progress according to another install (or to this one before a reinstall).
    final elsewhere = [
      for (final m in matches)
        if (m.project.isMatchActive && m.project.ownerDeviceId != device) m.project,
    ];
    const gap = SizedBox(height: 12);

    String date(DateTime d) {
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(d.day)}/${two(d.month)}/${d.year}';
    }

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 104,
        leading: const VincereNavigationLeading(),
        title: Text(l10n.livetagTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(l10n.livetagIntro,
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  gap,
                  if (active != null)
                    LiveBanner(
                      key: const Key('live-resume'),
                      text: l10n.livetagResumeBanner(active.title),
                      actions: [
                        FilledButton(
                          key: const Key('live-resume-button'),
                          onPressed: () => context.go('/live-tag/${active.id}'),
                          child: Text(l10n.livetagResume),
                        ),
                      ],
                    ),
                  for (final other in elsewhere)
                    LiveBanner(
                      key: Key('live-elsewhere-${other.id}'),
                      text: l10n.livetagOtherActiveBanner(other.title),
                      warning: true,
                      actions: [
                        TextButton(
                          onPressed: () => context.go('/live-tag/${other.id}'),
                          child: Text(l10n.livetagOpen),
                        ),
                        TextButton(
                          key: Key('live-take-${other.id}'),
                          onPressed: () => _takeControl(other.id),
                          child: Text(l10n.livetagTakeControl),
                        ),
                      ],
                    ),
                  if (active != null)
                    Text(l10n.livetagOneActive, style: theme.textTheme.bodySmall)
                  else ...[
                    Text(l10n.livetagNewTitle,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    gap,
                    TextField(
                      key: const Key('live-title'),
                      controller: _title,
                      decoration: InputDecoration(labelText: l10n.livetagNameLabel),
                    ),
                    gap,
                    PickerField<String>(
                      key: const Key('live-team'),
                      label: l10n.livetagTeamLabel,
                      selected: teamId,
                      noneLabel: l10n.livetagNoTeam,
                      items: [for (final t in teams) PickerItem(value: t.id, label: t.name)],
                      onChanged: (id) => setState(() {
                        _teamPicked = true;
                        _teamId = id;
                      }),
                    ),
                    gap,
                    TextField(
                      key: const Key('live-opponent'),
                      controller: _opponent,
                      decoration: InputDecoration(labelText: l10n.livetagOpponentLabel),
                    ),
                    gap,
                    Text(l10n.livetagHalfLabel, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      for (final minutes in const [30, 25, 20])
                        ChoiceChip(
                          key: Key('live-half-$minutes'),
                          label: Text(l10n.livetagMinutes(minutes)),
                          selected: _halfMinutes == minutes,
                          onSelected: (_) => setState(() => _halfMinutes = minutes),
                        ),
                    ]),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('live-create'),
                      onPressed: _creating || !state.ready ? null : () => _create(teamId, elsewhere.firstOrNull),
                      child: Text(l10n.livetagCreate),
                    ),
                  ],
                ]),
              ),
              SectionHeader.editorial(l10n.livetagRecent),
              if (matches.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(l10n.livetagNoMatches,
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ),
              for (final (i, m) in matches.indexed) ...[
                if (i > 0) const FlatDivider(indent: 16),
                FlatListRow(
                  key: Key('live-match-${m.project.id}'),
                  title: m.project.title,
                  meta: [
                    m.project.opponent ?? '',
                    l10n.livetagMarkCount(m.markCount),
                    date(m.project.createdAt),
                  ],
                  trailing: IconButton(
                    tooltip: l10n.livetagDelete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(m),
                  ),
                  onTap: () => context.go('/live-tag/${m.project.id}'),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
