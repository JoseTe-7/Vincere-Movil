import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:replay_capture_android/replay_capture_android.dart';
import 'package:replay_protocol/replay_protocol.dart' show RecordingEndReason, SessionRecordingState, hotThermalStatus;
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../core/orientation_lock.dart';
import '../../l10n/app_localizations.dart';
import '../recording/recording_widgets.dart';
import '../role/role.dart';
import '../server/protocol_mapping.dart' show sessionRecording;
import '../server/server_controller.dart';
import 'camera_session.dart';
import 'invite_sheet.dart';
import 'package:vincere_handball/app/theme.dart';

/// Camera role (SPEC §3.5, D17; UX §2): a setup screen to frame the shot and pair a viewer, and a
/// black operating mode that starts by itself when the first viewer connects.
/// Capture starts on entry and stops when this screen goes away.
class CameraPage extends ConsumerWidget {
  const CameraPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final operating = ref.watch(cameraSessionProvider.select((s) => s.operating));
    // Keeps the API server alive across the setup/operating switch; it stops with this screen.
    ref.listen(cameraServerProvider, (_, _) {});
    // UX §2.2: going from no viewers to one turns the screen black. Waking to setup while viewers
    // stay connected is respected; so is a recent wake, because a viewer whose phone locks or loses
    // Wi-Fi reconnects (0 → 1) and must not blank the screen while the coach is reframing.
    ref.listen(cameraServerProvider.select((s) => s.viewers), (previous, viewers) {
      if ((previous ?? 0) > 0 || viewers == 0) return;
      final session = ref.read(cameraSessionProvider.notifier);
      if (ref.read(cameraSessionProvider).phase != CameraPhase.running) return;
      final woken = session.lastWokenAt;
      if (woken != null && DateTime.now().difference(woken) < autoOperatingQuietPeriod) return;
      session.startOperating();
    });
    // A recording ended (by anyone: this screen, a viewer, low space or an error): say so here too.
    ref.listen(cameraSessionProvider.select((s) => s.lastSaved), (_, notice) {
      if (notice == null) return;
      final saved = notice.saved;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(recordingSavedMessage(
          l10n,
          parts: saved.parts,
          durationMs: saved.durationMs,
          reason: RecordingEndReason.values.byName(saved.reason.name),
        )),
      ));
    });
    return OrientationLock(child: operating ? const _OperatingView() : const _SetupView());
  }
}

// region Setup mode: Studio HUD

/// Dark "broadcast" theme used by every overlay drawn on top of the viewfinder, whatever the app theme.
ThemeData _hudTheme(BuildContext context) {
  final theme = Theme.of(context);
  final palette = VincerePalette.of(context);
  final panelStart = palette.heroColors.first;
  final panelEnd = palette.heroColors.last;
  final panelAccent = AppTheme.readableOn(panelEnd, theme.colorScheme.primary);
  return theme.copyWith(
    brightness: Brightness.dark,
    colorScheme: theme.colorScheme.copyWith(
      brightness: Brightness.dark,
      primary: panelAccent,
      onPrimary: ThemeData.estimateBrightnessForColor(panelAccent) == Brightness.dark
          ? Colors.white
          : const Color(0xFF00141B),
      surface: panelStart,
      onSurface: palette.onHero,
      onSurfaceVariant: palette.onHeroMuted,
      surfaceContainer: panelStart,
      surfaceContainerLow: panelStart,
      surfaceContainerHigh: panelStart,
      surfaceContainerHighest: Color.lerp(panelStart, Colors.white, 0.08),
    ),
    cardTheme: theme.cardTheme.copyWith(color: panelStart, surfaceTintColor: Colors.transparent),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(filled: true, fillColor: panelEnd),
    dividerColor: Colors.white24,
    textTheme: theme.textTheme.apply(bodyColor: palette.onHero, displayColor: palette.onHero),
  );
}

