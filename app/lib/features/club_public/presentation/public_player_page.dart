import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/club_publish_repository.dart';
import 'linked_documents.dart';
import 'public_errors.dart';
import '../../../app/vincere_app_bar.dart';

/// Builds the controller for [source]. [headers] are the authorization headers of a remote source.
/// Injected in tests, which must not touch a real player.
typedef PlayerControllerFactory = VideoPlayerController Function(PlaybackSource source, Map<String, String> headers);

VideoPlayerController _defaultControllerFactory(PlaybackSource source, Map<String, String> headers) => switch (source) {
      LocalPlayback(:final path) => VideoPlayerController.file(File(path)),
      RemotePlayback(:final uri) => VideoPlayerController.networkUrl(uri, httpHeaders: headers),
    };

/// Maps the text a native player reports (ExoPlayer / AVPlayer) to the kind of failure it was.
/// Heuristic by nature: the platforms give no structured error through `video_player`.
ClubPublicErrorKind classifyPlayerError(Object? error) {
  if (error is ClubPublicException) return error.kind;
  final text = '$error'.toLowerCase();
  if (text.contains('401') || text.contains('unauthorized') || text.contains('invalid_token')) {
    return ClubPublicErrorKind.notConnected;
  }
  if (text.contains('403') || text.contains('forbidden')) return ClubPublicErrorKind.noPermission;
  if (text.contains('404') || text.contains('not found')) return ClubPublicErrorKind.notFound;
  const offlineHints = [
    'unknownhost',
    'unable to resolve',
    'unable to connect',
    'failed to connect',
    'connect',
    'timeout',
    'timed out',
    'network',
    'offline',
    'socket',
    'internet',
    'nsurlerrordomain',
  ];
  if (offlineHints.any(text.contains)) return ClubPublicErrorKind.offline;
  return ClubPublicErrorKind.unknown;
}

/// Minimal player of a public clip: tap to play/pause, drag the bar to seek.
///
/// A [RemotePlayback] is streamed straight from the shared storage with a fresh token: nothing is
/// written to disk. A rejected token (401 / expired session) restarts once at the same position with
/// a forced refresh; the retry is armed again after [stablePlayback] of steady playback, so a token
/// that expires an hour in is covered too. A network failure shows "no connection" with a retry
/// button and does not spend that automatic retry. Anything else shows a readable error.
class PublicPlayerPage extends StatefulWidget {
  const PublicPlayerPage({super.key, required this.source, required this.title, this.clipId, this.controllerFactory});

  final PlaybackSource source;
  final String title;

  /// Published id of the video: shows its linked documents below the player.
  final String? clipId;
  final PlayerControllerFactory? controllerFactory;

  /// Playback time after which the one automatic token retry is available again.
  static const stablePlayback = Duration(seconds: 10);

  @override
  State<PublicPlayerPage> createState() => _PublicPlayerPageState();
}

enum _Phase { loading, reconnecting, ready, error }

class _PublicPlayerPageState extends State<PublicPlayerPage> {
  VideoPlayerController? _controller;
  _Phase _phase = _Phase.loading;
  Object? _error;
  var _retried = false;
  Duration _readyAt = Duration.zero;
  Duration _lastPosition = Duration.zero;
  var _generation = 0;
  var _disposed = false;

