/// Placing marks on the video: synchronizing a live match with it, and fine tuning one mark.
library;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import '../library/data/library_database.dart';
import 'youtube_player.dart';
import 'youtube_projects.dart';
import 'youtube_url.dart';

/// Where the instant of [mark] falls in the video, before margins and fine tuning (may be negative).
int markBaseMs(LinkedMomentRow mark, AnalysisProjectRow project) =>
    (mark.instantMs ?? mark.startMs) +
    (mark.sourceType == liveSourceType ? videoShiftOf(project, mark.period ?? 1) : 0);

/// Gives a mark from before projects the instant and margins it did not have.
LinkedMomentRow _withInstant(LinkedMomentRow m) => m.instantMs != null
    ? m
    : m.copyWith(instantMs: Value(m.startMs), preMs: const Value(0), postMs: Value(m.endMs - m.startMs));

/// Changes the video of a project (null anchors: it has to be synchronized again) keeping the marks.
Future<void> linkProjectVideo(AnalysisRepository repo, AnalysisProjectRow stale, String videoId) async {
  // The caller's row is from before the dialog: another screen or the sync may have changed it.
  final project = await repo.project(stale.id);
  if (project == null || project.videoId == videoId) return;
  final now = DateTime.now();
  await repo.upsertProject(withoutAnchors(project).copyWith(
    videoId: Value(videoId),
    url: Value(youtubeUrl(videoId)),
    lastPositionMs: const Value(null),
    updatedAt: now,
  ));
  if (periodAnchorsOf(project).isEmpty) return;
  for (final mark in await repo.marks(project.id)) {
    await repo.upsertMark(mark.copyWith(updatedAt: now));
  }
}

/// Asks for the YouTube link of a live match; null when cancelled.
Future<String?> askVideoLink(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _LinkDialog());

class _LinkDialog extends StatefulWidget {
  const _LinkDialog();

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _link = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _submit() {
    final id = youtubeVideoId(_link.text);
    if (id == null) {
      setState(() => _error = AppLocalizations.of(context).webYtInvalidLink);
    } else {
      Navigator.pop(context, id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.ytsyncLink),
      content: TextField(
        key: const ValueKey('ytsync-link-field'),
        controller: _link,
        autofocus: true,
        autocorrect: false,
        keyboardType: TextInputType.url,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(helperText: l10n.ytsyncLinkHint, helperMaxLines: 3, errorText: _error, errorMaxLines: 3),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.ytpCancel)),
        FilledButton(key: const ValueKey('ytsync-link-ok'), onPressed: _submit, child: Text(l10n.ytsyncLinkButton)),
      ],
    );
  }
}

/// Synchronization of a live project: link the video, say whether it has cuts, then mark where the
/// match (or each of its periods) starts in it.
class YoutubeSyncPanel extends ConsumerWidget {
  const YoutubeSyncPanel({super.key, required this.project, required this.marks, required this.player});

  final AnalysisProjectRow project;
  final List<LinkedMomentRow> marks;
  final YoutubePlayer? player;

  Future<void> _link(BuildContext context, WidgetRef ref) async {
    final videoId = await askVideoLink(context);
    final repo = ref.read(analysisRepositoryProvider);
    if (videoId != null && repo != null) await linkProjectVideo(repo, project, videoId);
  }

  Future<void> _setMode(WidgetRef ref, VideoSyncMode mode) async {
    HapticFeedback.selectionClick();
    await ref.read(analysisRepositoryProvider)?.applyAnchors(project.id, mode: mode);
  }

