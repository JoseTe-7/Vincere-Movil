import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../../l10n/app_localizations.dart';
import '../clips/clip_transfers.dart';
import '../player/frame_timeline.dart';
import '../player/player_platform.dart';
import '../tags/tag_widgets.dart';
import '../tags/tags.dart';
import 'clip_edit_page.dart';
import 'clip_export_actions.dart';
import 'clip_list.dart';
import 'telestrator.dart';

/// Clip review (SPEC §5.1.5, §5.5, §6, UX §3.4): full screen, autoplay loop, 0.25×/0.5×/1×, ±1/5/10 frames,
/// scrub, change tag, and Download on web or Save to gallery / Share on Android.
///
/// Draw mode pauses on the frame and lets the coach draw over it ([TelestratorCanvas]). The drawing
/// is not kept: Done, Play or a frame step clears it.
///
/// Frame stepping is exact: frames come from the clip's own timestamps ([FrameTimeline]) and each
/// step seeks to a position the platform player resolves to that frame ([SeekRule]).
class ReviewPage extends ConsumerStatefulWidget {
  const ReviewPage({super.key, required this.clip, this.siblingClips = const [], this.labelChoices, this.playerFactory, this.platformFactory, this.onEditMetadata});

  /// A ready clip ([SessionClip.stored] set).
  final SessionClip clip;

  /// Other ready clips from the current library view, in the same visible sort order.
  final List<SessionClip> siblingClips;

  /// The labels the tag picker offers for a clip outside the active session (library review);
  /// null for the active session's own.
  final ClipLabelChoices? labelChoices;

  /// Tests inject a controller; defaults to [StoredClip.createPlayer].
  final VideoPlayerController Function()? playerFactory;

  /// Tests inject the platform helper; defaults to [PlayerPlatform.new].
  final PlayerPlatform Function(VideoPlayerController player)? platformFactory;

  /// Present when this review was opened from a saved library clip.
  final Future<({String title, String notes})?> Function(String clipId)? onEditMetadata;

  static const speeds = [0.25, 0.5, 1.0];

  /// Horizontal drag on the video moves one frame per this many logical pixels.
  static const dragPixelsPerFrame = 6.0;