/// Setup mode as a broadcast control room: the viewfinder fills the screen and everything else is a
/// floating HUD layer: a status bar on top, alerts on the left, and a bottom dock that separates
/// the *connection* (status chips, quick invitation) from the *recording* controls. Pairing lives
/// in its own invitation card and the technical settings in a sliding panel.
class _SetupView extends ConsumerWidget {
  const _SetupView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cameraSessionProvider);
    return Theme(
      data: _hudTheme(context),
      child: Builder(builder: (context) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(fit: StackFit.expand, children: [
            Positioned.fill(child: _Preview(state: state)),
            const Positioned(left: 0, right: 0, top: 0, height: 120, child: _Scrim(top: true)),
            const Positioned(left: 0, right: 0, bottom: 0, height: 150, child: _Scrim(top: false)),
            SafeArea(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _TopHud(state: state),
                Expanded(child: _AlertLayer(state: state)),
                _BottomDock(state: state),
              ]),
            ),
          ]),
        );
      }),
    );
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim({required this.top});

  final bool top;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: const [Color(0xCC000000), Color(0x00000000)],
            ),
          ),
        ),
      );
}

/// Status bar of the HUD: navigation, connection state, pairing code chip and panel shortcuts.
class _TopHud extends ConsumerWidget {
  const _TopHud({required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final server = ref.watch(cameraServerProvider);
    final stats = state.stats;
    final live = state.phase == CameraPhase.running && server.viewers > 0;
    final ready = state.phase == CameraPhase.running;
    final statusColor = live ? const Color(0xFF3DDC84) : (ready ? const Color(0xFFFFC857) : Colors.white54);
    final statusText = live ? 'EN EMISIÓN' : (ready ? 'LISTA' : 'INICIANDO');

    Widget chip(IconData icon, String text, {Color? color}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: color ?? Colors.white70),
            const SizedBox(width: 5),
            Text(text, style: theme.textTheme.labelMedium?.copyWith(color: Colors.white)),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 56,
        child: Row(children: [
          IconTheme(data: const IconThemeData(color: Colors.white), child: const VincereNavigationLeading()),
          Flexible(
            child: Text(
              l10n.roleCamera,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: statusColor),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.circle, size: 9, color: statusColor),
              const SizedBox(width: 6),
              Text(statusText, style: theme.textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
          ),
          const Spacer(),
          IconButton(
            key: const Key('camera-invite-button'),
            tooltip: 'Invitar a un visor',
            icon: const Icon(Icons.qr_code_2_rounded, color: Colors.white),
            onPressed: () => showInviteSheet(context),
          ),
          IconButton(
            key: const Key('camera-panel-button'),
            tooltip: 'Panel técnico',
            icon: const Icon(Icons.tune_rounded, color: Colors.white),
            onPressed: () => _openPanel(context),
          ),
          IconButton(
            tooltip: l10n.switchRole,
            icon: const Icon(Icons.swap_horiz, color: Colors.white),
            onPressed: () async {
              await ref.read(roleProvider.notifier).clear();
              if (context.mounted) context.go('/');
            },
          ),
          const SizedBox(width: 4),
        ]),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          GestureDetector(
            key: const Key('camera-code-chip'),
            onTap: () => showInviteSheet(context),
            child: chip(Icons.pin_outlined, 'Código ${spacedPairingCode(server.code)}', color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 8),
          chip(Icons.people_alt_rounded, '${server.viewers}', color: server.viewers > 0 ? const Color(0xFF3DDC84) : null),
          if (stats != null) ...[
            const SizedBox(width: 8),
            chip(Icons.speed_rounded, '${stats.fps.round()} fps'),
            const SizedBox(width: 8),
            chip(
              stats.plugged ? Icons.battery_charging_full_rounded : Icons.battery_4_bar_rounded,
              stats.batteryPercent == null ? '–' : '${stats.batteryPercent}%',
              color: stats.plugged ? const Color(0xFF3DDC84) : const Color(0xFFFFC857),
            ),
          ],
        ]),
      ),
    ]);
  }
}

