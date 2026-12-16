import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:replay_capture_android/replay_capture_android.dart';
import 'package:replay_protocol/replay_protocol.dart' show RecordingEndReason, hotThermalStatus;
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/ui_kit.dart';

import '../../core/orientation_lock.dart';
import '../../l10n/app_localizations.dart';
import '../recording/recording_widgets.dart';
import '../role/role.dart';
import '../server/server_controller.dart';
import 'camera_session.dart';
import 'invite_sheet.dart';
import '../multitag/taggers_ui.dart';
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
    // Portrait and both landscapes: the HUD reflows with the device (SPEC UX §2), so no lock to one.
    return OrientationLock(
      orientations: const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
      child: operating ? const _OperatingView() : const _SetupView(),
    );
  }
}

// region Setup mode: Studio HUD

/// Tabular figures so counters and status values do not jitter as they change.
const _tabular = [FontFeature.tabularFigures()];

/// Duration of the portrait/landscape HUD transition (zero when the system asks to reduce motion).
Duration _hudDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250);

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
    dividerColor: palette.onHero.withValues(alpha: .24),
    textTheme: theme.textTheme.apply(bodyColor: palette.onHero, displayColor: palette.onHero),
  );
}

/// Setup mode as a broadcast control room that adapts to the device orientation: the viewfinder
/// fills the screen and everything else is a floating HUD layer.
///
/// * Portrait: top bar (navigation + actions), status pill and chips wrapping below it, alerts in
///   the middle and the power-saving button docked at the bottom.
/// * Landscape: one compact HUD row on top (navigation, live pill and chips), alerts on the left and
///   a side column on the right with the quick actions and the power-saving button.
///
/// Pairing lives in the invitation sheet and the technical settings in the technical panel.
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
          body: LayoutBuilder(builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            return Stack(fit: StackFit.expand, children: [
              Positioned.fill(child: _Preview(state: state)),
              const Positioned(left: 0, right: 0, top: 0, height: 110, child: _Scrim(begin: Alignment.topCenter)),
              if (landscape)
                const Positioned(right: 0, top: 0, bottom: 0, width: 220, child: _Scrim(begin: Alignment.centerRight))
              else
                const Positioned(left: 0, right: 0, bottom: 0, height: 150, child: _Scrim(begin: Alignment.bottomCenter)),
              SafeArea(
                child: AnimatedSwitcher(
                  duration: _hudDuration(context),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (current, previous) =>
                      Stack(fit: StackFit.expand, children: [...previous, ?current]),
                  child: landscape
                      ? _LandscapeHud(key: const Key('hud-landscape'), state: state)
                      : _PortraitHud(key: const Key('hud-portrait'), state: state),
                ),
              ),
            ]);
          }),
        );
      }),
    );
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim({required this.begin});

  /// Edge of the screen where the shade is darkest.
  final Alignment begin;

  @override
  Widget build(BuildContext context) {
    final scrim = VincerePalette.of(context).scrim;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: Alignment(-begin.x, -begin.y),
            colors: [scrim.withValues(alpha: .8), scrim.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// Portrait HUD: top bar, wrapping status chips, alerts and the bottom dock.
class _PortraitHud extends ConsumerWidget {
  const _PortraitHud({super.key, required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 56,
        child: Row(children: [
          const _HudNavigation(),
          Expanded(child: _HudTitle()),
          const _HudActions(),
          const SizedBox(width: 4),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: _StatusStrip(state: state, wrap: true),
      ),
      Expanded(child: _AlertLayer(state: state)),
      _BottomDock(state: state),
    ]);
  }
}

/// Landscape HUD: a single compact status row, alerts on the left and controls in a side column.
class _LandscapeHud extends ConsumerWidget {
  const _LandscapeHud({super.key, required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 56,
            child: Row(children: [
              const _HudNavigation(),
              Flexible(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 110), child: _HudTitle())),
              const SizedBox(width: 10),
              Expanded(child: _StatusStrip(state: state, wrap: false)),
            ]),
          ),
          Expanded(child: _AlertLayer(state: state)),
        ]),
      ),
      SizedBox(
        width: 200,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _Glass(
              radius: kControlRadius,
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_HudActions()]),
            ),
            const Spacer(),
            _PowerSaverButton(
              compact: true,
              enabled: state.session != null && state.phase == CameraPhase.running,
              onPressed: () => _startPowerSaving(ref),
            ),
          ]),
        ),
      ),
    ]);
  }
}