  /// Takes the current video position as the start of period [period].
  Future<void> _sync(BuildContext context, WidgetRef ref, int period) async {
    final repo = ref.read(analysisRepositoryProvider);
    final player = this.player;
    if (repo == null || player == null || !player.ready) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final position = player.positionMs;
    var reset = false;
    if (period == 1 && project.anchorFirstMs != null) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.ytsyncResync),
          content: Text(l10n.ytsyncResyncBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.ytpCancel)),
            TextButton(
              key: const ValueKey('ytsync-reset'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.ytsyncResyncReset),
            ),
            FilledButton(
              key: const ValueKey('ytsync-keep'),
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.ytsyncResyncKeep),
            ),
          ],
        ),
      );
      if (choice == null) return;
      reset = choice;
    }
    HapticFeedback.mediumImpact();
    await repo.applyAnchors(project.id, anchors: {period: position}, resetAdjust: reset);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.ytsyncDone)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    Widget body(List<Widget> children) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        );

    if (project.videoId == null) {
      return body([
        Text(l10n.ytpNoVideo, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('ytsync-link'),
          onPressed: project.isMatchActive ? null : () => _link(context, ref),
          icon: const Icon(Icons.link_rounded),
          label: Text(l10n.ytsyncLink),
        ),
      ]);
    }
    final player = this.player;
    if (player == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final ready = player.ready && player.errorCode == null;
        final first = project.anchorFirstMs;
        final mode = videoSyncModeOf(project);
        final duration = ready ? player.durationMs : 0;
        final outside = first == null || duration <= 0
            ? 0
            : marks.where((m) {
                final w = resolveMarkWindow(m, project, durationMs: duration);
                return w.endMs - w.startMs < kMinClipMs;
              }).length;
        final anchors = periodAnchorsOf(project);
        // Before the kickoff there is still the first period to place.
        final started = [for (final p in matchPeriodsOf(project)) p.n];
        final periods = started.isEmpty ? const [1] : started;
        const tall = Size(48, 48);
        Widget periodRow(int n) {
          final at = anchors[n];
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  at == null ? l10n.ytsyncModePeriodPending(n) : l10n.ytsyncModePeriodAt(n, markTime(at)),
                  style: theme.textTheme.titleSmall,
                ),
                FilledButton.tonal(
                  key: ValueKey('ytsync-period-$n'),
                  style: FilledButton.styleFrom(minimumSize: tall),
                  onPressed: ready ? () => _sync(context, ref, n) : null,
                  child: Text(l10n.ytsyncModePeriodHere(n)),
                ),
              ],
            ),
          );
        }

        return body([
          Text(l10n.ytsyncModeLabel, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          SegmentedButton<VideoSyncMode>(
            key: const ValueKey('ytsync-mode'),
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(minimumSize: tall),
            segments: [
              ButtonSegment(value: VideoSyncMode.single, label: Text(l10n.ytsyncModeSingle)),
              ButtonSegment(value: VideoSyncMode.perPeriod, label: Text(l10n.ytsyncModePerPeriod)),
            ],
            selected: {mode},
            onSelectionChanged: (values) => _setMode(ref, values.first),
          ),
          const SizedBox(height: 4),
          Text(
            mode == VideoSyncMode.single ? l10n.ytsyncModeSingleHint : l10n.ytsyncModePerPeriodHint,
            style: muted,
          ),
          const SizedBox(height: 8),
          if (mode == VideoSyncMode.perPeriod) ...[
            if (first == null) Text(l10n.ytsyncModeFirstRequired, style: muted),
            if (!ready) Text(l10n.ytsyncPlayerNotReady, style: muted),
            for (final n in periods) periodRow(n),
            if (first != null) ...[
              const SizedBox(height: 8),
              for (final n in periods)
                if (anchors[n] == null) Text(l10n.ytsyncModeMissingAnchor(n), style: muted),
              Text(l10n.ytsyncReview, style: muted),
            ],
          ] else if (first == null) ...[
            Text(l10n.ytsyncInstruction, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(ready ? l10n.ytsyncSeekHint : l10n.ytsyncPlayerNotReady, style: muted),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const ValueKey('ytsync-start'),
              style: FilledButton.styleFrom(minimumSize: tall),
              onPressed: ready ? () => _sync(context, ref, 1) : null,
              icon: const Icon(Icons.sync_rounded),
              label: Text(l10n.ytsyncStartHere),
            ),
          ] else ...[
            Text(l10n.ytsyncStartAt(markTime(first)), style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(l10n.ytsyncReview, style: muted),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('ytsync-resync'),
                style: TextButton.styleFrom(minimumSize: tall),
                onPressed: ready ? () => _sync(context, ref, 1) : null,
                child: Text(l10n.ytsyncResync),
              ),
            ),
          ],
          if (first != null) ...[
            if (ready && duration <= 0) Text(l10n.ytsyncLiveStream, style: muted),
            if (outside > 0)
              Text(
                l10n.ytsyncOutOfRangeCount(outside),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
          ],
        ]);
      },
    );
  }
}

/// Fine tuning of one mark against the video.
class YoutubeMarkTuner extends ConsumerWidget {
  const YoutubeMarkTuner({
    super.key,
    required this.project,
    required this.mark,
    required this.player,
    required this.onClose,
  });

  final AnalysisProjectRow project;
  final LinkedMomentRow mark;
  final YoutubePlayer player;
  final VoidCallback onClose;

