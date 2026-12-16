import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../app/ui_kit.dart';
import '../../../app/vincere_app_bar.dart';
import '../../../core/wakelock_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../analysis/analysis_providers.dart';
import '../../analysis/presentation/mark_history.dart';
import '../../analysis/presentation/mark_labels.dart';
import '../../analysis/presentation/mark_pad.dart';
import '../../library/data/library_database.dart';
import '../domain/live_clock.dart';
import '../live_match_controller.dart';
import 'live_banner.dart';
import 'take_control.dart';

/// Clock, phase buttons, marking pad and history of the match in play.
class LiveConsoleView extends ConsumerStatefulWidget {
  const LiveConsoleView({super.key, required this.project});

  final AnalysisProjectRow project;

  @override
  ConsumerState<LiveConsoleView> createState() => _LiveConsoleViewState();
}

class _LiveConsoleViewState extends ConsumerState<LiveConsoleView> with WidgetsBindingObserver {
  /// Only repaints: the time shown is always derived from the stored instants.
  Timer? _ticker;
  final _watch = ClockWatch();
  int? _jumpMs;
  bool _foreground = true;
  bool _keepPlaying = false;
  LinkedMomentRow? _lastMark;
  int _ticks = 0;

  /// Keeps the screen on while the console is open.
  late final WakelockService _wakelock = ref.read(wakelockProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_wakelock.acquire());
    WidgetsBinding.instance.addPostFrameCallback((_) => _observeClock());
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_wakelock.release());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _watch.reset();
    // Leaving notes the time; coming back compares with it.
    _observeClock();
    if (_foreground && mounted) setState(() {});
  }

  /// Not while the running clock check has its own question open.
  void _observeClock() {
    if (mounted && _jumpMs == null) unawaited(_match.observeClock());
  }

  void _tick() {
    if (!mounted || !_foreground || !widget.project.isMatchActive) return;
    final drift = _watch.sample(ref.read(liveNowProvider)(), ref.read(liveMonotonicProvider)());
    if (drift != null) {
      ref.read(liveMatchProvider.notifier).noteClockJump();
      _jumpMs = (_jumpMs ?? 0) + drift;
    }
    // Every five seconds.
    if (++_ticks % 10 == 0) _observeClock();
    setState(() {});
  }

  LiveMatchNotifier get _match => ref.read(liveMatchProvider.notifier);

  Future<void> _kickoff() async {
    unawaited(HapticFeedback.heavyImpact());
    final messenger = ScaffoldMessenger.of(context);
    final busy = AppLocalizations.of(context).livetagOneActive;
    if (!await _match.kickoff() && mounted && ref.read(liveMatchProvider).project?.kickoffEpochMs == null) {
      messenger.showSnackBar(SnackBar(content: Text(busy)));
    }
  }

  Future<void> _finish() async {
    final l10n = AppLocalizations.of(context);
    final count = await _match.markCount();
    if (!mounted) return;
    final ok = await showConfirmDialog(
      context,
      title: l10n.livetagFinishTitle,
      message: l10n.livetagFinishBody(count),
      confirmLabel: l10n.livetagFinishConfirm,
      cancelLabel: l10n.livetagCancel,
      confirmKey: const Key('live-finish-confirm'),
    );
    if (ok) await _match.finish();
  }

  Future<void> _mark(MarkDraft draft) async {
    final row = await _match.mark(draft);
    if (row != null && mounted) setState(() => _lastMark = row);
  }

  Future<void> _undo() async {
    unawaited(HapticFeedback.selectionClick());
    await _match.undo(_lastMark?.id);
    if (mounted) setState(() => _lastMark = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final project = widget.project;
    final state = ref.watch(liveMatchProvider);
    final now = ref.read(liveNowProvider)();
    final phase = livePhase(project);
    final readOnly = _match.isReadOnly(project);
    final muted = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final opponent = project.opponent ?? '';

    final format = matchFormatOf(project);
    final period = currentPeriodOf(project);
    final phaseName = switch (phase) {
      LivePhase.notStarted => l10n.livetagPhaseNotStarted,
      LivePhase.playing => l10n.livetagPeriodName(period),
      LivePhase.paused => l10n.livetagPhaseHalftime,
      LivePhase.finished => l10n.livetagPhaseFinished,
    };

    // Time of the current period, or of the break after it.
    final played = livePeriodMs(project, now);
    final length = format.periodMs;
    final overtime = phase == LivePhase.playing && length != null && played > length;
    final periodText = switch (phase) {
      LivePhase.playing => length == null
          ? l10n.livetagPeriodClockFree(period, markTime(played))
          : l10n.livetagPeriodClock(period, markTime(played), markTime(length)),
      LivePhase.paused => l10n.livetagPeriodBreak(markTime(liveBreakMs(project, now))),
      _ => null,
    };
    final periodColor = overtime ? VincerePalette.of(context).warn : scheme.onSurfaceVariant;

    final clock = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        opponent.isEmpty ? phaseName : '$phaseName · $opponent',
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      Semantics(
        label: l10n.livetagPeriodTotal,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            markTime(liveClockMs(project, now)),
            key: const Key('live-clock'),
            style: theme.textTheme.displayLarge?.copyWith(
              fontSize: 80,
              height: 1.1,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
      if (periodText != null)
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (overtime) ...[
              Icon(Icons.timer_outlined,
                  size: 20, color: periodColor, semanticLabel: l10n.livetagPeriodOvertime),
              const SizedBox(width: 6),
            ],
            Text(
              periodText,
              key: const Key('live-period-clock'),
              style: theme.textTheme.titleMedium?.copyWith(
                color: periodColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ]),
        ),
    ]);

    Widget primary(Key key, IconData icon, String label, VoidCallback onPressed, {double height = 64}) =>
        FilledButton.icon(
          key: key,
          style: FilledButton.styleFrom(minimumSize: Size.fromHeight(height), textStyle: theme.textTheme.titleLarge),
          onPressed: onPressed,
          icon: Icon(icon, size: 28),
          label: Text(label, textAlign: TextAlign.center),
        );

    final phaseButton = readOnly
        ? null
        : switch (phase) {
            LivePhase.notStarted => primary(
                const Key('live-kickoff'), Icons.sports_rounded, l10n.livetagPeriodStart(1), _kickoff,
                height: 96),
            LivePhase.playing => primary(
                const Key('live-period-end'), Icons.pause_rounded, l10n.livetagPeriodEnd(period), () {
                unawaited(HapticFeedback.mediumImpact());
                _match.endPeriod();
              }),
            LivePhase.paused when period >= kMaxPeriods =>
              Text(l10n.livetagPeriodLimit(kMaxPeriods), textAlign: TextAlign.center, style: muted),
            LivePhase.paused => primary(
                const Key('live-period-start'),
                Icons.play_arrow_rounded,
                !format.isFree && period >= format.count
                    ? l10n.livetagPeriodStartExtra(period + 1)
                    : l10n.livetagPeriodStart(period + 1),
                () {
                  unawaited(HapticFeedback.heavyImpact());
                  _match.startNextPeriod();
                },
              ),
            LivePhase.finished => null,
          };

    final finishButton = !readOnly && liveCanMark(phase)
        ? TextButton.icon(
            key: const Key('live-finish'),
            onPressed: _finish,
            icon: const Icon(Icons.flag_outlined),
            label: Text(l10n.livetagFinish),
          )
        : null;

    final delta = state.clockDelta;
    final banners = <Widget>[
      if (readOnly)
        LiveBanner(
          text: l10n.livetagOtherDevice,
          warning: true,
          actions: [
            TextButton(
              key: const Key('live-take-control'),
              onPressed: () => confirmTakeControl(context, _match, project.id),
              child: Text(l10n.livetagTakeControl),
            ),
          ],
        ),
      if (state.journalFailed) LiveBanner(text: l10n.livetagJournalFailed, warning: true),
      if (state.saveFailed) LiveBanner(text: l10n.livetagSaveFailed, warning: true),
      if (state.recovered) LiveBanner(text: l10n.livetagRecovered),
      ValueListenableBuilder<bool>(
        valueListenable: _match.storagePersisted,
        builder: (_, persisted, _) =>
            persisted ? const SizedBox.shrink() : LiveBanner(text: l10n.livetagStorageWarning, warning: true),
      ),
      if (_jumpMs case final jump? when !readOnly)
        LiveBanner(
          key: const Key('live-clock-jump'),
          title: l10n.livetagClockJumpTitle,
          text: l10n.livetagClockJumpBody((jump.abs() / 1000).round()),
          warning: true,
          actions: [
            TextButton(
              onPressed: () {
                _match.dismissClockJump();
                setState(() => _jumpMs = null);
              },
              child: Text(l10n.livetagClockJumpIgnore),
            ),
            TextButton(
              key: const Key('live-clock-jump-fix'),
              onPressed: () {
                setState(() => _jumpMs = null);
                _match.shiftKickoff(jump);
              },
              child: Text(l10n.livetagClockJumpFix),
            ),
          ],
        )
      else if (delta != null && !readOnly)
        LiveBanner(
          key: const Key('live-clock-away'),
          title: l10n.livetagClockOddTitle,
          // What the clock would show with every instant moved by the difference.
          text: l10n.livetagClockBackBody(markTime(delta.abs()), markTime(liveClockMs(project, now - delta))),
          warning: true,
          actions: [
            TextButton(
              key: const Key('live-clock-away-ignore'),
              onPressed: _match.dismissClockJump,
              child: Text(l10n.livetagClockJumpIgnore),
            ),
            TextButton(
              key: const Key('live-clock-away-fix'),
              onPressed: () => _match.shiftKickoff(delta),
              child: Text(l10n.livetagClockAdjust),
            ),
          ],
        )
      else if (!readOnly && liveClockNegative(project, now))
        LiveBanner(title: l10n.livetagClockOddTitle, text: l10n.livetagClockNegativeBody, warning: true)
      else if (!readOnly && !_keepPlaying && liveClockTooLong(project, now))
        LiveBanner(
          title: l10n.livetagClockOddTitle,
          text: l10n.livetagClockLongBody(markTime(liveClockMs(project, now))),
          warning: true,
          actions: [
            TextButton(onPressed: () => setState(() => _keepPlaying = true), child: Text(l10n.livetagKeepPlaying)),
          ],
        ),
    ];

    final last = _lastMark;
    final controls = <Widget>[
      ?phaseButton,
      if (phase == LivePhase.notStarted && !readOnly)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(l10n.livetagKickoffHint, textAlign: TextAlign.center, style: muted),
        ),
      if (finishButton != null) Padding(padding: const EdgeInsets.only(top: 4), child: finishButton),
      // Fixed place for the confirmation of the last mark: nothing covers the buttons.
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: last == null
            ? const SizedBox.shrink()
            : Row(children: [
                Icon(Icons.check_circle_outline, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.livetagMarkSaved(markClockLabel(l10n, last, project)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                TextButton(key: const Key('live-undo'), onPressed: _undo, child: Text(l10n.livetagUndo)),
              ]),
      ),
    ];

    final pad = <Widget>[
      if (phase == LivePhase.notStarted)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l10n.livetagMarkDisabled, style: muted)),
      MarkPad(
        key: const Key('live-pad'),
        enabled: liveCanMark(phase) && !readOnly,
        teamId: project.teamId,
        onMark: _mark,
      ),
      const SizedBox(height: 8),
      Text(l10n.livetagNoTimeouts, style: muted),
    ];

    final history = <Widget>[
      SectionHeader(l10n.livetagHistoryTitle),
      MarkHistory(projectId: project.id),
    ];

    const side = EdgeInsets.fromLTRB(16, 0, 16, 16);
    return Scaffold(
      appBar: VincereAppBar(title: Text(project.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          // The clock stays put while scrolling when there is room for it.
          final pinned = constraints.maxHeight >= 520 && MediaQuery.textScalerOf(context).scale(10) <= 13;
          final main = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (pinned) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: clock),
            // Not a lazy list: the pad keeps its picked players while the history is read.
            Expanded(
              child: SingleChildScrollView(
                key: const Key('live-scroll'),
                padding: side,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (!pinned) clock,
                  ...banners,
                  ...controls,
                  ...pad,
                  if (!wide) ...history,
                ]),
              ),
            ),
          ]);
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1100 : 640),
              child: wide
                  ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(flex: 3, child: main),
                      Expanded(flex: 2, child: ListView(padding: side, children: history)),
                    ])
                  : main,
            ),
          );
        }),
      ),
    );
  }
}