void _startPowerSaving(WidgetRef ref) {
  HapticFeedback.mediumImpact();
  ref.read(cameraSessionProvider.notifier).startOperating();
}

class _HudNavigation extends StatelessWidget {
  const _HudNavigation();

  @override
  Widget build(BuildContext context) => IconTheme(
        data: IconThemeData(color: VincerePalette.of(context).onScrim),
        child: const VincereNavigationLeading(),
      );
}

class _HudTitle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
        AppLocalizations.of(context).roleCamera,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: VincerePalette.of(context).onScrim,
              fontWeight: FontWeight.w800,
            ),
      );
}

/// Invite, technical panel and switch-role shortcuts.
class _HudActions extends ConsumerWidget {
  const _HudActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final color = VincerePalette.of(context).onScrim;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        key: const Key('camera-invite-button'),
        tooltip: l10n.l10nFixCameraInviteViewer,
        icon: Icon(Icons.qr_code_2_rounded, color: color),
        onPressed: () => showInviteSheet(context),
      ),
      IconButton(
        key: const Key('camera-panel-button'),
        tooltip: l10n.l10nFixCameraTechPanel,
        icon: Icon(Icons.tune_rounded, color: color),
        onPressed: () => _openPanel(context),
      ),
      IconButton(
        tooltip: l10n.switchRole,
        icon: Icon(Icons.swap_horiz, color: color),
        onPressed: () async {
          await ref.read(roleProvider.notifier).clear();
          if (context.mounted) context.go('/');
        },
      ),
    ]);
  }
}

/// Live pill plus connection chips (pairing code, viewers, taggers, fps, battery). [wrap] flows
/// them over several lines (portrait); otherwise they stay on one line, scaled down to fit.
class _StatusStrip extends ConsumerWidget {
  const _StatusStrip({required this.state, required this.wrap});

  final CameraSessionState state;
  final bool wrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = VincerePalette.of(context);
    final server = ref.watch(cameraServerProvider);
    final stats = state.stats;
    final live = state.phase == CameraPhase.running && server.viewers > 0;
    final ready = state.phase == CameraPhase.running;
    final statusColor = live ? palette.success : (ready ? palette.favorite : palette.onScrim.withValues(alpha: .54));
    final l10n = AppLocalizations.of(context);
    final statusText = live ? l10n.l10nFixCameraStatusLive : (ready ? l10n.l10nFixCameraStatusReady : l10n.l10nFixCameraStatusStarting);

    Widget chip(IconData icon, String text, {Color? color}) => _Glass(
          radius: kChipRadius,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: color ?? palette.onScrim.withValues(alpha: .7)),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text,
                style: theme.textTheme.labelMedium?.copyWith(color: palette.onScrim, fontFeatures: _tabular),
              ),
            ),
          ]),
        );

    final items = <Widget>[
      _Glass(
        key: const Key('camera-live-pill'),
        radius: kChipRadius,
        tint: statusColor,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 9, color: statusColor),
          const SizedBox(width: 6),
          Text(
            statusText,
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.onScrim,
              fontWeight: FontWeight.w800,
              fontFeatures: _tabular,
            ),
          ),
        ]),
      ),
      GestureDetector(
        key: const Key('camera-code-chip'),
        onTap: () => showInviteSheet(context),
        child: chip(Icons.pin_outlined, l10n.l10nFixCameraCodeChip(spacedPairingCode(server.code)), color: theme.colorScheme.primary),
      ),
      chip(Icons.people_alt_rounded, '${server.viewers}', color: server.viewers > 0 ? palette.success : null),
      TaggersHostChip(builder: (label) => chip(Icons.groups_rounded, label)),
      if (stats != null) ...[
        chip(Icons.speed_rounded, '${stats.fps.round()} fps'),
        chip(
          stats.plugged ? Icons.battery_charging_full_rounded : Icons.battery_4_bar_rounded,
          stats.batteryPercent == null ? '–' : '${stats.batteryPercent}%',
          color: stats.plugged ? palette.success : palette.favorite,
        ),
      ],
    ];

    if (wrap) {
      return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: items);
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < items.length; i++) ...[if (i > 0) const SizedBox(width: 8), items[i]],
      ]),
    );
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
  Widget build(BuildContext context) => _Glass(
        radius: kControlRadius,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
        child: _Warning(icon, text, error: error),
      );
}