  Future<void> _save(WidgetRef ref, LinkedMomentRow changed) async {
    HapticFeedback.selectionClick();
    await ref.read(analysisRepositoryProvider)?.upsertMark(changed.copyWith(updatedAt: DateTime.now()));
  }

  Future<void> _nudge(WidgetRef ref, int seconds) {
    final m = _withInstant(mark);
    return _save(ref, m.copyWith(adjustMs: Value((m.adjustMs ?? 0) + seconds * 1000)));
  }

  Future<void> _useCurrent(WidgetRef ref) {
    final m = _withInstant(mark);
    return _save(ref, m.copyWith(adjustMs: Value(player.positionMs - markBaseMs(m, project))));
  }

  Future<void> _setStart(WidgetRef ref) async {
    final m = _withInstant(mark);
    final at = markBaseMs(m, project) + (m.adjustMs ?? 0);
    final pre = at - player.positionMs;
    if (pre + (m.postMs ?? 0) < kMinClipMs) return;
    await _save(ref, m.copyWith(preMs: Value(pre)));
  }

  Future<void> _setEnd(WidgetRef ref) async {
    final m = _withInstant(mark);
    final at = markBaseMs(m, project) + (m.adjustMs ?? 0);
    final post = player.positionMs - at;
    if (post + (m.preMs ?? 0) < kMinClipMs) return;
    await _save(ref, m.copyWith(postMs: Value(post)));
  }

  /// The video shows this mark right now: every mark is placed from here.
  Future<void> _hereIs(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(analysisRepositoryProvider);
    if (repo == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final done = AppLocalizations.of(context).ytsyncDone;
    final instant = mark.instantMs ?? mark.startMs;
    // With cuts, the period of the mark gets its own anchor; else the first one places everything.
    var period = 1, sinceKickoff = 0;
    final kickoff = project.kickoffEpochMs;
    if (videoSyncModeOf(project) == VideoSyncMode.perPeriod && project.anchorFirstMs != null && kickoff != null) {
      final own = matchPeriodsOf(project).where((p) => p.n == mark.period).firstOrNull;
      if (own != null && own.n > 1) {
        period = own.n;
        sinceKickoff = own.startEpochMs - kickoff;
      }
    }
    HapticFeedback.mediumImpact();
    await repo.applyAnchors(project.id, anchors: {period: player.positionMs - instant + sinceKickoff});
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final live = mark.sourceType == liveSourceType;
    final placed = !live || project.anchorFirstMs != null;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final ready = player.ready && player.errorCode == null;
        final duration = ready ? player.durationMs : 0;
        final window = resolveMarkWindow(mark, project, durationMs: duration);
        Widget button(String key, String label, VoidCallback? onPressed) => FilledButton.tonal(
              key: ValueKey('ytsync-$key'),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: ready ? onPressed : null,
              child: Text(label),
            );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: GroupedSection(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(l10n.ytsyncFineTune, style: theme.textTheme.titleSmall)),
                  IconButton(
                    key: const ValueKey('ytsync-close'),
                    tooltip: l10n.ytxClose,
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ]),
                if (placed) ...[
                  Text(l10n.ytsyncClipRange(markTime(window.startMs), markTime(window.endMs))),
                  if (window.endMs - window.startMs < kMinClipMs)
                    Text(l10n.ytsyncOutOfRange, style: TextStyle(color: theme.colorScheme.error)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    button('back5', l10n.ytsyncBack(5), () => _nudge(ref, -5)),
                    button('back1', l10n.ytsyncBack(1), () => _nudge(ref, -1)),
                    button('forward1', l10n.ytsyncForward(1), () => _nudge(ref, 1)),
                    button('forward5', l10n.ytsyncForward(5), () => _nudge(ref, 5)),
                    button('current', l10n.ytsyncUseCurrent, () => _useCurrent(ref)),
                    button('set-start', l10n.ytsyncSetStart, () => _setStart(ref)),
                    button('set-end', l10n.ytsyncSetEnd, () => _setEnd(ref)),
                  ]),
                ] else
                  Text(l10n.ytsyncPending),
                if (live) ...[
                  const SizedBox(height: 8),
                  Text(l10n.ytsyncHereIsHint, style: theme.textTheme.bodySmall),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: button('here', l10n.ytsyncHereIs, () => _hereIs(context, ref)),
                  ),
                ],
              ]),
            ),
          ]),
        );
      },
    );
  }
}
