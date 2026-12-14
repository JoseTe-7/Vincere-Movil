import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation_leading.dart';
import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import 'domain/live_clock.dart';
import 'live_match_controller.dart';
import 'presentation/live_console_view.dart';
import 'presentation/live_setup_view.dart';
import 'presentation/live_summary_view.dart';

/// `/live-tag` (new match) and `/live-tag/:id` (console or summary of [projectId]).
class LiveTagPage extends ConsumerStatefulWidget {
  const LiveTagPage({super.key, this.projectId});

  final String? projectId;

  @override
  ConsumerState<LiveTagPage> createState() => _LiveTagPageState();
}

class _LiveTagPageState extends ConsumerState<LiveTagPage> {
  /// Id whose [LiveMatchNotifier.open] has finished.
  String? _opened;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(LiveTagPage old) {
    super.didUpdateWidget(old);
    if (old.projectId != widget.projectId) _load();
  }

  /// Recovers the journal and opens the match, after the first frame (providers cannot change
  /// while building).
  void _load() {
    final id = widget.projectId;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final match = ref.read(liveMatchProvider.notifier);
      await (id == null ? match.recover() : match.open(id));
      if (mounted) setState(() => _opened = id);
    });
  }

  Widget _message(AppLocalizations l10n, String? text) => Scaffold(
        appBar: AppBar(
          leadingWidth: 104,
          leading: const VincereNavigationLeading(),
          title: Text(l10n.livetagTitle),
        ),
        body: Center(
          child: text == null
              ? const CircularProgressIndicator()
              : Padding(padding: const EdgeInsets.all(24), child: Text(text, textAlign: TextAlign.center)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (ref.watch(analysisRepositoryProvider) == null) return _message(l10n, l10n.livetagLibraryUnavailable);
    final id = widget.projectId;
    final state = ref.watch(liveMatchProvider);
    if (id == null) return const LiveSetupView();
    if (_opened != id) return _message(l10n, null);
    final project = state.project;
    if (project == null || project.id != id || project.kind != AnalysisKind.live) {
      return _message(l10n, l10n.livetagNotFound);
    }
    return livePhase(project) == LivePhase.finished
        ? LiveSummaryView(project: project)
        : LiveConsoleView(key: ValueKey(id), project: project);
  }
}