/// Portrait bottom dock: a single, clear button for the power-saving mode. The Camera has no
/// recording controls: it is a camera connected to a continuous buffer, and the clips and
/// recordings are asked for from the Viewer.
class _BottomDock extends ConsumerWidget {
  const _BottomDock({required this.state});

  final CameraSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _PowerSaverButton(
              enabled: state.session != null && state.phase == CameraPhase.running,
              onPressed: () => _startPowerSaving(ref),
            ),
          ),
        ),
      );
}

/// Turns the screen off visually (pure black, almost nothing drawn) while the camera, the buffer
/// and the transmission keep working. Touching the screen brings the interface back.
/// [compact] (landscape side column) drops the subtitle and lets the title wrap.
class _PowerSaverButton extends StatelessWidget {
  const _PowerSaverButton({required this.enabled, required this.onPressed, this.compact = false});

  final bool enabled;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = VincerePalette.of(context);
    return Semantics(
      button: true,
      enabled: enabled,
      label: AppLocalizations.of(context).cameraStartOperating,
      child: FilledButton.icon(
        key: const Key('camera-power-saver'),
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          minimumSize: Size(0, compact ? 52 : 60),
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16, vertical: 8),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: palette.scrim,
          disabledForegroundColor: palette.onScrim.withValues(alpha: .38),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kControlRadius)),
        ),
        icon: Icon(Icons.battery_saver_rounded, size: compact ? 22 : 26),
        label: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            AppLocalizations.of(context).l10nFixCameraPowerSaver,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: compact ? 13 : 15),
          ),
          if (!compact)
            Text(
              AppLocalizations.of(context).l10nFixCameraPowerSaverHint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11),
            ),
        ]),
      ),
    );
  }
}

/// Technical panel (quality profile, statistics, diagnostics) as an app sheet.
void _openPanel(BuildContext context) {
  showAppSheet<void>(context, builder: (_) => const _PanelSheet());
}

class _PanelSheet extends ConsumerWidget {
  const _PanelSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cameraSessionProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(AppLocalizations.of(context).l10nFixCameraTechPanel, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        _Advanced(state: state),
      ]),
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
      child: SingleChildScrollView(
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
          PickerField<String>(
            key: const Key('camera-profile'),
            label: l10n.cameraProfile,
            items: [
              for (final p in state.profiles) PickerItem(value: p.id, label: _profileLabel(context, p)),
            ],
            selected: state.profileId,
            enabled: state.phase != CameraPhase.starting && state.phase != CameraPhase.initializing,
            onChanged: (id) {
              if (id != null) notifier.selectProfile(id);
            },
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
            Expanded(
              child: Text(l10n.cameraErrorsTitle, style: style.copyWith(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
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

/// Power-saving mode: pure black with one dim status line, so an AMOLED screen draws almost nothing
/// while the camera, the buffer and the transmission keep running. Touching the screen wakes it.
class _OperatingView extends ConsumerStatefulWidget {
  const _OperatingView();

  @override
  ConsumerState<_OperatingView> createState() => _OperatingViewState();
}

class _OperatingViewState extends ConsumerState<_OperatingView> {
  static const _dim = Color(0xFF5A5A5A);
  static const _dimRed = Color(0xFF8A2A2A);
  static const _style = TextStyle(color: _dim, fontSize: 14, fontFeatures: [FontFeature.tabularFigures()]);
  static const _styleRed = TextStyle(color: _dimRed, fontSize: 14, fontFeatures: [FontFeature.tabularFigures()]);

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
                color: VincerePalette.of(context).scrim,
                borderRadius: BorderRadius.circular(kControlRadius),
                child: IconTheme(
                  data: IconThemeData(color: VincerePalette.of(context).onScrim),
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

/// Subtle glass pill floating over the viewfinder: blurred backdrop, faint white wash and a
/// hairline border, so the HUD stays legible over any picture without a heavy black bar.
class _Glass extends StatelessWidget {
  const _Glass({super.key, required this.child, this.padding = EdgeInsets.zero, this.radius = kControlRadius, this.tint});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final palette = VincerePalette.of(context);
    final base = tint ?? palette.onScrim;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.scrim.withValues(alpha: .38),
            gradient: LinearGradient(colors: [base.withValues(alpha: .16), base.withValues(alpha: .06)]),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: base.withValues(alpha: .28)),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