/// Alerts and recovery notices float over the viewfinder, dismissable, never in the way of the dock.
class _AlertLayer extends ConsumerWidget {
  const _AlertLayer({required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(cameraSessionProvider.notifier);
    final stats = state.stats;
    final thermal = state.thermalStatus;
    final items = <Widget>[
      if (state.errors.isNotEmpty) _ErrorCard(errors: state.errors, onDismiss: notifier.dismissErrors),
      if (thermal != null && thermal >= _thermalModerate)
        _HudWarning(Icons.thermostat, l10n.cameraHotWarning(thermalName(l10n, thermal)), error: true),
      if (stats != null && !stats.plugged) _HudWarning(Icons.power_off, l10n.cameraNotChargingWarning),
      if (state.notificationsDenied) _HudWarning(Icons.notifications_off, l10n.cameraNotificationsDenied),
      if (state.recovered.isNotEmpty) _RecoveredCard(recovered: state.recovered, onDismiss: notifier.dismissRecovered),
    ];
    if (items.isEmpty) return const SizedBox.expand();
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final item in items) Padding(padding: const EdgeInsets.only(bottom: 8), child: item),
          ]),
        ),
      ),
    );
  }
}

/// A warning on a dark chip so it stays legible over any picture.
class _HudWarning extends StatelessWidget {
  const _HudWarning(this.icon, this.text, {this.error = false});

  final IconData icon;
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: const Color(0xB3000000), borderRadius: BorderRadius.circular(14)),
        child: Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 0), child: _Warning(icon, text, error: error)),
      );
}

/// Bottom dock: the session-mode switch on the left (slide to go into match mode), the recording
/// controls on the right. While nothing is being recorded the recording side is just a button, with
/// no panel and no caption, so the viewfinder stays clean.
class _BottomDock extends ConsumerWidget {
  const _BottomDock({required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasSession = state.session != null;
    final slider = hasSession
        ? ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: _MatchModeSlider(
              enabled: state.phase == CameraPhase.running,
              onActivate: () => ref.read(cameraSessionProvider.notifier).startOperating(),
            ),
          )
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: LayoutBuilder(builder: (context, c) {
        if (slider == null) return const SizedBox.shrink();
        // Phones in portrait: recording controls on their own line above the full-width slider, so
        // neither is squeezed. Wider screens: side by side.
        if (c.maxWidth < 560) {
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: AlignmentDirectional.centerEnd, child: _CameraRecording(state: state)),
            const SizedBox(height: 8),
            slider,
          ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: slider)),
          const SizedBox(width: 12),
          _CameraRecording(state: state),
        ]);
      }),
    );
  }
}

/// Session-mode selector: a pill with the two modes of a session, *Entreno* (where the camera is
/// now: framing and testing) and *Partido* (the screen goes dark and the camera works on its own).
/// The handball thumb is dragged across to arm match mode, so a stray tap never blanks the screen
/// in the middle of framing; a tap only nudges the thumb to show the gesture.
class _MatchModeSlider extends StatefulWidget {
  const _MatchModeSlider({required this.enabled, required this.onActivate});

  final bool enabled;
  final VoidCallback onActivate;

  @override
  State<_MatchModeSlider> createState() => _MatchModeSliderState();
}

class _MatchModeSliderState extends State<_MatchModeSlider> with SingleTickerProviderStateMixin {
  static const _height = 60.0;
  static const _thumb = 52.0;
  static const _inset = 4.0;

  late final AnimationController _position = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _nudge() {
    if (!widget.enabled) return;
    HapticFeedback.selectionClick();
    unawaited(_nudgeAndReturn());
  }

  Future<void> _nudgeAndReturn() async {
    await _position.animateTo(0.22, duration: const Duration(milliseconds: 160), curve: Curves.easeOut);
    if (mounted) await _position.animateBack(0, curve: Curves.easeInOut);
  }

