import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../../l10n/app_localizations.dart';
import '../clips/clip_transfers.dart';
import '../clips/clip_drawings.dart';
import '../player/frame_timeline.dart';
import '../player/player_platform.dart';
import '../tags/tag_widgets.dart';
import '../tags/tags.dart';
import 'clip_edit_page.dart';
import 'clip_export_actions.dart';
import 'clip_list.dart';
import 'telestrator.dart';

/// Clip review (SPEC §5.1.5, §5.5, §6, UX §3.4): full screen, autoplay loop, 0.25×/0.5×/1×/1.5×/2×, ±1/5/10 frames,
/// scrub, change tag, and Download on web or Save to gallery / Share on Android.
///
/// Draw mode pauses on the frame and lets the coach draw over it ([TelestratorCanvas]). Pressing
/// Done saves a timestamped drawing beside the original clip; export can insert a configurable
/// 1–5 second freeze frame for every saved drawing without changing the source recording.
///
/// Frame stepping is exact: frames come from the clip's own timestamps ([FrameTimeline]) and each
/// step seeks to a position the platform player resolves to that frame ([SeekRule]).
class ReviewPage extends ConsumerStatefulWidget {
  const ReviewPage({super.key, required this.clip, this.siblingClips = const [], this.sessionId, this.labelChoices, this.playerFactory, this.platformFactory, this.onEditMetadata, this.onSaveTags});

  /// A ready clip ([SessionClip.stored] set).
  final SessionClip clip;

  /// Other ready clips from the current library view, in the same visible sort order.
  final List<SessionClip> siblingClips;

  /// Stable library session ID used to resolve team/player-specific export intros.
  final String? sessionId;

  /// The labels the tag picker offers for a clip outside the active session (library review);
  /// null for the active session's own.
  final ClipLabelChoices? labelChoices;

  /// Tests inject a controller; defaults to [StoredClip.createPlayer].
  final VideoPlayerController Function()? playerFactory;

  /// Tests inject the platform helper; defaults to [PlayerPlatform.new].
  final PlayerPlatform Function(VideoPlayerController player)? platformFactory;

  /// Present when this review was opened from a saved library clip.
  final Future<({String? title, String notes})?> Function(String clipId)? onEditMetadata;

  /// Persists tag changes using the stable viewer request id (the database id is resolved by the caller).
  final Future<void> Function(String requestId, List<String> tagIds)? onSaveTags;

  static const speeds = [0.25, 0.5, 1.0, 1.5, 2.0];

  /// Horizontal drag on the video moves one frame per this many logical pixels.
  static const dragPixelsPerFrame = 6.0;

