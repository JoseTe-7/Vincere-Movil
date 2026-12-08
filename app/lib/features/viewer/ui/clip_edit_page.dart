import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../../l10n/app_localizations.dart';
import '../../library/data/library_database.dart';
import '../../library/library_providers.dart';
import '../clips/clip_analysis.dart';
import '../clips/clip_drawings.dart';
import '../clips/clip_transfers.dart';
import '../clips/motion_track.dart';
import '../tags/tags.dart';
import 'telestrator.dart';
import 'telestrator_toolbar.dart';

/// Editing modes of the clip editor. Switching mode never discards data: trim, drawings and the
/// analysis (speed, freezes) live in the page state, not in the mode panels.
enum ClipEditMode { trim, paint, speed }

/// Non-destructive editor: exports a new MP4 into the same session as the original.
class ClipEditPage extends ConsumerStatefulWidget {
  const ClipEditPage({super.key, required this.clip, required this.tags});

  final SessionClip clip;
  final List<ViewerTag> tags;

  static Route<bool> route(SessionClip clip, {required List<ViewerTag> tags}) =>
      MaterialPageRoute<bool>(builder: (_) => ClipEditPage(clip: clip, tags: tags));

  @override
  ConsumerState<ClipEditPage> createState() => _ClipEditPageState();
}

class _ClipEditPageState extends ConsumerState<ClipEditPage> with SingleTickerProviderStateMixin {
  /// Playback speed while the telestrator records an element following the action.
  static const _followRate = 0.5;

  static const _exportChannel = MethodChannel('instant_replay/export');
  static const _minimumClipMs = 300;
  static const _holdOptionsMs = [1000, 2000, 3000];

  VideoPlayerController? _player;
  final _drawing = TelestratorController();
  ClipEditMode _mode = ClipEditMode.trim;
  ClipEditMode _modeBeforePaint = ClipEditMode.trim;
  bool _saving = false;
  bool _failed = false;
  int _durationMs = 0;
  double _startMs = 0;
  double _endMs = 0;
  String? _error;

  // Paint: the drawing belongs to the frame that was paused when painting started.
  int _paintAtMs = 0;
  bool _hadStoredDrawing = false;
  int? _drawingAtMs;
  int? _storedAtMs;
  int? _storedEndMs;

  // Analysis (times relative to the trimmed clip).
  List<SpeedSegment> _segments = [];
  List<FreezePoint> _freezes = [];
  int? _selectedSegment;
  double _pendingRate = 0.5;
  int _pendingHoldMs = 2000;
  final Set<int> _firedFreezes = {};
  Timer? _freezeTimer;
  bool _wasPlaying = false;

  // Dynamic telestrator: video time (ms since the drawing's own frame) for animated elements.
  final _clock = ValueNotifier<int>(0);
  final _playback = PlaybackClock();
  final _wall = Stopwatch()..start();
  Ticker? _ticker;
  bool _followActive = false;
  double _rateBeforeFollow = 1;

  @override
  void initState() {
    super.initState();
    final stored = widget.clip.stored;
    if (stored == null || stored.filePath == null) {
      _failed = true;
      _error = 'Este clip no tiene un archivo local que se pueda editar.';
      return;
    }
    _player = stored.createPlayer();
    _player!.addListener(_onPlayer);
    _drawing.motionEnabled = true;
    _drawing.addListener(_onDrawingChanged);
    _initialize();
  }

  /// Start of the drawing entry in source-video ms (the paused frame it was drawn on).
  int get _entryAtMs => _storedAtMs ?? _drawingAtMs ?? 0;

  void _syncClock(VideoPlayerController player) {
    final value = player.value;
    final now = _wall.elapsedMilliseconds;
    _playback.sample(positionMs: value.position.inMilliseconds, playing: value.isPlaying, speed: value.playbackSpeed, nowMs: now);
    _clock.value = _playback.read(now) - _entryAtMs;
    final needTicker = value.isPlaying && (_drawing.hasMotion || _followActive);
    final ticker = _ticker ??= createTicker((_) {
      final p = _player;
      if (p != null) _clock.value = _playback.read(_wall.elapsedMilliseconds) - _entryAtMs;
    });
    if (needTicker && !ticker.isActive) ticker.start();
    if (!needTicker && ticker.isActive) ticker.stop();
  }