  void _activate() {
    HapticFeedback.mediumImpact();
    widget.onActivate();
    // The screen goes dark; if the coach wakes it up again the thumb is back at "Entreno".
    if (mounted) _position.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = AppLocalizations.of(context).cameraStartOperating;
    return LayoutBuilder(builder: (context, c) {
      final travel = (c.maxWidth - _thumb - _inset * 2).clamp(1.0, double.infinity).toDouble();
      return Semantics(
        button: true,
        enabled: widget.enabled,
        label: label,
        onTap: widget.enabled ? _activate : null,
        child: Opacity(
          opacity: widget.enabled ? 1 : .45,
          child: GestureDetector(
            key: const Key('camera-match-mode'),
            behavior: HitTestBehavior.opaque,
            onTap: _nudge,
            onHorizontalDragUpdate: widget.enabled
                ? (d) => _position.value = (_position.value + d.delta.dx / travel).clamp(0.0, 1.0)
                : null,
            onHorizontalDragEnd: widget.enabled
                ? (_) {
                    if (_position.value >= .85) {
                      _activate();
                    } else {
                      _position.animateBack(0, curve: Curves.easeOut);
                    }
                  }
                : null,
            child: AnimatedBuilder(
              animation: _position,
              builder: (context, _) {
                final t = _position.value;
                return Container(
                  height: _height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_height / 2),
                    color: Color.lerp(const Color(0xB3000000), scheme.primary.withValues(alpha: .85), t * .6),
                    border: Border.all(color: Color.lerp(Colors.white24, scheme.primary, t)!),
                  ),
                  child: Stack(alignment: Alignment.centerLeft, children: [
                    // Both modes named on the track; the one the thumb is heading to lights up.
                    Padding(
                      padding: const EdgeInsets.only(left: _thumb + _inset + 12, right: 18),
                      child: Row(children: [
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              'ENTRENO',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white.withValues(alpha: 1 - t * .6),
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              'Desliza para activar el partido',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(color: Colors.white70),
                            ),
                          ]),
                        ),
                        Icon(Icons.keyboard_double_arrow_right_rounded, color: Colors.white.withValues(alpha: .35 + .65 * t)),
                        const SizedBox(width: 6),
                        Text(
                          'PARTIDO',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white.withValues(alpha: .4 + .6 * t),
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ]),
                    ),
                    Positioned(
                      left: _inset + travel * t,
                      child: Container(
                        width: _thumb,
                        height: _thumb,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.primary,
                          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 2))],
                        ),
                        child: Icon(t > .5 ? Icons.sports_handball : Icons.fitness_center_rounded, color: scheme.onPrimary),
                      ),
                    ),
                  ]),
                );
              },
            ),
          ),
        ),
      );
    });
  }
}

/// Technical panel (quality profile, statistics, diagnostics) as a sliding sheet.
void _openPanel(BuildContext context) {
  final hud = _hudTheme(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: hud.colorScheme.surface,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => Theme(data: hud, child: const _PanelSheet()),
  );
}

class _PanelSheet extends ConsumerWidget {
  const _PanelSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cameraSessionProvider);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 1,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text('Panel técnico', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          _Advanced(state: state),
        ],
      ),
    );
  }
}

class _Preview extends ConsumerWidget {
  const _Preview({required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final session = state.session;
    if (session != null) {
      final profile = state.profile;
      final aspect = profile == null || profile.height == 0 ? 16 / 9 : profile.width / profile.height;
      return Center(child: AspectRatio(aspectRatio: aspect, child: Texture(textureId: session.textureId)));
    }

    Widget message(String text, {bool retry = true}) => _Message(text: text, retry: retry);
    return switch (state.phase) {
      CameraPhase.initializing || CameraPhase.starting || CameraPhase.running => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(l10n.cameraStarting, style: text.titleMedium),
          ]),
        ),
      CameraPhase.permissionDenied => message(l10n.cameraPermissionDenied),
      CameraPhase.noProfiles => message(l10n.cameraNoProfiles, retry: false),
      CameraPhase.startFailed => message(l10n.cameraStartFailed(state.startError ?? '')),
    };
  }
}