  bool get _isRemote => widget.source is RemotePlayback;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _controller
      ?..removeListener(_onTick)
      ..dispose();
    super.dispose();
  }

  Future<void> _start({Duration? position, bool forceRefresh = false}) async {
    final generation = ++_generation;
    VideoPlayerController? next;
    try {
      final source = widget.source;
      final headers = source is RemotePlayback ? await source.headers(forceRefresh: forceRefresh) : const <String, String>{};
      if (_disposed || generation != _generation) return;
      next = (widget.controllerFactory ?? _defaultControllerFactory)(source, headers);
      await next.initialize();
      if (_disposed || generation != _generation) {
        await next.dispose();
        return;
      }
      if (position != null && position > Duration.zero) await next.seekTo(position);
      final previous = _controller;
      previous?.removeListener(_onTick);
      next.addListener(_onTick);
      _controller = next;
      _readyAt = position ?? Duration.zero;
      setState(() => _phase = _Phase.ready);
      await previous?.dispose();
      await next.play();
    } on ClubPublicException catch (e) {
      // No credentials at all (not connected, no permission): a second token will not help.
      await next?.dispose();
      _giveUp(generation, e);
    } catch (e) {
      await next?.dispose();
      _onFailure(generation, e, position);
    }
  }

  void _onTick() {
    final c = _controller;
    if (c == null || _disposed) return;
    if (c.value.hasError && _phase == _Phase.ready) {
      final generation = _generation;
      _onFailure(generation, c.value.errorDescription, c.value.position);
      return;
    }
    final v = c.value;
    _lastPosition = v.position;
    if (_retried && v.isPlaying && v.position - _readyAt >= PublicPlayerPage.stablePlayback) _retried = false;
    if (mounted) setState(() {});
  }

  void _onFailure(int generation, Object? error, Duration? position) {
    if (_disposed || generation != _generation) return;
    final kind = classifyPlayerError(error);
    if (_isRemote && kind == ClubPublicErrorKind.notConnected && !_retried) {
      // Rejected token / expired session: restart once, at the same place, with a fresh one.
      _retried = true;
      setState(() => _phase = _Phase.reconnecting);
      final old = _controller;
      _controller = null;
      old?.removeListener(_onTick);
      old?.dispose();
      _start(position: position, forceRefresh: true);
      return;
    }
    // Offline (does not spend the retry) or any other failure: a readable error with Retry.
    if (position != null && position > Duration.zero) _lastPosition = position;
    _giveUp(generation, error);
  }

  void _giveUp(int generation, Object? error) {
    if (_disposed || generation != _generation) return;
    _generation++;
    final old = _controller;
    _controller = null;
    old?.removeListener(_onTick);
    old?.dispose();
    setState(() {
      _phase = _Phase.error;
      _error = error;
    });
  }

  void _retry() {
    _retried = false;
    final resume = _lastPosition;
    setState(() => _phase = _Phase.loading);
    _start(position: resume);
  }

  String _errorText(AppLocalizations l10n) {
    final kind = classifyPlayerError(_error);
    return switch (kind) {
      ClubPublicErrorKind.offline => l10n.clubCloudPlayerOffline,
      ClubPublicErrorKind.unknown => l10n.clubPublicPlayerError,
      _ => clubPublicErrorMessage(l10n, ClubPublicException(kind)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: VincereAppBar(leading: const BackButton(), title: Text(widget.title, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: switch (_phase) {
                _Phase.loading || _Phase.reconnecting => Center(
                    key: ValueKey('player-${_phase.name}'),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(_phase == _Phase.reconnecting ? l10n.clubCloudReconnecting : l10n.clubCloudBuffering),
                    ]),
                  ),
                _Phase.error => Center(
                    key: const ValueKey('player-error'),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.cloud_off_outlined, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text(_errorText(l10n), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          key: const ValueKey('player-retry'),
                          onPressed: _retry,
                          child: Text(l10n.clubPublicRetry),
                        ),
                      ]),
                    ),
                  ),
                _Phase.ready => _buildPlayer(),
              },
            ),
          ),
          if (widget.clipId case final id?)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .35),
              child: SingleChildScrollView(
                child: LinkedDocumentsSection(targetIds: [id], targetKind: 'video', onBeforeOpen: () => _controller?.pause()),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _buildPlayer() {
    final controller = _controller!;
    final buffering = controller.value.isBuffering;
    return Column(key: const ValueKey('player-ready'), children: [
      Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => controller.value.isPlaying ? controller.pause() : controller.play()),
          child: Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio <= 0 ? 16 / 9 : controller.value.aspectRatio,
              child: Stack(alignment: Alignment.center, children: [
                VideoPlayer(controller),
                if (buffering)
                  const CircularProgressIndicator(key: ValueKey('player-buffering'))
                else
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: controller.value.isPlaying ? 0 : 1,
                    child: const Icon(Icons.play_circle_fill_rounded, size: 72, color: Colors.white70),
                  ),
              ]),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: VideoProgressIndicator(controller, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 12)),
      ),
    ]);
  }
}