  /// Follow mode locks the preview at 0.5x (and ignores speed segments / freezes); leaving it
  /// restores the previous speed.
  void _onDrawingChanged() {
    final following = _drawing.following;
    if (following == _followActive) return;
    _followActive = following;
    final player = _player;
    if (player == null || !player.value.isInitialized) return;
    _freezeTimer?.cancel();
    if (following) {
      _rateBeforeFollow = player.value.playbackSpeed;
      player.setPlaybackSpeed(_followRate);
    } else {
      player.setPlaybackSpeed(_rateBeforeFollow);
    }
    _syncClock(player);
    if (mounted) setState(() {});
  }

  Future<void> _initialize() async {
    try {
      final player = _player!;
      await player.initialize();
      if (!mounted) return;
      final duration = player.value.duration.inMilliseconds;
      setState(() {
        _durationMs = duration;
        _endMs = duration.toDouble();
        _error = duration <= _minimumClipMs ? 'El vídeo es demasiado corto para recortarlo.' : null;
      });
      await player.setVolume(0);
      await player.pause();
      await player.seekTo(Duration.zero);
    } catch (error) {
      if (mounted) setState(() { _failed = true; _error = 'No se pudo abrir el vídeo: $error'; });
    }
  }

  int get _trimLengthMs => (_endMs - _startMs).round();

  int _relative(int positionMs) => positionMs - _startMs.round();

  void _onPlayer() {
    final player = _player;
    if (player == null) return;
    if (player.value.hasError && !_failed && mounted) {
      setState(() { _failed = true; _error = player.value.errorDescription ?? 'Error al reproducir el vídeo.'; });
      return;
    }
    if (player.value.isPlaying != _wasPlaying) {
      _wasPlaying = player.value.isPlaying;
      if (mounted) setState(() {});
    }
    if (player.value.isInitialized) _syncClock(player);
    if (!player.value.isPlaying) return;
    final position = player.value.position.inMilliseconds;
    // Stop the preview at the selected out-point, just like the exported fragment.
    if (_endMs > _startMs && position >= _endMs.round()) {
      _freezeTimer?.cancel();
      player.pause();
      player.seekTo(Duration(milliseconds: _endMs.round()));
      return;
    }
    if (_followActive) return; // follow mode keeps its own fixed rate and never freezes
    final rel = _relative(position);
    _applySpeed(player, rel);
    _checkFreeze(player, rel);
  }

  void _applySpeed(VideoPlayerController player, int rel) {
    var rate = 1.0;
    for (final s in _segments) {
      if (s.covers(rel)) {
        rate = s.rate;
        break;
      }
    }
    if (player.value.playbackSpeed != rate) player.setPlaybackSpeed(rate);
  }

  void _checkFreeze(VideoPlayerController player, int rel) {
    _firedFreezes.removeWhere((at) => rel < at - 80);
    for (final f in _freezes) {
      if (_firedFreezes.contains(f.atMs)) continue;
      if (rel >= f.atMs && rel < f.atMs + 400) {
        _firedFreezes.add(f.atMs);
        player.pause();
        _freezeTimer?.cancel();
        _freezeTimer = Timer(Duration(milliseconds: f.holdMs), () {
          if (mounted && !_saving) player.play();
        });
        return;
      }
    }
  }

  @override
  void dispose() {
    _freezeTimer?.cancel();
    final player = _player;
    player?.removeListener(_onPlayer);
    _ticker?.dispose();
    _clock.dispose();
    _drawing.removeListener(_onDrawingChanged);
    player?.dispose();
    _drawing.dispose();
    super.dispose();
  }