class _Message extends ConsumerWidget {
  const _Message({required this.text, required this.retry});

  final String text;
  final bool retry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.videocam_off, size: 56, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text(text, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          if (retry) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: Text(AppLocalizations.of(context).cameraRetry),
              onPressed: () => ref.read(cameraSessionProvider.notifier).enter(),
            ),
          ],
        ]),
      ),
    );
  }
}

/// The Camera's own Record / Pause / Finish (SPEC §3.8), the same controls every viewer has.
class _CameraRecording extends ConsumerWidget {
  const _CameraRecording({required this.state, this.dim = false});

  final CameraSessionState state;
  final bool dim;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(cameraSessionProvider.notifier);
    final bar = RecordingBar(
      key: const Key('camera-recording'),
      recording: switch (state.recording) {
        final r? => sessionRecording(r),
        null => null,
      },
      enabled: state.phase == CameraPhase.running,
      keyPrefix: 'camera-rec',
      buttonSize: 56,
      dim: dim,
      floating: !dim,
      onRecord: (seconds) => _run(context, () => notifier.recordStart(includeSeconds: seconds)),
      onPause: () => _run(context, notifier.recordPause),
      onFinish: () => _run(context, notifier.recordStop),
    );
    if (dim) return bar;
    // Idle: just the record button, floating over the picture. Recording or paused: a slim glass pill
    // with the clock and the controls.
    final recording = state.recording;
    final idle = recording == null || sessionRecording(recording).state == SessionRecordingState.idle;
    if (idle) return bar;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: DecoratedBox(
        decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(32)),
        child: Padding(padding: const EdgeInsets.fromLTRB(16, 4, 6, 4), child: bar),
      ),
    );
  }

  static Future<void> _run(BuildContext context, Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on PlatformException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(recordingErrorMessage(l10n, e.code, e.message))));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.recFailed('$e'))));
    }
  }
}

/// «Se ha recuperado una grabación de 47 min»: recordings a crash left open, finished on entry.
class _RecoveredCard extends StatelessWidget {
  const _RecoveredCard({required this.recovered, required this.onDismiss});

  final List<RecordingSaved> recovered;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(color: scheme.onTertiaryContainer);
    return Card(
      key: const Key('camera-recovered'),
      color: scheme.tertiaryContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final r in recovered)
            Row(children: [
              Icon(Icons.restore, color: scheme.onTertiaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.recRecovered(formatRecordingSpan(r.durationMs)),
                  style: style.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ]),
          const SizedBox(height: 4),
          Text(l10n.recRecoveredHint, style: style),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: scheme.onTertiaryContainer, minimumSize: const Size(56, 56)),
              onPressed: onDismiss,
              child: Text(l10n.cameraDismissErrors),
            ),
          ),
        ]),
      ),
    );
  }
}