  static Route<void> route(
    SessionClip clip, {
    ClipLabelChoices? labelChoices,
    List<SessionClip> siblingClips = const [],
    String? sessionId,
    Future<({String? title, String notes})?> Function(String clipId)? onEditMetadata,
    Future<void> Function(String requestId, List<String> tagIds)? onSaveTags,
  }) => MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ReviewPage(clip: clip, siblingClips: siblingClips, sessionId: sessionId, labelChoices: labelChoices, onEditMetadata: onEditMetadata, onSaveTags: onSaveTags),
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
  List<Map<String, dynamic>> _savedDrawings = <Map<String, dynamic>>[];
  int? _selectedDrawingIndex;
  int? _editingDrawingIndex;
  bool _drawMode = false;
  bool _controlsVisible = true;
  Timer? _controlsHideTimer;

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
    _scheduleControlsHide();
    unawaited(_loadSavedDrawings());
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
    _controlsHideTimer?.cancel();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    // Preserve the current drawing if the route is closed before the coach taps Done.
    if (_drawMode && !_drawing.isEmpty) {
      final path = _currentClip.stored?.filePath;
      if (path != null) {
        final frameTimes = _currentDrawingFrameTimes;
        final strokes = _drawing.toJson();
        final editingIndex = _editingDrawingIndex;
        final operation = editingIndex != null && editingIndex < _savedDrawings.length
            ? ClipDrawingsStore.replaceAt(
                path,
                atMs: (_savedDrawings[editingIndex]['atMs'] as num?)?.toInt() ?? frameTimes.atMs,
                endMs: (_savedDrawings[editingIndex]['endMs'] as num?)?.toInt() ?? frameTimes.endMs,
                strokes: strokes,
              )
            : ClipDrawingsStore.append(path, atMs: frameTimes.atMs, endMs: frameTimes.endMs, strokes: strokes);
        unawaited(operation.catchError((error) {
          debugPrint('No se pudo guardar el dibujo antes de cerrar la revisión: $error');
        }));
      }
    }
    _player.removeListener(_onPlayer);
    _platform.dispose();
    _player.dispose();
    _drawing.dispose();
    super.dispose();
  }

  ({int atMs, int endMs}) get _currentDrawingFrameTimes {
    final timeline = _timeline;
    if (timeline != null && timeline.length > 0) {
      final frame = (_frame ?? timeline.indexAt(_player.value.position))
          .clamp(0, timeline.length - 1);
      final atMs = timeline.start(frame).inMilliseconds;
      final endMs = timeline.end(frame).inMilliseconds;
      return (atMs: atMs, endMs: endMs > atMs ? endMs : atMs + 1);
    }
    final atMs = _player.value.position.inMilliseconds;
    return (atMs: atMs, endMs: atMs + 34);
  }

  Future<void> _loadSavedDrawings({int? selectAtMs}) async {
    final path = _currentClip.stored?.filePath;
    if (path == null) {
      if (mounted) {
        setState(() {
          _savedDrawings = <Map<String, dynamic>>[];
          _selectedDrawingIndex = null;
          _editingDrawingIndex = null;
        });
      }
      _drawing.clear();
      return;
    }
    final clipRequestId = _currentClip.requestId;
    try {
      final loaded = await ClipDrawingsStore.load(path);
      if (!mounted || _currentClip.requestId != clipRequestId) return;
      setState(() {
        _savedDrawings = [for (final item in loaded) Map<String, dynamic>.from(item)];
        _selectedDrawingIndex = selectAtMs == null ? null : _drawingIndexAtTime(selectAtMs);
      });
      final index = _selectedDrawingIndex;
      if (index != null) {
        _drawing.replaceFromJson(_strokesFor(index));
      } else if (selectAtMs != null) {
        _drawing.clear();
      }
    } catch (error) {
      debugPrint('No se pudieron cargar los dibujos del clip: $error');
    }
  }

  List<Map<String, dynamic>> _strokesFor(int index) {
    if (index < 0 || index >= _savedDrawings.length) return <Map<String, dynamic>>[];
    final raw = _savedDrawings[index]['strokes'];
    if (raw is! List) return <Map<String, dynamic>>[];
    return [for (final stroke in raw) if (stroke is Map) Map<String, dynamic>.from(stroke)];
  }

  int? _drawingIndexAtTime(int atMs) {
    for (var i = 0; i < _savedDrawings.length; i++) {
      final drawing = _savedDrawings[i];
      final start = (drawing['atMs'] as num?)?.toInt() ?? -1;
      final end = (drawing['endMs'] as num?)?.toInt() ?? start + 34;
      if (start <= atMs && atMs < end) return i;
      if ((start - atMs).abs() <= 1) return i;
    }
    return null;
  }

  int? _drawingIndexForFrame(int frame) {
    final timeline = _timeline;
    if (timeline == null || frame < 0 || frame >= timeline.length) return null;
    final start = timeline.start(frame).inMilliseconds;
    final end = timeline.end(frame).inMilliseconds;
    for (var i = 0; i < _savedDrawings.length; i++) {
      final drawing = _savedDrawings[i];
      final drawingStart = (drawing['atMs'] as num?)?.toInt() ?? -1;
      final drawingEnd = (drawing['endMs'] as num?)?.toInt() ?? drawingStart + 1;
      if (drawingStart < end && start < drawingEnd) return i;
      if ((drawingStart - start).abs() <= 1) return i;
    }
    return null;
  }

  Future<void> _selectSavedDrawing(int index) async {
    if (index < 0 || index >= _savedDrawings.length || _drawMode) return;
    final atMs = (_savedDrawings[index]['atMs'] as num?)?.toInt() ?? 0;
    await _player.pause();
    _platform.keepAwake(true);
    final timeline = _timeline;
    if (timeline == null || timeline.length == 0) return;
    final frame = timeline.indexAt(Duration(milliseconds: atMs));
    await _show(frame);
    if (mounted) _revealControls();
  }

  Future<void> _editSavedDrawing(int index) async {
    if (index < 0 || index >= _savedDrawings.length) return;
    await _selectSavedDrawing(index);
    if (!mounted) return;
    await _startDrawing(editingIndex: index);
  }

  Future<void> _deleteSavedDrawing(int index) async {
    if (index < 0 || index >= _savedDrawings.length) return;
    final path = _currentClip.stored?.filePath;
    if (path == null) return;
    final drawing = _savedDrawings[index];
    final atMs = (drawing['atMs'] as num?)?.toInt() ?? 0;
    final endMs = (drawing['endMs'] as num?)?.toInt();
    try {
      await ClipDrawingsStore.removeAt(path, atMs: atMs, endMs: endMs);
      if (!mounted) return;
      setState(() {
        _savedDrawings.removeAt(index);
        _selectedDrawingIndex = null;
        _editingDrawingIndex = null;
      });
      _drawing.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dibujo eliminado.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo eliminar el dibujo: $error')));
    }
  }

  String _drawingTime(int atMs) {
    final duration = Duration(milliseconds: atMs);
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    final tenths = ((duration.inMilliseconds % 1000) ~/ 100).toString();
    return '$minutes:$seconds.$tenths';
  }

  Widget _savedDrawingControls() {
    if (_savedDrawings.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 16, 0),
          child: Row(
            children: [
              const Icon(Icons.gesture, size: 15),
              const SizedBox(width: 6),
              Text('Dibujos guardados', style: Theme.of(context).textTheme.labelMedium),
              const Spacer(),
              Text('${_savedDrawings.length}', style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            scrollDirection: Axis.horizontal,
            itemCount: _savedDrawings.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final drawing = _savedDrawings[index];
              final atMs = (drawing['atMs'] as num?)?.toInt() ?? 0;
              final selected = _selectedDrawingIndex == index;
              return InputChip(
                key: ValueKey('review-saved-drawing-$index-$atMs'),
                avatar: const Icon(Icons.gesture, size: 16),
                label: Text('Dibujo ${index + 1} · ${_drawingTime(atMs)}'),
                selected: selected,
                onPressed: () => _editSavedDrawing(index),
                onDeleted: () => _deleteSavedDrawing(index),
                deleteIcon: const Icon(Icons.close, size: 16),
                visualDensity: VisualDensity.compact,
                tooltip: 'Toca para editar el dibujo; pulsa × para eliminarlo',
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _drawingTimelineMarkers(VideoPlayerValue value) {
    if (_savedDrawings.isEmpty || value.duration.inMilliseconds <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
      child: LayoutBuilder(
        builder: (context, constraints) => SizedBox(
          height: 15,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 0, right: 0, top: 7, child: Container(height: 2, color: Theme.of(context).colorScheme.outlineVariant)),
            for (var i = 0; i < _savedDrawings.length; i++)
              Builder(builder: (context) {
                final atMs = (_savedDrawings[i]['atMs'] as num?)?.toInt() ?? 0;
                final fraction = (atMs / value.duration.inMilliseconds).clamp(0.0, 1.0).toDouble();
                final availableWidth = (constraints.maxWidth - 12).clamp(0.0, double.infinity).toDouble();
                return Positioned(
                  left: (fraction * availableWidth).clamp(0.0, availableWidth).toDouble(),
                  top: 1,
                  child: Tooltip(
                    message: 'Dibujo ${i + 1} · ${_drawingTime(atMs)}',
                    child: GestureDetector(
                      key: ValueKey('review-drawing-marker-$i-$atMs'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _selectSavedDrawing(i),
                      child: Container(
                        width: 12,
                        height: 13,
                        decoration: BoxDecoration(
                          color: _selectedDrawingIndex == i ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.tertiary,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(color: Theme.of(context).colorScheme.surface, width: 1),
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ]),
        ),
      ),
    );
  }

  Future<void> _serial(Future<void> Function() op) => _queue = _queue.then((_) => mounted ? op() : null);

  void _scheduleControlsHide() {
    _controlsHideTimer?.cancel();
    if (_drawMode) return;
    _controlsHideTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted || _drawMode) return;
      setState(() => _controlsVisible = false);
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
    });
  }

  void _revealControls() {
    _controlsHideTimer?.cancel();
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    _scheduleControlsHide();
  }

  void _handleVideoTap() {
    if (!_controlsVisible) {
      _revealControls();
      return;
    }
    _scheduleControlsHide();
    _togglePlay();
  }

  Future<void> _setSpeed(double speed) async {
    _revealControls();
    setState(() => _speed = speed);
    await _player.setPlaybackSpeed(speed);
  }

  /// Pauses on the frame on screen and starts drawing over it.
  Future<void> _startDrawing({int? editingIndex}) => _serial(() async {
        _revealControls();
        final frame = await _pause();
        if (editingIndex != null && editingIndex < _savedDrawings.length) {
          _editingDrawingIndex = editingIndex;
          _selectedDrawingIndex = editingIndex;
          _drawing.replaceFromJson(_strokesFor(editingIndex));
        } else {
          final existingIndex = _drawingIndexForFrame(frame);
          _editingDrawingIndex = existingIndex;
          _selectedDrawingIndex = existingIndex;
          if (existingIndex != null) {
            _drawing.replaceFromJson(_strokesFor(existingIndex));
          } else {
            _drawing.clear();
          }
        }
        if (mounted) {
          _controlsHideTimer?.cancel();
          setState(() { _drawMode = true; _controlsVisible = true; });
        }
      });

  /// Saves the drawing at the paused frame and leaves draw mode.
  Future<void> _endDrawing() async {
    if (!_drawMode) return;
    final path = _currentClip.stored?.filePath;
    final frameTimes = _currentDrawingFrameTimes;
    final strokes = _drawing.toJson();
    final editingIndex = _editingDrawingIndex;
    final existing = editingIndex != null && editingIndex < _savedDrawings.length
        ? Map<String, dynamic>.from(_savedDrawings[editingIndex])
        : null;

    // Exit drawing mode synchronously so a double tap cannot persist the same strokes twice.
    if (mounted) {
      setState(() => _drawMode = false);
      _scheduleControlsHide();
    }

    if (path != null && (strokes.isNotEmpty || existing != null)) {
      try {
        if (existing != null) {
          final atMs = (existing['atMs'] as num?)?.toInt() ?? frameTimes.atMs;
          final endMs = (existing['endMs'] as num?)?.toInt() ?? frameTimes.endMs;
          await ClipDrawingsStore.replaceAt(path, atMs: atMs, endMs: endMs, strokes: strokes);
          await _loadSavedDrawings(selectAtMs: strokes.isEmpty ? null : atMs);
        } else {
          await ClipDrawingsStore.append(path, atMs: frameTimes.atMs, endMs: frameTimes.endMs, strokes: strokes);
          await _loadSavedDrawings(selectAtMs: frameTimes.atMs);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(strokes.isEmpty ? 'Dibujo actualizado.' : 'Dibujo guardado y disponible en la línea de tiempo.')),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo guardar el dibujo: $error')),
          );
        }
      }
    }
    _editingDrawingIndex = null;
    if (!mounted) return;
    if (strokes.isEmpty && existing != null) {
      _drawing.clear();
      setState(() => _selectedDrawingIndex = null);
    }
  }

  Future<void> _play() async {
    await _endDrawing();
    _drawing.clear();
    if (mounted) setState(() { _frame = null; _selectedDrawingIndex = null; });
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
    final drawingIndex = _drawingIndexForFrame(frame);
    if (!_drawMode) {
      if (mounted) setState(() { _frame = frame; _selectedDrawingIndex = drawingIndex; });
      if (drawingIndex == null) {
        _drawing.clear();
      } else {
        _drawing.replaceFromJson(_strokesFor(drawingIndex));
      }
    } else if (mounted) {
      setState(() => _frame = frame);
    }
    await _player.seekTo(_timeline!.seekTarget(frame, _platform.seekRule));
  }

  Future<void> _step(int frames) => _serial(() async {
        await _endDrawing(); // The drawing belongs to the frame it was made on.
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
    _revealControls();
    _scrubStart();
  }

  void _reviewDragUpdate(double dx) => _dragBy(dx);

  void _reviewDragEnd() => _scrubEnd();

  Future<void> _switchClip(int delta) async {
    final nextIndex = _clipIndex + delta;
    if (_switchingClip || nextIndex < 0 || nextIndex >= _navigableClips.length) return;
    await _endDrawing();
    if (!mounted) return;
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
      _savedDrawings = <Map<String, dynamic>>[];
      _selectedDrawingIndex = null;
      _editingDrawingIndex = null;
      _drawMode = false;
      _queue = Future.value();
      _player = _currentClip.stored!.createPlayer();
      _platform = (widget.platformFactory ?? PlayerPlatform.new)(_player);
      _player.addListener(_onPlayer);
      setState(() => _switchingClip = false);
      _init();
      unawaited(_loadSavedDrawings());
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
      body: Stack(
        children: [
          Positioned.fill(
            child: SafeArea(
              top: false,
        child: _failed
            ? Center(child: Text(l10n.viewerReviewError, style: Theme.of(context).textTheme.titleMedium))
            : Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) { if (_controlsVisible) _scheduleControlsHide(); },
                child: ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: _player,
                builder: (context, v, _) {
                  // While drawing, the finger draws instead of toggling play or scrubbing.
                  final gestures = v.isInitialized && !_drawMode;
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey('review-video'),
                      behavior: HitTestBehavior.opaque,
                      onTap: gestures ? _handleVideoTap : null,
                      // Horizontal gestures over the video are exclusively timeline scrubbing.
                      // Clip navigation remains available only through the on-video arrow controls.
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
                                  if (_controlsVisible && _navigableClips.length > 1 && !_drawMode) ...[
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
                  AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                      alignment: Alignment.bottomCenter,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
                        child: _controlsVisible
                            ? Column(
                                key: const ValueKey('review-visible-controls'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _scrubBar(v),
                                  _controls(l10n, v),
                                ],
                              )
                            : const SizedBox.shrink(key: ValueKey('review-hidden-controls')),
                      ),
                    ),
                  ]);
                },
              ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) { if (_controlsVisible) _scheduleControlsHide(); },
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOut,
                  opacity: _controlsVisible ? 1 : 0,
                  child: SizedBox(
                    height: kToolbarHeight,
                    child: AppBar(
                      leading: const VincereNavigationLeading(),
                      leadingWidth: 104,
                      primary: false,
                      title: Text(title, overflow: TextOverflow.ellipsis),
                      backgroundColor: const Color(0xCC071426),
                      elevation: 0,
                      actions: [
                        if (_switchingClip) const Padding(padding: EdgeInsets.all(12), child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))),
                        PopupMenuButton<String>(
                          key: const ValueKey('review-tag'),
                          tooltip: 'Más opciones',
                          onSelected: (action) async {
                            _revealControls();
                            if (action == 'tag') {
                              final didSaveTags = await showClipTagPicker(
                                context,
                                _currentClip.requestId,
                                choices: widget.labelChoices,
                              );
                              if (didSaveTags && widget.onSaveTags != null && mounted) {
                                try {
                                  final requestId = _currentClip.requestId;
                                  final tagIds = List<String>.from(ref.read(clipTagsProvider)[requestId] ?? const <String>[]);
                                  await widget.onSaveTags!(requestId, tagIds);
                                  if (mounted) setState(() => _titleOverride = null);
                                } catch (error) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('No se pudieron guardar las etiquetas: $error')),
                                  );
                                }
                              }
                            } else if (action == 'edit' && widget.onEditMetadata != null) {
                              final updated = await widget.onEditMetadata!.call(_currentClip.clipId ?? _currentClip.requestId);
                              if (updated != null && mounted) {
                                setState(() {
                                  final edited = _currentClip.copyWith(
                                    title: () => updated.title,
                                    notes: () => updated.notes.isEmpty ? null : updated.notes,
                                  );
                                  _currentClip = edited;
                                  _navigableClips = [
                                    for (final item in _navigableClips)
                                      if (item.requestId == edited.requestId) edited else item,
                                  ];
                                  _titleOverride = null;
                                });
                              }
                            } else if (action == 'trim' && stored.filePath != null) {
                              await _editCurrentClip(tags);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(value: 'tag', child: ListTile(leading: Icon(tag == null ? Icons.sell_outlined : Icons.sell, color: tag?.colour), title: Text(l10n.viewerClipChangeTag), contentPadding: EdgeInsets.zero)),
                            if (widget.onEditMetadata != null) const PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_note_outlined), title: Text('Editar datos del clip'), contentPadding: EdgeInsets.zero)),
                            if (stored.filePath != null) const PopupMenuItem(value: 'trim', child: ListTile(leading: Icon(Icons.content_cut), title: Text('Recortar y anotar'), contentPadding: EdgeInsets.zero)),
                          ],
                        ),
                        ClipExportActions(
                          stored: stored,
                          sessionId: widget.sessionId,
                          fileName: clipFileName(clip),
                          title: title,
                          tags: tags,
                          notes: _currentClip.notes ?? '',
                        ),
                      ],
                    ),
                  ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
        SizedBox(width: 40, child: Text(_fmt(v.position), style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center)),
        Expanded(
          child: Slider(
            value: total == 0 ? 0 : pos / total,
            onChangeStart: ready ? (_) => _scrubStart() : null,
            onChanged: ready ? _scrubTo : null,
            onChangeEnd: ready ? (_) => _scrubEnd() : null,
          ),
        ),
        SizedBox(width: 40, child: Text(_fmt(v.duration), style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center)),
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
        onPressed: value.isInitialized ? () { _revealControls(); _step(forward ? count : -count); } : null,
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
            IconButton.filled(
              key: const ValueKey('review-play-pause'),
              iconSize: 40,
              tooltip: v.isPlaying ? l10n.viewerReviewPause : l10n.viewerReviewPlay,
              onPressed: v.isInitialized ? () { _revealControls(); _togglePlay(); } : null,
              icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow),
            ),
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