  Future<void> _togglePreview() async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    _freezeTimer?.cancel();
    if (player.value.isPlaying) {
      await player.pause();
    } else {
      final position = player.value.position.inMilliseconds;
      if (position < _startMs.round() || position >= _endMs.round()) {
        _firedFreezes.clear();
        await player.seekTo(Duration(milliseconds: _startMs.round()));
      }
      await player.play();
    }
    if (mounted) setState(() {});
  }

  void _changeRange(RangeValues values) {
    final start = values.start.clamp(0, _durationMs.toDouble()).toDouble();
    final end = values.end.clamp(0, _durationMs.toDouble()).toDouble();
    if (end - start < _minimumClipMs) return;
    setState(() { _startMs = start; _endMs = end; });
  }

  // region Modes

  void _selectMode(ClipEditMode mode) {
    if (mode == _mode) return;
    HapticFeedback.selectionClick();
    if (mode == ClipEditMode.paint) {
      _enterPaint();
    } else {
      setState(() => _mode = mode);
    }
  }

  Future<void> _enterPaint() async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    _freezeTimer?.cancel();
    if (player.value.isPlaying) await player.pause();
    _paintAtMs = player.value.position.inMilliseconds;
    _modeBeforePaint = _mode == ClipEditMode.paint ? ClipEditMode.trim : _mode;
    // Reopen the drawing stored for this frame, unless this editing session already has one.
    final path = widget.clip.stored?.filePath;
    // Strokes belong to the frame they were drawn on: never carry them over to another frame.
    final owner = _drawingAtMs;
    if (owner != null && (owner - _paintAtMs).abs() > 1) {
      _drawing.replaceFromJson(const []);
      _hadStoredDrawing = false;
      _storedAtMs = null;
      _storedEndMs = null;
    }
    _drawingAtMs = _paintAtMs;
    if (path != null && _drawing.isEmpty) {
      final stored = await ClipDrawingsStore.load(path);
      if (!mounted) return;
      for (final snapshot in stored) {
        final at = (snapshot['atMs'] as num?)?.toInt() ?? -1;
        final end = (snapshot['endMs'] as num?)?.toInt();
        if ((at - _paintAtMs).abs() <= 1 || (end != null && _paintAtMs >= at && _paintAtMs < end)) {
          final raw = snapshot['strokes'];
          if (raw is List) {
            _drawing.replaceFromJson([
              for (final s in raw)
                if (s is Map) Map<String, dynamic>.from(s),
            ]);
            _hadStoredDrawing = true;
            _storedAtMs = at;
            _storedEndMs = end;
          }
          break;
        }
      }
    }
    if (mounted) setState(() => _mode = ClipEditMode.paint);
  }

  /// Leaves paint mode and stores the drawing beside the clip, tied to the paused frame.
  Future<void> _exitPaint() async {
    if (_mode != ClipEditMode.paint) return;
    HapticFeedback.selectionClick();
    _drawing.following = false; // restores the playback speed
    await _player?.pause();
    final path = widget.clip.stored?.filePath;
    final strokes = _drawing.toJson();
    setState(() => _mode = _modeBeforePaint);
    if (path == null || (strokes.isEmpty && !_hadStoredDrawing)) return;
    try {
      await ClipDrawingsStore.replaceAt(
        path,
        atMs: _storedAtMs ?? _paintAtMs,
        endMs: _storedEndMs,
        strokes: strokes,
      );
      _hadStoredDrawing = strokes.isNotEmpty;
    } catch (_) {
      // The drawing is still part of this editing session and will be baked into the export.
    }
  }

  // endregion

  // region Analysis editing

  void _addSegment() {
    final player = _player;
    if (player == null) return;
    final length = _trimLengthMs;
    if (length < _minimumClipMs) return;
    var start = _relative(player.value.position.inMilliseconds).clamp(0, length - _minimumClipMs).toInt();
    final end = (start + 2000).clamp(start + _minimumClipMs, length).toInt();
    start = start.clamp(0, end - _minimumClipMs).toInt();
    HapticFeedback.selectionClick();
    setState(() {
      _segments = [..._segments, SpeedSegment(startMs: start, endMs: end, rate: _pendingRate)]
        ..sort((a, b) => a.startMs.compareTo(b.startMs));
      _selectedSegment = _segments.indexWhere((s) => s.startMs == start && s.endMs == end);
    });
  }

  void _setRate(double rate) {
    HapticFeedback.selectionClick();
    final i = _selectedSegment;
    setState(() {
      _pendingRate = rate;
      if (i != null && i < _segments.length) {
        _segments = [..._segments]..[i] = _segments[i].copyWith(rate: rate);
      }
    });
  }

  void _changeSegmentRange(RangeValues values) {
    final i = _selectedSegment;
    if (i == null || i >= _segments.length) return;
    final start = values.start.round();
    final end = values.end.round();
    if (end - start < 100) return;
    setState(() => _segments = [..._segments]..[i] = _segments[i].copyWith(startMs: start, endMs: end));
  }

  void _addFreeze() {
    final player = _player;
    if (player == null) return;
    final at = _relative(player.value.position.inMilliseconds).clamp(0, _trimLengthMs).toInt();
    HapticFeedback.selectionClick();
    setState(() {
      _freezes = [..._freezes.where((f) => f.atMs != at), FreezePoint(atMs: at, holdMs: _pendingHoldMs)]
        ..sort((a, b) => a.atMs.compareTo(b.atMs));
    });
  }

  ClipAnalysis _analysisForSave() {
    final length = _trimLengthMs;
    return ClipAnalysis(
      speedSegments: [
        for (final s in _segments)
          if (s.startMs < length && s.rate != 1) s.copyWith(endMs: s.endMs.clamp(s.startMs + 1, length).toInt()),
      ],
      freezePoints: [
        for (final f in _freezes)
          if (f.atMs <= length) f,
      ],
    );
  }

  // endregion

  String _time(double ms) {
    final total = (ms / 1000).floor();
    final minutes = total ~/ 60;
    final seconds = total % 60;
    final tenths = ((ms % 1000) / 100).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.$tenths';
  }

  /// Native payload: speed and freezes.
  Map<String, Object> _nativeAnalysis(ClipAnalysis analysis) => {
        'speedSegments': [for (final s in analysis.speedSegments) s.toJson()],
        'freezePoints': [for (final f in analysis.freezePoints) f.toJson()],
      };

  Future<void> _saveEditedClip() async {
    if (_saving || _failed || _durationMs <= 0) return;
    final startMs = _startMs.round();
    final endMs = _endMs.round();
    if (endMs - startMs < _minimumClipMs) {
      setState(() => _error = 'Selecciona al menos 0,3 segundos de vídeo.');
      return;
    }
    final sourcePath = widget.clip.stored?.filePath;
    if (sourcePath == null) return;

    setState(() { _saving = true; _error = null; });
    _freezeTimer?.cancel();
    try {
      await _player?.pause();
      final db = ref.read(libraryDatabaseProvider);
      final sourceId = widget.clip.clipId;
      if (sourceId == null) throw StateError('No se ha encontrado el identificador del clip original.');
      final sourceRow = await db.clip(sourceId);
      if (sourceRow == null) {
        throw StateError('No se ha encontrado la sesión original en la biblioteca. Vuelve a abrir el clip desde su sesión.');
      }

      // A fresh file id guarantees the source recording is never overwritten.
      final newId = const Uuid().v4();
      final outputPath = p.join(p.dirname(sourcePath), '$newId.mp4');
      final titleBase = (widget.clip.title ?? 'Clip').trim();
      final title = titleBase.isEmpty ? 'Clip recortado' : '$titleBase (editado)';
      // Deep, growable snapshot: the editor controller exposes immutable stroke/point lists.
      // Native-channel serialization must never receive a state-owned unmodifiable collection.
      // The exporter only understands coloured polylines (zones and spotlights arrive as their
      // outline + hatching approximation).
      final rawStrokes = _drawing.toJson();
      // Groups whose element moves: their members carry the track contract (see MotionTrack).
      final movingGroups = <String>{
        for (final stroke in rawStrokes)
          if (stroke['group'] is String && stroke['track'] != null) stroke['group'] as String,
      };
      // Entry start on the trimmed clip's timeline (the native overlay clock).
      final entryStartMs = _entryAtMs - startMs;
      final strokes = rawStrokes
          .map((stroke) {
            final moving = stroke['group'] is String && movingGroups.contains(stroke['group']);
            return <String, Object>{
                'color': stroke['color'] as int,
                'points': [
                  for (final point in stroke['points'] as List)
                    List<double>.from(point as List),
                ],
                if (moving) ...{
                  'group': stroke['group'] as String,
                  'startMs': entryStartMs,
                  if (stroke['role'] is String) 'role': stroke['role'] as String,
                  if (stroke['anchor'] is List) 'anchor': List<double>.from(stroke['anchor'] as List),
                  if (stroke['track'] is List)
                    'track': [for (final key in stroke['track'] as List) List<num>.from(key as List)],
                },
                // Optional thickness (logical px, editor default 5) and opacity; legacy
                // payloads omit them and the native side falls back to its defaults.
                if (stroke['width'] is num) 'width': (stroke['width'] as num).toDouble(),
                if (stroke['opacity'] is num) 'opacity': (stroke['opacity'] as num).toDouble(),
            };
          })
          .toList(growable: true);
      final analysis = _analysisForSave();
      final renderedPath = await _exportChannel.invokeMethod<String>('trimAnnotate', {
        'input': sourcePath,
        'output': outputPath,
        'startMs': startMs,
        'endMs': endMs,
        // Library clips are saved clean: only the trim and the drawings are baked in. Tag labels,
        // the clip name and the brand mark are applied when the clip is exported (see export flow).
        'title': '',
        'tags': const <Object>[],
        'includeWatermark': false,
        'strokes': strokes,
        // Speed segments and freezes (times relative to the trimmed clip) are baked
        // in natively. Omitted when empty so the plain trim path stays untouched.
        if (!analysis.isEmpty) 'analysis': _nativeAnalysis(analysis),
      });
      if (renderedPath == null) throw StateError('El exportador no ha devuelto el vídeo generado.');
      final file = File(renderedPath);
      if (!await file.exists() || await file.length() == 0) {
        throw StateError('El vídeo recortado no existe o está vacío.');
      }

      // The sidecar keeps the editable analysis beside the new clip (times relative to the source
      // trim, i.e. the pre-speed timeline).
      try {
        await ClipAnalysisStore.save(renderedPath, analysis);
      } catch (_) {
        // The analysis is an optional sidecar; the exported clip itself is already valid.
      }

      final now = DateTime.now();
      await db.addClip(ClipsCompanion.insert(
        id: newId,
        sessionId: sourceRow.sessionId,
        // Real instant of the play: original clip moment plus the trim offset.
        requestedAt: sourceRow.requestedAt.add(Duration(milliseconds: startMs.round())),
        cameraTime: Value(sourceRow.cameraTime?.add(Duration(milliseconds: startMs.round()))),
        durationMs: Value(endMs - startMs),
        filePath: renderedPath,
        sizeBytes: await file.length(),
        title: Value(title),
        notes: const Value('vincere:edited:v1'),
        trimStartMs: Value(startMs),
        trimEndMs: Value(endMs),
        createdAt: now,
        updatedAt: now,
      ));
      await db.setClipTags(newId, [for (final tag in widget.tags) tag.id]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Clip recortado y guardado como una copia nueva en la biblioteca.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = 'No se pudo guardar el clip editado: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // region Build

  Widget _videoStack(VideoPlayerController player, {required bool painting}) {
    return AspectRatio(
      aspectRatio: player.value.aspectRatio,
      child: Stack(fit: StackFit.expand, children: [
        VideoPlayer(player),
        TelestratorCanvas(controller: _drawing, enabled: painting, clock: _clock),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final initialized = player?.value.isInitialized ?? false;
    if (_mode == ClipEditMode.paint && initialized) return _buildPaint(context, player!);

    final l10n = AppLocalizations.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: const Text('Editor de clip'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ClipEditMode>(
                  key: const ValueKey('clip-edit-modes'),
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: [
                    ButtonSegment(value: ClipEditMode.trim, icon: const Icon(Icons.content_cut, size: 18), label: Text(l10n.clipEditModeTrim)),
                    ButtonSegment(value: ClipEditMode.paint, icon: const Icon(Icons.draw_outlined, size: 18), label: Text(l10n.clipEditModePaint)),
                    ButtonSegment(value: ClipEditMode.speed, icon: const Icon(Icons.speed, size: 18), label: Text(l10n.clipEditModeSpeed)),
                  ],
                  selected: {_mode},
                  onSelectionChanged: initialized && !_saving ? (s) => _selectMode(s.first) : null,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: initialized
                    ? _videoStack(player!, painting: false)
                    : _failed
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(_error ?? 'No se pudo abrir el vídeo.', textAlign: TextAlign.center),
                          )
                        : const CircularProgressIndicator(),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Fotograma anterior',
                  onPressed: initialized && !_saving ? () async {
                    _freezeTimer?.cancel();
                    await player!.pause();
                    final fps = 30.0;
                    final next = (player.value.position.inMilliseconds - (1000 / fps).round()).clamp(0, _durationMs).toInt();
                    await player.seekTo(Duration(milliseconds: next));
                  } : null,
                  icon: const Icon(Icons.skip_previous),
                ),
                IconButton.filled(
                  key: const ValueKey('clip-edit-play-pause'),
                  iconSize: 38,
                  onPressed: initialized && !_saving ? _togglePreview : null,
                  icon: Icon(player?.value.isPlaying == true ? Icons.pause : Icons.play_arrow),
                ),
                IconButton(
                  tooltip: 'Fotograma siguiente',
                  onPressed: initialized && !_saving ? () async {
                    _freezeTimer?.cancel();
                    await player!.pause();
                    final next = (player.value.position.inMilliseconds +(1000 / 30).round()).clamp(0, _durationMs).toInt();
                    await player.seekTo(Duration(milliseconds: next));
                  } : null,
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            ),
            if (player != null && initialized)
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: player,
                builder: (context, value, _) {
                  final position = value.position.inMilliseconds.clamp(0, _durationMs).toDouble();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: Row(children: [
                      Text(_time(position)),
                      Expanded(
                        child: Slider(
                          key: const ValueKey('clip-edit-preview-position'),
                          min: 0,
                          max: _durationMs.toDouble().clamp(1, double.infinity).toDouble(),
                          value: position.clamp(0, _durationMs.toDouble().clamp(1, double.infinity)).toDouble(),
                          onChangeStart: !_saving ? (_) { _freezeTimer?.cancel(); player.pause(); } : null,
                          onChanged: !_saving ? (ms) {
                            player.seekTo(Duration(milliseconds: ms.round()));
                          } : null,
                        ),
                      ),
                      Text(_time(_durationMs.toDouble())),
                    ]),
                  );
                },
              ),
            AnimatedSize(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
                child: KeyedSubtree(
                  key: ValueKey(_mode),
                  child: _modePanel(context, initialized),
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('clip-edit-save'),
                  onPressed: initialized && !_saving && !_failed && _durationMs > _minimumClipMs ? _saveEditedClip : null,
                  icon: _saving
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Guardando…' : 'Guardar como nuevo clip'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Paint mode: the player takes the whole screen; only "Done" and the floating capsule remain.
  Widget _buildPaint(BuildContext context, VideoPlayerController player) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exitPaint();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(children: [
            Positioned.fill(child: Center(child: _videoStack(player, painting: true))),
            Positioned(
              top: 8,
              right: 12,
              child: FilledButton.icon(
                key: const ValueKey('draw-done'),
                onPressed: _exitPaint,
                icon: const Icon(Icons.check),
                label: Text(l10n.viewerDrawDone),
              ),
            ),
            Positioned(
              top: 8,
              left: 12,
              child: ListenableBuilder(
                listenable: _drawing,
                builder: (context, _) => _drawing.following
                    ? _FollowTransport(
                        player: player,
                        recording: _drawing.recording,
                        onToggle: _togglePreview,
                        onRestart: () async {
                          await player.pause();
                          await player.seekTo(Duration(milliseconds: _entryAtMs));
                        },
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: TelestratorToolbar(controller: _drawing),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _modePanel(BuildContext context, bool initialized) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    switch (_mode) {
      case ClipEditMode.trim:
      case ClipEditMode.paint:
        final duration = _durationMs.toDouble().clamp(1, double.infinity).toDouble();
        final values = RangeValues(
          _startMs.clamp(0, duration).toDouble(),
          _endMs.clamp(_startMs, duration).toDouble(),
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              const Icon(Icons.content_cut, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.clipEditTrimHint)),
              Text(_time(_endMs - _startMs)),
            ]),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text('Inicio ${_time(_startMs)}', style: small), Text('Fin ${_time(_endMs)}', style: small)],
            ),
            RangeSlider(
              values: values,
              min: 0,
              max: duration,
              divisions: (duration / 100).round().clamp(1, 1000).toInt(),
              onChangeStart: initialized && !_saving ? (_) { _freezeTimer?.cancel(); _player?.pause(); } : null,
              onChanged: initialized && !_saving ? _changeRange : null,
            ),
            Align(alignment: Alignment.centerLeft, child: Text(l10n.clipEditDrawingsNote, style: small)),
          ]),
        );
      case ClipEditMode.speed:
        final length = _trimLengthMs.toDouble().clamp(1, double.infinity).toDouble();
        final selected = _selectedSegment != null && _selectedSegment! < _segments.length ? _segments[_selectedSegment!] : null;
        final activeRate = selected?.rate ?? _pendingRate;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.3),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (final r in speedRates)
                  ChoiceChip(
                    key: ValueKey('clip-speed-rate-$r'),
                    label: Text('${r == r.roundToDouble() ? r.toInt() : r}×'),
                    selected: activeRate == r,
                    onSelected: (_) => _setRate(r),
                  ),
                FilledButton.tonalIcon(
                  key: const ValueKey('clip-speed-add'),
                  onPressed: initialized && !_saving ? _addSegment : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.clipEditSpeedAdd),
                ),
              ]),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (final h in _holdOptionsMs)
                  ChoiceChip(
                    label: Text('${h ~/ 1000} s'),
                    selected: _pendingHoldMs == h,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _pendingHoldMs = h);
                    },
                  ),
                OutlinedButton.icon(
                  key: const ValueKey('clip-freeze-add'),
                  onPressed: initialized && !_saving ? _addFreeze : null,
                  icon: const Icon(Icons.pause_circle_outline, size: 18),
                  label: Text(l10n.clipEditFreezeAdd),
                ),
              ]),
              if (selected != null)
                RangeSlider(
                  key: const ValueKey('clip-speed-range'),
                  min: 0,
                  max: length,
                  values: () {
                    final s = selected.startMs.clamp(0, length > 1 ? length - 1 : 0).toDouble();
                    final e = selected.endMs.clamp(s + 1 <= length ? s + 1 : length, length).toDouble();
                    return RangeValues(s, e);
                  }(),
                  onChanged: _changeSegmentRange,
                ),
              if (_segments.isEmpty && _freezes.isEmpty)
                Padding(padding: const EdgeInsets.only(top: 6), child: Text(l10n.clipEditSpeedEmpty, style: small))
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final (i, s) in _segments.indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InputChip(
                          selected: _selectedSegment == i,
                          label: Text('${s.rate}× ${_time(s.startMs.toDouble())}'),
                          onPressed: () {
                            _player?.seekTo(Duration(milliseconds: _startMs.round() + s.startMs));
                            setState(() => _selectedSegment = _selectedSegment == i ? null : i);
                          },
                          onDeleted: () => setState(() {
                            _segments = [..._segments]..removeAt(i);
                            _selectedSegment = null;
                          }),
                        ),
                      ),
                    for (final (i, f) in _freezes.indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InputChip(
                          avatar: const Icon(Icons.ac_unit, size: 16),
                          label: Text('${_time(f.atMs.toDouble())} · ${f.holdMs ~/ 1000} s'),
                          onPressed: () => _player?.seekTo(Duration(milliseconds: _startMs.round() + f.atMs)),
                          onDeleted: () => setState(() => _freezes = [..._freezes]..removeAt(i)),
                        ),
                      ),
                  ]),
                ),
              Padding(padding: const EdgeInsets.only(top: 4), child: Text(l10n.clipEditSpeedPreviewNote, style: small)),
            ]),
          ),
        );
    }
  }

  // endregion
}