/// UX §2.1: quality profile, live statistics, diagnostics and the test save, collapsed by default.
class _Advanced extends ConsumerWidget {
  const _Advanced({required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notifier = ref.read(cameraSessionProvider.notifier);
    final stats = state.stats;
    final running = state.phase == CameraPhase.running;

    return ExpansionTile(
      key: const Key('camera-advanced'),
      leading: const Icon(Icons.tune),
      title: Text(l10n.cameraAdvanced),
      minTileHeight: 56,
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      childrenPadding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.profiles.isNotEmpty) ...[
          InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.cameraProfile,
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const Key('camera-profile'),
                value: state.profileId,
                isExpanded: true,
                itemHeight: 56,
                items: [
                  for (final p in state.profiles) DropdownMenuItem(value: p.id, child: Text(_profileLabel(context, p))),
                ],
                onChanged: state.phase == CameraPhase.starting || state.phase == CameraPhase.initializing
                    ? null
                    : (id) => id == null ? null : notifier.selectProfile(id),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (state.cameraState != null)
          _StatRow(
            l10n.cameraStatCamera,
            state.cameraState == 'streaming' ? l10n.cameraStateStreaming : state.cameraState!,
          ),
        if (stats == null)
          Text(l10n.cameraWaitingForStats, style: theme.textTheme.bodyMedium)
        else ...[
          _StatRow(l10n.cameraStatFps, l10n.cameraFpsValue(stats.fps.toStringAsFixed(1))),
          _StatRow(
            l10n.cameraStatGaps,
            l10n.cameraGapsValue(stats.gaps, stats.cameraGaps, stats.glGaps),
            alert: stats.gaps > 0,
          ),
          _StatRow(l10n.cameraStatBuffer, l10n.cameraBufferValue(stats.bufferMs ~/ 1000, _mb(stats.bufferBytes))),
          _StatRow(l10n.cameraStatOutbox, l10n.cameraOutboxValue(stats.outboxClips, _mb(stats.outboxBytes))),
          _StatRow(
            l10n.cameraStatBattery,
            l10n.cameraBatteryValue(
              _temperature(stats.batteryTempC),
              stats.batteryPercent == null ? '–' : '${stats.batteryPercent} %',
              stats.plugged ? l10n.cameraCharging : l10n.cameraNotCharging,
            ),
          ),
        ],
        if (state.thermalStatus != null)
          _StatRow(
            l10n.cameraStatThermal,
            thermalName(l10n, state.thermalStatus!),
            alert: state.thermalStatus! >= _thermalModerate,
          ),
        if (kDebugMode) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.save_alt),
            label: Text(l10n.cameraSaveTestClip),
            onPressed: running ? () => _saveTestClip(context, notifier) : null,
          ),
        ],
      ],
    );
  }

  Future<void> _saveTestClip(BuildContext context, CameraSessionNotifier notifier) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      final clip = await notifier.saveTestClip();
      message = l10n.cameraTestClipSaved(((clip.durationMs ?? 0) / 1000).toStringAsFixed(1), _mb(clip.bytes ?? 0));
    } catch (e) {
      message = l10n.cameraTestClipFailed(e is PlatformException ? (e.message ?? e.code) : '$e');
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  /// "1080p30 · 8 Mbps · 3.6 GB/h": the storage per hour helps to pick a bitrate.
  static String _profileLabel(BuildContext context, CaptureProfile p) {
    final gbPerHour = NumberFormat('0.0', Localizations.localeOf(context).toString()).format(p.bitrate * 3600 / 8 / 1e9);
    return '${p.height}p${p.fps} · ${(p.bitrate / 1e6).toStringAsFixed(0)} Mbps · $gbPerHour GB/h';
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.errors, required this.onDismiss});

  final List<String> errors;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(color: scheme.onErrorContainer);
    return Card(
      color: scheme.errorContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.error, color: scheme.onErrorContainer),
            const SizedBox(width: 8),
            Text(l10n.cameraErrorsTitle, style: style.copyWith(fontWeight: FontWeight.bold, fontSize: 16)),
          ]),
          const SizedBox(height: 8),
          for (final e in errors)
            Padding(padding: const EdgeInsets.only(bottom: 4, right: 8), child: Text(e, style: style)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: scheme.onErrorContainer, minimumSize: const Size(56, 56)),
              onPressed: onDismiss,
              child: Text(l10n.cameraDismissErrors),
            ),
          ),
        ]),
      ),
    );
  }
}

/// One compact line: what needs attention, in amber (or red for errors).
class _Warning extends StatelessWidget {
  const _Warning(this.icon, this.text, {this.error = false});

  final IconData icon;
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = error ? scheme.error : scheme.tertiary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color))),
      ]),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value, {this.alert = false});

  final String label;
  final String value;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 116, child: Text(label, style: TextStyle(color: scheme.onSurfaceVariant))),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: alert ? scheme.error : scheme.onSurface, fontWeight: FontWeight.w500),
          ),
        ),
      ]),
    );
  }
}

