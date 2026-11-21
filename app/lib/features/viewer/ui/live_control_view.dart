import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../recording/recording_widgets.dart';
import '../../recording/clip_capture_controls.dart';
import '../../recording/clip_capture_workspace.dart';
import '../data/session_link.dart';
import '../tags/tag_widgets.dart';
import '../tags/tags.dart';
import '../viewer_providers.dart';
import 'clip_list.dart';

/// Main Viewer screen, "balanced" layout (UX §3.2): a large live view and a large Save button.
///
/// Portrait: live on top, Save + chips + tag bar below, clip list underneath. Landscape (phone,
/// tablet, laptop): live on the left, a right panel with Save, chips, tag bar and clip list. The
/// full-session recording row sits right above Save in both, one line high.
class LiveControlView extends ConsumerWidget {
  const LiveControlView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Recording news from the Camera: saved (by anyone, or because space ran out) or refused.
    ref.listen(viewerRecordingProvider, (_, notice) {
      final l10n = AppLocalizations.of(context);
      final text = switch (notice) {
        RecordingEnded(:final finished) => recordingSavedMessage(
            l10n,
            parts: finished.parts,
            durationMs: finished.durationMs,
            reason: finished.reason,
          ),
        RecordingRefused(:final code, :final message) => recordingErrorMessage(l10n, code, message),
        null => null,
      };
      if (text != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    });
    return _layout();
  }

  Widget _layout() => ClipCaptureWorkspace(
        livePanel: const _LiveWithTagPanel(),
        recordingBar: const ViewerRecordingBar(),
        controlsBuilder: (compact, tight) => SaveControls(compact: compact, tight: tight),
        clipList: const ClipList(),
      );
}

/// The live view, with the post-save tag panel sliding in over its left side: as wide as the
/// tags need (the whole view on a phone), so Save and the chips stay free for the next play.
class _LiveWithTagPanel extends StatelessWidget {
  const _LiveWithTagPanel();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => Stack(fit: StackFit.expand, children: [
          const LivePanel(),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: c.maxWidth < 600 ? c.maxWidth : (c.maxWidth * 0.6).clamp(420.0, 640.0),
            child: const Align(alignment: AlignmentDirectional.topStart, child: PostSaveTagPanel()),
          ),
        ]),
      );
}

class LivePanel extends ConsumerWidget {
  const LivePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final live = ref.watch(liveViewProvider);
    final link = ref.watch(linkStateProvider.select((s) => s?.phase));
    final overlay = switch ((link, live.phase)) {
      (LinkPhase.connecting || null, _) => l10n.viewerLinkConnecting,
      (LinkPhase.reconnecting, _) => l10n.viewerLinkReconnecting,
      (_, LivePhase.waiting || LivePhase.negotiating) => l10n.viewerLiveStarting,
      (_, LivePhase.interrupted) => l10n.viewerLiveInterrupted,
      _ => null,
    };
    return ColoredBox(
      color: Colors.black,
      child: Stack(fit: StackFit.expand, children: [
        if (live.peer case final peer?) peer.buildView(),
        if (overlay != null)
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(overlay, style: const TextStyle(color: Colors.white)),
            ]),
          ),
        if (link == LinkPhase.connected && live.phase != LivePhase.negotiating)
          Positioned(
            right: 4,
            bottom: 4,
            child: IconButton(
              color: Colors.white70,
              tooltip: l10n.viewerLiveRestart,
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.read(liveViewProvider.notifier).restart(),
            ),
          ),
      ]),
    );
  }
}

/// Record / Pause / Finish for the Camera's full-session recording, with the time recorded and
/// the space left (SPEC §3.8). Hidden when the Camera does not offer it (an older Camera).
class ViewerRecordingBar extends ConsumerWidget {
  const ViewerRecordingBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recording = ref.watch(sessionRecordingProvider);
    if (recording == null) return const SizedBox.shrink();
    final connected = ref.watch(linkStateProvider.select((s) => s?.phase == LinkPhase.connected));
    final capturing = ref.watch(linkStateProvider.select((s) => s?.status?.recording ?? false));
    final remote = ref.read(viewerRecordingProvider.notifier);
    return Padding(
      key: const ValueKey('viewer-recording'),
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 0),
      child: RecordingBar(
        recording: recording,
        enabled: connected && capturing,
        keyPrefix: 'viewer-rec',
        onRecord: (seconds) => remote.record(includeSeconds: seconds),
        onPause: remote.pause,
        onFinish: remote.finish,
      ),
    );
  }
}

/// The big SAVE button (default preset), quick chips that save at once with their duration (D11),
/// and the post-save tag bar in a fixed slot below them.
class SaveControls extends ConsumerWidget {
  const SaveControls({super.key, this.compact = false, this.tight = false});

  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presets = ref.watch(savePresetsProvider);
    final connected = ref.watch(linkStateProvider.select((s) => s?.phase == LinkPhase.connected));
    final recording = ref.watch(linkStateProvider.select((s) => s?.status?.recording ?? true));
    final enabled = connected && recording;

    void save(int seconds, {bool manual = false}) {
      final requestId = ref.read(viewerClipsProvider.notifier).save(
        seconds: seconds,
        postSeconds: manual ? 0 : null,
      );
      if (requestId != null) ref.read(postSaveTagBarProvider.notifier).show(requestId);
    }

    return ClipCaptureControls(
      enabled: enabled,
      busy: false,
      defaultSeconds: presets.defaultSeconds,
      quickSeconds: presets.quickSeconds,
      compact: compact,
      tight: tight,
      onSave: (seconds) => save(seconds),
      onManualSave: (seconds) => save(seconds, manual: true),
    );
  }
}