/// Play / restart controls and the "recording" indicator shown over the video in follow mode.
class _FollowTransport extends StatelessWidget {
  const _FollowTransport({required this.player, required this.recording, required this.onToggle, required this.onRestart});

  final VideoPlayerController player;
  final bool recording;
  final VoidCallback onToggle;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6), width: 0.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          key: const ValueKey('draw-follow-restart'),
          tooltip: l10n.viewerDrawFollowRestart,
          onPressed: onRestart,
          icon: const Icon(Icons.replay),
        ),
        ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: player,
          builder: (context, value, _) => IconButton.filled(
            key: const ValueKey('draw-follow-play'),
            tooltip: value.isPlaying ? l10n.viewerDrawFollowPause : l10n.viewerDrawFollowPlay,
            onPressed: onToggle,
            icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
          ),
        ),
        AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160),
          child: recording ? _RecordingBadge(label: l10n.viewerDrawRecording) : const SizedBox(width: 8),
        ),
      ]),
    );
  }
}

/// Discreet pulsing dot with a label; the dot uses the theme's error colour so it reads in the
/// light, dark and Vincere blue themes.
class _RecordingBadge extends StatefulWidget {
  const _RecordingBadge({required this.label});

  final String label;

  @override
  State<_RecordingBadge> createState() => _RecordingBadgeState();
}

class _RecordingBadgeState extends State<_RecordingBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('draw-recording'),
      padding: const EdgeInsetsDirectional.only(start: 4, end: 14),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        FadeTransition(
          opacity: Tween(begin: 0.35, end: 1.0).animate(_pulse),
          child: Container(width: 9, height: 9, decoration: BoxDecoration(color: scheme.error, shape: BoxShape.circle)),
        ),
        const SizedBox(width: 6),
        Text(widget.label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSurface)),
      ]),
    );
  }
}