// endregion

// region Operating mode

/// Pure black with one dim status line, so an AMOLED screen draws almost nothing. Tap to wake.
class _OperatingView extends ConsumerStatefulWidget {
  const _OperatingView();

  @override
  ConsumerState<_OperatingView> createState() => _OperatingViewState();
}

class _OperatingViewState extends ConsumerState<_OperatingView> {
  static const _dim = Color(0xFF5A5A5A);
  static const _dimRed = Color(0xFF8A2A2A);
  static const _style = TextStyle(color: _dim, fontSize: 14);
  static const _styleRed = TextStyle(color: _dimRed, fontSize: 14);

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(cameraSessionProvider);
    final stats = state.stats;
    final running = state.phase == CameraPhase.running;
    final hot = (state.thermalStatus ?? 0) >= _thermalModerate;
    final viewers = ref.watch(cameraServerProvider.select((s) => s.viewers));

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        key: const Key('camera-operating'),
        behavior: HitTestBehavior.opaque,
        onTap: () => ref.read(cameraSessionProvider.notifier).stopOperating(),
        child: SafeArea(
          child: Stack(children: [
            Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                // The recording stays at hand without waking the screen; the buttons take their
                // own taps, everything around them wakes to setup.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _CameraRecording(state: state, dim: true),
                ),
                const SizedBox(height: 12),
                for (final r in state.recovered)
                  Text(l10n.recRecovered(formatRecordingSpan(r.durationMs)), style: _style),
                for (final e in state.errors.take(2))
                  Text(e, style: _styleRed),
                // A Wrap, not a Row: the line must never overflow on a small landscape phone.
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Icon(Icons.circle, size: 10, color: running ? _dimRed : _dim),
                  Text(
                    l10n.cameraOperatingStatus(
                      (stats?.bufferMs ?? 0) ~/ 1000,
                      stats?.outboxClips ?? 0,
                      _temperature(stats?.batteryTempC),
                    ),
                    style: _style,
                  ),
                  const Icon(Icons.people, size: 14, color: _dim),
                  Text(l10n.cameraOperatingViewers(viewers), style: _style),
                  if (hot) ...[
                    const Icon(Icons.thermostat, size: 14, color: _dimRed),
                    Text(thermalName(l10n, state.thermalStatus!), style: _styleRed),
                  ],
                  if (stats != null && !stats.plugged) ...[
                    const Icon(Icons.power_off, size: 14, color: _dimRed),
                    Text(l10n.cameraNotCharging, style: _styleRed),
                  ],
                ]),
                Text(l10n.cameraOperatingHint, style: const TextStyle(color: _dim, fontSize: 12)),
                ]),
              ),
            ),
            PositionedDirectional(
              top: 4,
              start: 4,
              child: Material(
                color: Color(0xCC10243D),
                borderRadius: BorderRadius.all(Radius.circular(28)),
                child: IconTheme(
                  data: const IconThemeData(color: Colors.white),
                  child: VincereNavigationLeading(onBack: () => ref.read(cameraSessionProvider.notifier).stopOperating()),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// endregion

/// `PowerManager.THERMAL_STATUS_MODERATE`: the first level that degrades capture (SPEC §3.6).
/// After a manual wake, a viewer (re)connecting does not switch to operating mode for this long.
const autoOperatingQuietPeriod = Duration(minutes: 2);

const _thermalModerate = hotThermalStatus;

String thermalName(AppLocalizations l10n, int status) => switch (status) {
      <= 0 => l10n.thermalNone,
      1 => l10n.thermalLight,
      2 => l10n.thermalModerate,
      3 => l10n.thermalSevere,
      4 => l10n.thermalCritical,
      5 => l10n.thermalEmergency,
      _ => l10n.thermalShutdown,
    };

String _mb(int bytes) => (bytes / 1e6).toStringAsFixed(0);

String _temperature(double? celsius) => celsius == null ? '–' : '${celsius.toStringAsFixed(1)} °C';