  static Route<void> route(
    SessionClip clip, {
    ClipLabelChoices? labelChoices,
    List<SessionClip> siblingClips = const [],
    Future<({String title, String notes})?> Function(String clipId)? onEditMetadata,
  }) => MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ReviewPage(clip: clip, siblingClips: siblingClips, labelChoices: labelChoices, onEditMetadata: onEditMetadata),
      );

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  late VideoPlayerController _player;
  late PlayerPlatform _platform;
  late List<SessionClip> _navigableClips;
  late SessionClip _currentClip;
  int _clipIndex = 0;
  bool _switchingClip = false;
  bool _clipSwipeActivated = false;
  double _clipSwipeDx = 0;
  bool _failed = false;
  String? _titleOverride;
  double _speed = 1;

  /// The clip's frames; a 30 fps grid until the real timestamps are read.
  FrameTimeline? _timeline;

  /// The frame on screen while paused; null while playing (the player knows best then).
  int? _frame;

  /// Seeks run one after another so fast taps on frame-jump buttons never overtake each other.
  Future<void> _queue = Future.value();

  /// Playing state before the user started scrubbing.
  bool? _wasPlaying;
  double _dragPixels = 0;

  final _drawing = TelestratorController();
  bool _drawMode = false;

  @override
  void initState() {
    super.initState();
    _navigableClips = [
      for (final c in widget.siblingClips)
        if (c.phase == SessionClipPhase.ready && c.stored != null) c,
    ];
    if (!_navigableClips.any((c) => c.requestId == widget.clip.requestId)) {
      _navigableClips.insert(0, widget.clip);
    }
    _clipIndex = _navigableClips.indexWhere((c) => c.requestId == widget.clip.requestId);
    if (_clipIndex < 0) _clipIndex = 0;
    _currentClip = widget.clip;
    _createPlayer();
  }

  void _createPlayer() {
    _player = (widget.playerFactory ?? _currentClip.stored!.createPlayer)();
    _platform = (widget.platformFactory ?? PlayerPlatform.new)(_player);
    _player.addListener(_onPlayer);
    _init();
  }

  Future<void> _init() async {
    final player = _player;
    final platform = _platform;
    final timeline = platform.loadTimeline();
    try {
      await player.initialize();
      if (!mounted || !identical(player, _player)) return;
      _timeline = FrameTimeline.uniform(player.value.duration);
      await player.setLooping(true);
      await player.setVolume(0); // No audio (D7); also lets browsers autoplay.
      await player.play();
    } catch (_) {
      if (mounted && identical(player, _player)) setState(() => _failed = true);
      return;
    }
    final parsed = await timeline;
    if (parsed != null && mounted && identical(player, _player)) setState(() => _timeline = parsed);
  }

  void _onPlayer() {
    if (_player.value.hasError && !_failed && mounted) setState(() => _failed = true);
  }

  @override
  void dispose() {
    _player.removeListener(_onPlayer);
    _platform.dispose();
    _player.dispose();
    _drawing.dispose();
    super.dispose();
  }

  Future<void> _serial(Future<void> Function() op) => _queue = _queue.then((_) => mounted ? op() : null);

  Future<void> _setSpeed(double speed) async {
    setState(() => _speed = speed);
    await _player.setPlaybackSpeed(speed);
  }

  /// Pauses on the frame on screen and starts drawing over it.
  Future<void> _startDrawing() => _serial(() async {
        await _pause();
        if (mounted) setState(() => _drawMode = true);
      });

  /// Leaves draw mode; the drawing goes with it.
  void _endDrawing() {
    if (!_drawMode) return;
    _drawing.clear();
    if (mounted) setState(() => _drawMode = false);
  }

  Future<void> _play() async {
    _endDrawing();
    if (mounted) setState(() => _frame = null);
    _platform.keepAwake(false);
    await _player.play();
  }

  /// Pauses and snaps to a whole frame, so the next step starts from the frame on screen.
  Future<int> _pause() async {
    final frame = _frame;
    if (frame != null) return frame;
    await _player.pause();
    _platform.keepAwake(true);
    final timeline = _timeline!;
    final shown = await _platform.shownFrameTime() ?? _player.value.position;
    final snapped = timeline.indexAt(shown);
    await _show(snapped);
    return snapped;
  }

  Future<void> _show(int frame) async {
    if (mounted) setState(() => _frame = frame);
    await _player.seekTo(_timeline!.seekTarget(frame, _platform.seekRule));
  }

  Future<void> _step(int frames) => _serial(() async {
        _endDrawing(); // The drawing belongs to the frame it was made on.
        final from = await _pause();
        await _show(_timeline!.step(from, frames));
      });

  Future<void> _togglePlay() => _serial(() async {
        if (_player.value.isPlaying) {
          await _pause();
        } else {
          await _play();
        }
      });

  void _scrubStart() {
    _wasPlaying = _player.value.isPlaying;
    _dragPixels = 0;
    _serial(() => _pause());
  }

  void _reviewDragStart() {
    _clipSwipeDx = 0;
    _clipSwipeActivated = false;
    _scrubStart();
  }

  void _reviewDragUpdate(double dx) {
    if (_navigableClips.length <= 1) {
      _dragBy(dx);
      return;
    }
    _clipSwipeDx += dx;
    final direction = _clipSwipeDx < 0 ? 1 : -1;
    final target = _clipIndex + direction;
    if (!_clipSwipeActivated && _clipSwipeDx.abs() >= 105 && target >= 0 && target < _navigableClips.length) {
      _clipSwipeActivated = true;
    }
    if (!_clipSwipeActivated) _dragBy(dx);
  }

  void _reviewDragEnd() {
    if (_clipSwipeActivated) {
      final direction = _clipSwipeDx < 0 ? 1 : -1;
      _wasPlaying = null;
      _dragPixels = 0;
      _switchClip(direction);
    } else {
      _scrubEnd();
    }
    _clipSwipeActivated = false;
    _clipSwipeDx = 0;
  }

  Future<void> _switchClip(int delta) async {
    final nextIndex = _clipIndex + delta;
    if (_switchingClip || nextIndex < 0 || nextIndex >= _navigableClips.length) return;
    setState(() => _switchingClip = true);
    try {
      await _queue;
      _scrubTarget = null;
      final oldPlayer = _player;
      final oldPlatform = _platform;
      oldPlayer.removeListener(_onPlayer);
      oldPlatform.dispose();
      await oldPlayer.pause();
      await oldPlayer.dispose();
      if (!mounted) return;

      _currentClip = _navigableClips[nextIndex];
      _titleOverride = null;
      _clipIndex = nextIndex;
      _timeline = null;
      _frame = null;
      _failed = false;
      _speed = 1;
      _drawing.clear();
      _drawMode = false;
      _queue = Future.value();
      _player = _currentClip.stored!.createPlayer();
      _platform = (widget.platformFactory ?? PlayerPlatform.new)(_player);
      _player.addListener(_onPlayer);
      setState(() => _switchingClip = false);
      _init();
    } catch (_) {
      if (mounted) setState(() { _switchingClip = false; _failed = true; });
    }
  }

  Future<void> _editCurrentClip(List<ViewerTag> tags) async {
    final saved = await Navigator.of(context).push<bool>(ClipEditPage.route(_currentClip, tags: tags));
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Se ha añadido el clip editado a la sesión.')));
    }
  }

  /// Slider: [fraction] of the whole clip.
  void _scrubTo(double fraction) {
    final timeline = _timeline!;
    final frame = timeline.indexAt(timeline.duration * fraction);
    _seekCoalesced((_) => frame);
  }

  /// Drag on the video: one frame every [ReviewPage.dragPixelsPerFrame].
  void _dragBy(double dx) {
    _dragPixels += dx;
    final frames = (_dragPixels / ReviewPage.dragPixelsPerFrame).truncate();
    if (frames == 0) return;
    _dragPixels -= frames * ReviewPage.dragPixelsPerFrame;
    final previous = _scrubTarget;
    _seekCoalesced((from) => _timeline!.step(previous?.call(from) ?? from, frames));
  }

  /// Scrub events arrive faster than seeks finish: only the latest target is shown.
  int Function(int from)? _scrubTarget;

  void _seekCoalesced(int Function(int from) target) {
    final queued = _scrubTarget != null;
    _scrubTarget = target;
    if (queued) return;
    _serial(() async {
      final from = await _pause();
      final frame = _scrubTarget!(from);
      _scrubTarget = null;
      await _show(frame);
    });
  }

  void _scrubEnd() {
    if (_wasPlaying ?? false) _serial(_play);
    _wasPlaying = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final clip = _currentClip;
    final stored = clip.stored!;
    final tags = ref.watch(clipLabelsProvider(clip.requestId));
    final tag = tags.firstOrNull;
    final title = _titleOverride ?? clip.title ?? clipName(l10n, tag, clip.requestedAt);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(title, overflow: TextOverflow.ellipsis),
        actions: [
          if (_switchingClip) const Padding(padding: EdgeInsets.all(12), child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))),
          IconButton(
            key: const ValueKey('review-draw'),
            tooltip: l10n.viewerDraw,
            isSelected: _drawMode,
            icon: const Icon(Icons.draw_outlined),
            selectedIcon: const Icon(Icons.draw),
            onPressed: _failed ? null : (_drawMode ? _endDrawing : _startDrawing),
          ),
          if (widget.onEditMetadata != null)
            IconButton(
              key: const ValueKey('review-edit-metadata'),
              tooltip: 'Editar datos del clip',
              icon: const Icon(Icons.edit_note_outlined),
              onPressed: _switchingClip ? null : () async {
                final updated = await widget.onEditMetadata!.call(_currentClip.clipId ?? _currentClip.requestId);
                if (updated != null && mounted) {
                  setState(() {
                    _currentClip = _currentClip.copyWith(title: updated.title, notes: updated.notes);
                    _titleOverride = updated.title;
                  });
                }
              },
            ),
          if (stored.filePath != null)
            IconButton(
              key: const ValueKey('review-trim-annotate'),
              tooltip: 'Recortar y anotar',
              icon: const Icon(Icons.content_cut),
              onPressed: _failed || _switchingClip ? null : () => _editCurrentClip(tags),
            ),
          if (_navigableClips.length > 1) ...[
            IconButton(
              tooltip: 'Clip más reciente',
              icon: const Icon(Icons.chevron_left),
              onPressed: _clipIndex > 0 && !_switchingClip ? () => _switchClip(-1) : null,
            ),
            IconButton(
              tooltip: 'Clip anterior',
              icon: const Icon(Icons.chevron_right),
              onPressed: _clipIndex < _navigableClips.length - 1 && !_switchingClip ? () => _switchClip(1) : null,
            ),
          ],
          TextButton.icon(
            key: const ValueKey('review-tag'),
            onPressed: () => showClipTagPicker(context, clip.requestId, choices: widget.labelChoices),
            icon: Icon(tag == null ? Icons.sell_outlined : Icons.sell, color: tag?.colour),
            label: Text(l10n.viewerClipChangeTag),
          ),
          if (stored.canDownload)
            IconButton(
              tooltip: l10n.viewerClipDownload,
              icon: const Icon(Icons.download),
              onPressed: () => stored.download(clipFileName(clip)),
            ),
          ClipExportActions(
            stored: stored,
            fileName: clipFileName(clip),
            title: title,
            tags: tags,
            notes: _currentClip.notes ?? '',
          ),
        ],
      ),
      body: SafeArea(
        child: _failed
            ? Center(child: Text(l10n.viewerReviewError, style: Theme.of(context).textTheme.titleMedium))
            : ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: _player,
                builder: (context, v, _) {
                  // While drawing, the finger draws instead of toggling play or scrubbing.
                  final gestures = v.isInitialized && !_drawMode;
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey('review-video'),
                      behavior: HitTestBehavior.opaque,
                      onTap: gestures ? _togglePlay : null,
                      onHorizontalDragStart: gestures ? (_) => _reviewDragStart() : null,
                      onHorizontalDragUpdate: gestures ? (d) => _reviewDragUpdate(d.delta.dx) : null,
                      onHorizontalDragEnd: gestures ? (_) => _reviewDragEnd() : null,
                      onHorizontalDragCancel: gestures ? _reviewDragEnd : null,
                      child: Center(
                        child: v.isInitialized
                            ? AspectRatio(
                                aspectRatio: v.aspectRatio,
                                child: Stack(fit: StackFit.expand, children: [
                                  VideoPlayer(_player),
                                  if (_drawMode) TelestratorCanvas(controller: _drawing, enabled: true),
                                  if (_navigableClips.length > 1 && !_drawMode) ...[
                                    Positioned(
                                      left: 8,
                                      top: 0,
                                      bottom: 0,
                                      child: Center(
                                        child: IconButton(
                                          key: const ValueKey('review-video-previous'),
                                          tooltip: 'Vídeo anterior',
                                          onPressed: _clipIndex > 0 && !_switchingClip
                                              ? () => _switchClip(-1)
                                              : null,
                                          style: IconButton.styleFrom(
                                            backgroundColor: const Color(0xAA071426),
                                            foregroundColor: Colors.white,
                                            disabledBackgroundColor: const Color(0x55071426),
                                            disabledForegroundColor: Colors.white54,
                                          ),
                                          icon: const Icon(Icons.chevron_left, size: 38),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 8,
                                      top: 0,
                                      bottom: 0,
                                      child: Center(
                                        child: IconButton(
                                          key: const ValueKey('review-video-next'),
                                          tooltip: 'Vídeo siguiente',
                                          onPressed: _clipIndex < _navigableClips.length - 1 && !_switchingClip
                                              ? () => _switchClip(1)
                                              : null,
                                          style: IconButton.styleFrom(
                                            backgroundColor: const Color(0xAA071426),
                                            foregroundColor: Colors.white,
                                            disabledBackgroundColor: const Color(0x55071426),
                                            disabledForegroundColor: Colors.white54,
                                          ),
                                          icon: const Icon(Icons.chevron_right, size: 38),
                                        ),
                                      ),
                                    ),
                                  ],
                                ]),
                              )
                            : const CircularProgressIndicator(),
                      ),
                    ),
                  ),
                  if (_drawMode) TelestratorToolbar(controller: _drawing, onDone: _endDrawing) else _scrubBar(v),
                  _frameCounter(l10n, v),
                  _controls(l10n, v),
                  ]);
                },
              ),
      ),
    );
  }

  Widget _scrubBar(VideoPlayerValue v) {
    final total = v.duration.inMilliseconds;
    final ready = v.isInitialized && total > 0;
    final pos = v.position.inMilliseconds.clamp(0, total == 0 ? 0 : total);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(children: [
        Text(_fmt(v.position)),
        Expanded(
          child: Slider(
            value: total == 0 ? 0 : pos / total,
            onChangeStart: ready ? (_) => _scrubStart() : null,
            onChanged: ready ? _scrubTo : null,
            onChangeEnd: ready ? (_) => _scrubEnd() : null,
          ),
        ),
        Text(_fmt(v.duration)),
      ]),
    );
  }

  Widget _frameCounter(AppLocalizations l10n, VideoPlayerValue v) {
    final timeline = _timeline;
    if (!v.isInitialized || timeline == null || timeline.length == 0) return const SizedBox.shrink();
    final frame = (_frame ?? timeline.indexAt(v.position)).clamp(0, timeline.length - 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: Center(
        child: Chip(
          avatar: const Icon(Icons.movie_outlined, size: 18),
          label: Text(l10n.viewerReviewFrameCounter(frame + 1, timeline.length)),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }

  Widget _stepButton({
    required AppLocalizations l10n,
    required VideoPlayerValue value,
    required int count,
    required bool forward,
  }) {
    final tooltip = count == 1
        ? (forward ? l10n.viewerReviewNextFrame : l10n.viewerReviewPrevFrame)
        : (forward ? l10n.viewerReviewForwardFrames(count) : l10n.viewerReviewBackFrames(count));
    return Tooltip(
      message: tooltip,
      child: OutlinedButton(
        key: ValueKey('review-step-${forward ? 'forward' : 'back'}-$count'),
        onPressed: value.isInitialized ? () => _step(forward ? count : -count) : null,
        child: Text(forward ? '+$count' : '−$count'),
      ),
    );
  }

  Widget _controls(AppLocalizations l10n, VideoPlayerValue v) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            _stepButton(l10n: l10n, value: v, count: 10, forward: false),
            _stepButton(l10n: l10n, value: v, count: 5, forward: false),
            _stepButton(l10n: l10n, value: v, count: 1, forward: false),
            IconButton.filled(
              key: const ValueKey('review-play-pause'),
              iconSize: 40,
              tooltip: v.isPlaying ? l10n.viewerReviewPause : l10n.viewerReviewPlay,
              onPressed: v.isInitialized ? _togglePlay : null,
              icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow),
            ),
            _stepButton(l10n: l10n, value: v, count: 1, forward: true),
            _stepButton(l10n: l10n, value: v, count: 5, forward: true),
            _stepButton(l10n: l10n, value: v, count: 10, forward: true),
            const SizedBox(width: 8),
            SegmentedButton<double>(
              segments: [
                for (final speed in ReviewPage.speeds)
                  ButtonSegment(value: speed, label: Text(l10n.viewerReviewSpeed(speed))),
              ],
              selected: {_speed},
              showSelectedIcon: false,
              onSelectionChanged: (speeds) => _setSpeed(speeds.first),
            ),
          ],
        ),
      );

  static String _fmt(Duration d) {
    final s = d.inMilliseconds / 1000;
    return s.toStringAsFixed(1);
  }
}
