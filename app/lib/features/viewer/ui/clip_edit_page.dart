import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';
import '../../../app/vincere_app_bar.dart';
import 'package:vincere_handball/app/responsive_scaffold.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/app/ui_kit.dart' show kControlRadius;

import '../../../l10n/app_localizations.dart';
import '../../library/data/library_database.dart';
import '../../library/library_providers.dart';
import '../clips/clip_analysis.dart';
import '../clips/clip_drawings.dart';
import '../clips/telestrator_bitmaps.dart';
import '../clips/clip_transfers.dart';
import '../clips/motion_track.dart';
import '../clips/telestrator_timing.dart';
import '../clips/zoom_region.dart';
import '../player/frame_timeline.dart';
import '../player/player_platform.dart';
import '../tags/tags.dart';
import 'telestrator.dart';
import 'telestrator_layer_timeline.dart';
import 'telestrator_shapes.dart' show TelestratorTool;
import 'telestrator_toolbar.dart';
import 'zoom_frame_editor.dart';

/// Editing modes of the clip editor. Switching mode never discards data: trim, drawings and the
/// analysis (speed, freezes) live in the page state, not in the mode panels.
enum ClipEditMode { trim, paint, speed, zoom, board }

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

class _ClipEditPageState extends ConsumerState<ClipEditPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Playback speed while the telestrator records an element following the action.
  static const _followRate = 0.5;

  static const _exportChannel = MethodChannel('instant_replay/export');
  static const _minimumClipMs = 300;
  static const _holdOptionsMs = [1000, 2000, 3000];

  VideoPlayerController? _player;
  final _drawing = TelestratorController();
  ClipEditMode _mode = ClipEditMode.trim;

  /// Tool whose contextual UI is open (trim / speed); null when none. Paint is the separate `_mode`.
  ClipEditMode? _tool;
  ClipEditMode _modeBeforePaint = ClipEditMode.trim;
  bool _saving = false;

  /// The user left while an export was running: its result must be ignored (no native cancellation).
  bool _abandoned = false;

  /// The page is closing after a successful save: the preview must not be re-created.
  bool _leaving = false;

  /// While the native export runs the video controller is released (old Exynos decoders run out of
  /// codec capacity otherwise); the editor state (layers, zooms, speed, selection) stays in memory.
  bool _playerReleased = false;
  bool _restoring = false;
  String? _restoreError;
  Duration _resumeAt = Duration.zero;
  double _resumeSpeed = 1;
  double _releasedAspect = 16 / 9;

  /// Upper bound for the native re-encode (it may retry up to 3 times).
  static const _exportTimeout = Duration(minutes: 10);
  bool _failed = false;
  int _durationMs = 0;
  double _startMs = 0;
  double _endMs = 0;
  /// Resolved against the locale at build time (set from places without a BuildContext).
  String Function(AppLocalizations l10n)? _error;

  // Temporal telestrator: every drawing is a layer (freeze or window) in source-video ms.
  List<TelestratorElement> _layers = [];
  String? _selectedLayerId;

  /// Layers produced by the drawing on screen. A drawing with several elements (arrow + zone...)
  /// is stored as one layer each; empty = the drawing is new.
  final Set<String> _editingIds = {};

  /// Primary layer being edited in paint mode (null = a new one).
  // ignore: unused_element
  String? get _editingId => _editingIds.isEmpty ? null : _editingIds.first;
  set _editingId(String? id) {
    _editingIds.clear();
    if (id != null) _editingIds.add(id);
  }

  int _editStartMs = 0;

  // Persistence of the layers (see `_flushLayers`): every change marks the state dirty; confirmed
  // changes are written at once, drafts and timing drags after a 400 ms debounce, and whatever is
  // pending is flushed on leaving the page or going to the background.
  final ClipLayerRepository _layerRepo = const SidecarClipLayerRepository();
  bool _layersLoaded = false;
  ScaffoldMessengerState? _messenger;
  AppLocalizations? _l10n;
  bool _dirty = false;
  Timer? _saveDebounce;
  Timer? _draftTimer;
  Future<void> _syncChain = Future<void>.value();
  String _draftSig = '';

  /// Frame grid used to align freeze times. Saved clips are plain MP4 (no `moof`), so the exact
  /// timeline is usually unavailable and the grid is uniform at 30 fps; the residual error is
  /// under one frame (the native exporters align to the nearest real frame anyway).
  FrameTimeline? _frames;

  int _frameMs(int positionMs) {
    final frames = _frames ?? (_durationMs > 0 ? FrameTimeline.uniform(Duration(milliseconds: _durationMs)) : null);
    return frames == null ? positionMs : frames.alignMs(positionMs);
  }
  int? _editLegacyEndMs;
  TelestratorTimingSelection _timing = const TelestratorTimingSelection();

  /// True once the user (or an edited layer) chose a timing; until then new texts default to a
  /// 2.5 s window instead of a freeze.
  bool _timingTouched = false;
  final _sourceMs = ValueNotifier<int>(0); // estimated source time, drives layer visibility
  final _hold = ValueNotifier<int?>(null); // frame on screen while a freeze hold is running

  // Analysis (times relative to the trimmed clip).
  List<SpeedSegment> _segments = [];
  List<FreezePoint> _freezes = [];
  int? _selectedSegment;
  List<ZoomRegion> _zooms = [];
  int? _selectedZoom;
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
    _l10n = AppLocalizations.of(context);
  }


  @override
  void initState() {
    super.initState();
    final stored = widget.clip.stored;
    if (stored == null || stored.filePath == null) {
      _failed = true;
      _error = (l) => l.viewerEditNoLocalFile;
      return;
    }
    _player = stored.createPlayer();
    _player!.addListener(_onPlayer);
    _drawing.motionEnabled = true;
    _drawing.addListener(_onDrawingChanged);
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    // Going to the background: never leave a drawing or a timing change only in memory.
    _draftTimer?.cancel();
    if (_mode == ClipEditMode.paint) {
      unawaited(_commitDrawing(draft: true).then((_) => _flushLayers()));
    } else if (_dirty) {
      unawaited(_flushLayers());
    }
  }

  /// Start of the layer being edited in source-video ms (its own time 0).
  int get _entryAtMs => _editStartMs;

  void _cancelFreeze() {
    _freezeTimer?.cancel();
    _hold.value = null;
  }

  void _syncClock(VideoPlayerController player) {
    final value = player.value;
    final now = _wall.elapsedMilliseconds;
    _playback.sample(positionMs: value.position.inMilliseconds, playing: value.isPlaying, speed: value.playbackSpeed, nowMs: now);
    _clock.value = _playback.read(now) - _entryAtMs;
    _sourceMs.value = _playback.read(now);
    final needTicker = value.isPlaying && (_drawing.hasMotion || _followActive || _layers.isNotEmpty || _zooms.isNotEmpty);
    final ticker = _ticker ??= createTicker((_) {
      final p = _player;
      if (p != null) {
        final t = _playback.read(_wall.elapsedMilliseconds);
        _clock.value = t - _entryAtMs;
        _sourceMs.value = t;
      }
    });
    if (needTicker && !ticker.isActive) ticker.start();
    if (!needTicker && ticker.isActive) ticker.stop();
  }

  /// Follow mode locks the preview at 0.5x (and ignores speed segments / freezes); leaving it
  /// restores the previous speed.
  void _onDrawingChanged() {
    if (_mode == ClipEditMode.paint) _scheduleDraft();
    final following = _drawing.following;
    if (following == _followActive) return;
    _followActive = following;
    final player = _player;
    if (player == null || !player.value.isInitialized) return;
    _cancelFreeze();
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
        _error = duration <= _minimumClipMs ? (l) => l.viewerEditTooShort : null;
      });
      await player.setVolume(0);
      await player.pause();
      await player.seekTo(Duration.zero);
      _frames = FrameTimeline.uniform(player.value.duration);
      unawaited(PlayerPlatform(player).loadTimeline().then((t) {
        if (t != null && mounted && identical(player, _player)) _frames = t;
      }).catchError((Object _) {}));
      final path = widget.clip.stored?.filePath;
      if (path != null) {
        try {
          if (await ClipDrawingsStore.isUnreadable(path) && mounted) {
            // The next save keeps a `.corrupt` copy of the unreadable file before replacing it.
            _messenger?.showSnackBar(SnackBar(
              content: Text(AppLocalizations.of(context).viewerEditSidecarUnreadable),
              duration: const Duration(seconds: 8),
            ));
          }
          final stored = await _layerRepo.load(path);
          _layersLoaded = true;
          if (mounted) setState(() => _layers = stored);
        } catch (error) {
          // Nothing is ever written back over a sidecar that could not be read.
          if (mounted) setState(() => _error = (l) => l.viewerEditReadDrawingsError('$error'));
        }
      }
      if (_followActive && mounted) {
        // Follow mode was switched on before the player was ready: apply its fixed rate now.
        _rateBeforeFollow = player.value.playbackSpeed;
        await player.setPlaybackSpeed(_followRate);
      }
    } catch (error) {
      if (mounted) setState(() { _failed = true; _error = (l) => l.viewerEditOpenError('$error'); });
    }
  }

  int get _trimLengthMs => (_endMs - _startMs).round();

  int _relative(int positionMs) => positionMs - _startMs.round();

  void _onPlayer() {
    final player = _player;
    if (player == null) return;
    if (player.value.hasError && !_failed && mounted) {
      final description = player.value.errorDescription;
      setState(() {
        _failed = true;
        _error = (l) => description ?? l.viewerEditPlaybackError;
      });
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
      // A freeze at the very end of the trim (R = L) still runs its hold before stopping.
      if (!_followActive && _checkFreeze(player, _relative(position), atEnd: true)) return;
      if (_hold.value != null) return; // the end-of-trim hold is running
      _cancelFreeze();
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
    // Same normalisation as the export (`_analysisForSave`): non-1x only, trimmed, no overlaps.
    for (final s in _effectiveSegments) {
      if (s.covers(rel)) rate = s.rate;
    }
    if (player.value.playbackSpeed != rate) player.setPlaybackSpeed(rate);
  }

  /// Manual freezes and the freezes of `freeze` layers, unified on the trimmed-clip axis.
  List<FreezePoint> get _plannedFreezes => planFreezePoints(
        manual: _freezes,
        elements: _layers,
        trimStartMs: _startMs.round(),
        trimEndMs: _endMs.round(),
      );

  bool _checkFreeze(VideoPlayerController player, int rel, {bool atEnd = false}) {
    _firedFreezes.removeWhere((at) => rel < at - 80);
    for (final f in _plannedFreezes) {
      if (_firedFreezes.contains(f.atMs)) continue;
      if (atEnd && f.atMs < _trimLengthMs) continue; // only the freezes anchored at R >= L
      if (rel >= f.atMs && rel < f.atMs + 400) {
        _firedFreezes.add(f.atMs);
        _cancelFreeze();
        final frame = _startMs.round() + f.atMs;
        _hold.value = frame; // layers of this frame (and windows covering it) show during the hold
        player.pause();
        player.seekTo(Duration(milliseconds: frame));
        _freezeTimer = Timer(Duration(milliseconds: f.holdMs), () {
          // The canvas is clean when the video resumes: the hold is over.
          _hold.value = null;
          if (!mounted || _saving) return;
          if (frame >= _endMs.round()) {
            // A freeze anchored at the out-point (R = L) must not resume past it.
            player.pause();
            player.seekTo(Duration(milliseconds: _endMs.round()));
          } else {
            player.play();
          }
        });
        return true;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _cancelFreeze();
    WidgetsBinding.instance.removeObserver(this);
    _saveDebounce?.cancel();
    _draftTimer?.cancel();
    _flushOnDispose();
    final player = _player;
    player?.removeListener(_onPlayer);
    _ticker?.dispose();
    _clock.dispose();
    _sourceMs.dispose();
    _hold.dispose();
    _drawing.removeListener(_onDrawingChanged);
    player?.dispose();
    _drawing.dispose();
    super.dispose();
  }

  /// Pauses and moves the preview one real frame back/forward on the clip's frame grid.
  Future<void> _stepFrame(int delta) async {
    final player = _player;
    if (player == null) return;
    _cancelFreeze();
    await player.pause();
    final frames = _frames ?? FrameTimeline.uniform(Duration(milliseconds: _durationMs));
    final current = frames.indexAt(player.value.position);
    final target = frames.seekTarget(frames.step(current, delta), SeekRule.atOrAfter);
    await player.seekTo(Duration(milliseconds: target.inMilliseconds.clamp(0, _durationMs)));
  }

  Future<void> _togglePreview() async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    _cancelFreeze();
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

  /// Toolbar tap: paint opens the full-screen canvas; trim / speed toggle their contextual UI
  /// (trim handles on the base track, the speed panel) and a second tap closes it.
  void _toggleTool(ClipEditMode tool) {
    HapticFeedback.selectionClick();
    if (tool == ClipEditMode.paint) {
      _enterPaint();
    } else if (tool == ClipEditMode.board) {
      // The board reuses the painting canvas with the court tool (and its court-type selector).
      _enterPaint(tool: TelestratorTool.court);
    } else {
      setState(() {
        _tool = _tool == tool ? null : tool;
        if (_tool != ClipEditMode.zoom) _selectedZoom = null;
      });
    }
  }

  Future<void> _enterPaint({TelestratorTool? tool}) async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    _cancelFreeze();
    if (player.value.isPlaying) await player.pause();
    final position = player.value.position.inMilliseconds;
    // Edit the selected layer when the paused frame belongs to it, else the freeze drawn on this
    // frame, else start a new layer here.
    final target = _layerToEditAt(position);
    _modeBeforePaint = _mode == ClipEditMode.paint ? ClipEditMode.trim : _mode;
    _loadForEditing(target, position);
    if (tool != null) _drawing.tool = tool;
    if (mounted) setState(() => _mode = ClipEditMode.paint);
  }

  TelestratorElement? _layerToEditAt(int position) {
    bool on(TelestratorElement l) => telestratorVisible(
          l.timing,
          positionMs: position,
          holdFrameMs: l.isFreeze ? position : null,
          toleranceMs: 34,
        );
    for (final l in _layers) {
      if (l.id == _selectedLayerId && on(l)) return l;
    }
    for (final l in _layers) {
      if (l.isFreeze && (on(l) || (l.endMs != null && position >= l.atMs && position < l.endMs!))) return l;
    }
    return null;
  }

  /// Loads [target] (or an empty drawing for a new layer at [position]) into the editor controller.
  void _loadForEditing(TelestratorElement? target, int position) {
    _drawing.replaceFromJson([
      if (target != null)
        for (final stroke in target.strokes) Map<String, dynamic>.from(stroke),
    ]);
    _draftSig = jsonEncode(_drawing.toJson());
    _editingId = target?.id;
    _editStartMs = target?.timing.startMs ?? _frameMs(position);
    _editLegacyEndMs = target?.endMs;
    if (target != null) {
      _selectedLayerId = target.id;
      _timingTouched = true;
      _timing = _timing.copyWith(
        mode: target.timing.mode,
        freezeMs: target.timing.freezeMs ?? _timing.freezeMs,
        windowMs: target.isWindow ? target.timing.windowMs : _timing.windowMs,
      );
    }
  }

  TelestratorTiming _timingFor(TelestratorTimingSelection selection, int startMs) =>
      selection.mode == TelestratorTimingMode.freeze
          ? TelestratorTiming.freeze(startMs: startMs, freezeMs: selection.freezeMs)
          : TelestratorTiming.window(startMs: startMs, endMs: startMs + selection.windowMs);

  /// Applies the toolbar selector to the layers being drawn (and shows them on the timeline at once).
  void _onTimingSelection(TelestratorTimingSelection selection) {
    setState(() {
      _timing = selection;
      _timingTouched = true;
      for (final id in _editingIds) {
        final i = _layers.indexWhere((l) => l.id == id);
        if (i >= 0) {
          _layers = upsertElement(_layers, _layers[i].copyWith(timing: _timingFor(selection, _editStartMs)));
        }
      }
    });
    if (_editingIds.isNotEmpty) _markDirty();
  }

  // region Persistence

  /// Marks the layers as changed and writes them after 400 ms without further changes.
  void _markDirty() {
    _dirty = true;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 400), () => unawaited(_flushLayers()));
  }

  /// Writes the in-memory layers to the sidecar (serialised, whole list). On failure the state stays
  /// dirty and the user sees an error with a retry action; returns whether the write succeeded.
  Future<bool> _flushLayers() {
    _saveDebounce?.cancel();
    final path = widget.clip.stored?.filePath;
    // Never overwrite a sidecar that has not been read successfully.
    if (path == null || !_layersLoaded || !_dirty) return Future.value(true);
    final snapshot = _layers;
    final run = _syncChain.then((_) async {
      try {
        await _layerRepo.replaceAll(path, snapshot);
        if (identical(snapshot, _layers)) _dirty = false;
        return true;
      } catch (error) {
        _dirty = true;
        if (mounted) _showSaveError('$error');
        return false;
      }
    });
    _syncChain = run;
    return run;
  }

  void _showSaveError(String detail) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).clipEditSaveError(detail)),
        action: SnackBarAction(label: AppLocalizations.of(context).clipEditRetry, onPressed: () => unawaited(_flushLayers())),
        duration: const Duration(seconds: 8),
      ));
  }

  /// Last chance when the page closes (back gesture, system pop): stores the drawing in progress and
  /// any pending change. The page is already going away, so failures can only be logged.
  void _flushOnDispose() {
    final path = widget.clip.stored?.filePath;
    if (path == null || !_layersLoaded) return;
    var layers = _layers;
    var needed = _dirty;
    var discarded = false;
    if (_mode == ClipEditMode.paint) {
      final plan = _planCommit(removeIfEmpty: false);
      if (plan != null) {
        if (plan.overLimit) {
          discarded = true;
        } else {
          layers = plan.layers;
          needed = true;
        }
      }
    }
    // The context is gone by now: the messenger and strings were captured while the page lived.
    final messenger = _messenger;
    final l10n = _l10n;
    void notify(String Function(AppLocalizations l) text) {
      if (messenger == null || l10n == null) return;
      try {
        messenger.showSnackBar(SnackBar(content: Text(text(l10n)), duration: const Duration(seconds: 8)));
      } catch (_) {
        // The messenger itself may be gone (app closing); nothing else can be done.
      }
    }

    if (discarded) notify((l) => l.viewerEditExitDiscarded(telestratorMaxLayers));
    if (!needed) return;
    final repo = _layerRepo;
    unawaited(_syncChain.then((_) async {
      try {
        await repo.replaceAll(path, layers);
      } catch (_) {
        // One retry (transient I/O); if it fails again the user is told the last edits were lost.
        await repo.replaceAll(path, layers);
      }
    }).catchError((Object error) {
      debugPrint('ClipEditPage: could not save drawings on exit: $error');
      notify((l) => l.viewerEditExitSaveFailed);
    }));
  }

  void _scheduleDraft() {
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted && _mode == ClipEditMode.paint) unawaited(_commitDrawing(draft: true));
    });
  }

  /// Layers that result from storing the drawing on screen: one layer per element (see
  /// `TelestratorController.toLayers`), reusing the ids of this session's layers of the same kind.
  /// Pure (no state is touched), so it can also run from `dispose`. Null when there is nothing to do.
  ({List<TelestratorElement> layers, List<String> ids, bool overLimit})? _planCommit({required bool removeIfEmpty}) {
    final parts = _drawing.toLayers();
    final session = _editingIds.toSet();
    if (parts.isEmpty) {
      if (!removeIfEmpty || session.isEmpty) return null;
      return (layers: [for (final l in _layers) if (!session.contains(l.id)) l], ids: const [], overLimit: false);
    }
    final previous = {for (final l in _layers) l.id: l};
    var next = [for (final l in _layers) if (!session.contains(l.id)) l];
    final reusable = [...session];
    final ids = <String>[];
    var z = nextLayerZ(next);
    for (final part in parts) {
      final at = reusable.indexWhere((id) => previous[id]?.kind == part.kind);
      final old = at >= 0 ? previous[reusable.removeAt(at)] : null;
      final id = old?.id ?? const Uuid().v4();
      final stored = [for (final s in part.strokes) Map<String, Object?>.from(s)];
      // A new text appears over a short window (the picture keeps playing) unless the user chose.
      var timing = part.kind == OverlayLayerKind.text && old == null && !_timingTouched
          ? TelestratorTiming.window(startMs: _editStartMs, endMs: _editStartMs + telestratorWindowDefaultMs)
          : _timingFor(_timing, _editStartMs);
      if (timing.isWindow) {
        // A recorded motion longer than the window extends it so the element is never cut off.
        final needed = _editStartMs + strokesTrackDurationMs(stored);
        if (needed > timing.endMs!) timing = TelestratorTiming.window(startMs: timing.startMs, endMs: needed);
      }
      next.add(TelestratorElement(
        id: id,
        atMs: timing.startMs,
        strokes: stored,
        timing: timing,
        endMs: timing.isFreeze ? (old?.endMs ?? _editLegacyEndMs) : null,
        origin: old?.origin ?? 'authored',
        style: old?.style,
        kind: part.kind,
        z: old?.z ?? z++,
      ));
      ids.add(id);
    }
    final overLimit = next.length > telestratorMaxLayers && next.length > _layers.length;
    next.sort((a, b) => a.atMs.compareTo(b.atMs));
    return (layers: next, ids: ids, overLimit: overLimit);
  }

  /// Stores the drawing on screen as layers, one per element, and persists them at once (a
  /// [draft] is stored after the debounce instead and never removes layers). Returns false when the
  /// drawing was rejected (layer limit): the drawing stays on screen and the user is told.
  /// A write failure is not a rejection: the layers stay in memory, dirty, with a retry offered.
  Future<bool> _commitDrawing({bool draft = false}) async {
    if (!mounted) return false;
    final signature = jsonEncode(_drawing.toJson());
    if (draft && signature == _draftSig) return true;
    final plan = _planCommit(removeIfEmpty: !draft);
    if (plan == null) return true;
    if (plan.overLimit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).telestratorLayerLimit(telestratorMaxLayers))),
      );
      return false;
    }
    _draftSig = signature;
    setState(() {
      _layers = plan.layers;
      _editingIds
        ..clear()
        ..addAll(plan.ids);
      if (plan.ids.isNotEmpty) {
        _selectedLayerId = plan.ids.first;
      } else if (_selectedLayerId != null && !_layers.any((l) => l.id == _selectedLayerId)) {
        _selectedLayerId = null;
      }
    });
    _dirty = true;
    if (draft) {
      _markDirty();
    } else {
      await _flushLayers();
    }
    return true;
  }

  // endregion

  /// Leaves paint mode and stores the drawing beside the clip as temporal layers.
  Future<void> _exitPaint() async {
    if (_mode != ClipEditMode.paint) return;
    HapticFeedback.selectionClick();
    _draftTimer?.cancel();
    _drawing.following = false; // restores the playback speed
    await _player?.pause();
    // Over the layer limit the drawing is kept on screen instead of being thrown away.
    if (!await _commitDrawing()) return;
    _editingId = null;
    if (mounted) setState(() => _mode = _modeBeforePaint);
  }

  // endregion

  // region Layers

  Future<void> _selectLayer(String id) async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    final layer = _layers.where((l) => l.id == id).firstOrNull;
    if (layer == null) return;
    if (_selectedLayerId == id && _mode != ClipEditMode.paint) {
      setState(() => _selectedLayerId = null);
      return;
    }
    _cancelFreeze();
    await player.pause();
    if (_mode == ClipEditMode.paint && !_editingIds.contains(id)) {
      // Switching layers while painting stores the current ones first.
      _drawing.following = false;
      _draftTimer?.cancel();
      if (!await _commitDrawing()) return;
      final fresh = _layers.where((l) => l.id == id).firstOrNull;
      _loadForEditing(fresh, layer.timing.startMs);
    }
    await player.seekTo(Duration(milliseconds: layer.timing.startMs));
    if (mounted) setState(() => _selectedLayerId = id);
  }

  Future<void> _onLayerTiming(String id, TelestratorTiming timing) async {
    final i = _layers.indexWhere((l) => l.id == id);
    if (i < 0) return;
    final old = _layers[i];
    if (timing.isFreeze && timing.startMs != old.timing.startMs) {
      timing = timing.moveTo(_frameMs(timing.startMs));
    }
    final moved = timing.startMs != old.timing.startMs;
    final element = TelestratorElement(
      id: old.id,
      atMs: timing.startMs,
      strokes: old.strokes,
      timing: timing,
      endMs: timing.isFreeze && !moved ? old.endMs : null,
      origin: old.origin,
      kind: old.declaredKind,
      z: old.z,
      style: old.style,
    );
    setState(() {
      _layers = upsertElement(_layers, element);
      if (_mode == ClipEditMode.paint && _editingIds.contains(id)) {
        _editStartMs = timing.startMs;
        _timing = _timing.copyWith(
          mode: timing.mode,
          freezeMs: timing.freezeMs,
          windowMs: timing.isWindow ? timing.windowMs : _timing.windowMs,
        );
      }
    });
    // Drags emit many changes: written once the layer rests (400 ms); failures are shown.
    _markDirty();
  }

  Future<void> _deleteLayer(String id) async {
    final layer = _layers.where((l) => l.id == id).firstOrNull;
    if (layer == null) return;
    setState(() {
      _layers = removeElementById(_layers, id);
      if (_selectedLayerId == id) _selectedLayerId = null;
      if (_editingIds.remove(id) && _editingIds.isEmpty) {
        _drawing.replaceFromJson(const []);
        _draftSig = jsonEncode(_drawing.toJson());
      }
    });
    _dirty = true;
    await _flushLayers();
  }
  void _moveLayerZ(String id, int delta) {
    setState(() => _layers = moveLayerZ(_layers, id, delta));
    _markDirty();
  }

  void _duplicateLayer(String id) {
    final layer = _layers.where((l) => l.id == id).firstOrNull;
    if (layer == null) return;
    if (_layers.length >= telestratorMaxLayers) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).telestratorLayerLimit(telestratorMaxLayers))),
      );
      return;
    }
    final copy = TelestratorElement(
      id: const Uuid().v4(),
      atMs: layer.timing.startMs,
      strokes: [for (final s in layer.strokes) Map<String, Object?>.from(s)],
      timing: layer.timing,
      endMs: layer.endMs,
      kind: layer.kind,
      z: nextLayerZ(_layers),
      style: layer.style,
    );
    setState(() {
      _layers = upsertElement(_layers, copy);
      _selectedLayerId = copy.id;
    });
    _markDirty();
  }

  /// Reopens [id] in the paint canvas (switching layer when already painting).
  Future<void> _editLayer(String id) async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    final layer = _layers.where((l) => l.id == id).firstOrNull;
    if (layer == null) return;
    if (_mode == ClipEditMode.paint) {
      if (!_editingIds.contains(id)) await _selectLayer(id);
      return;
    }
    _cancelFreeze();
    await player.pause();
    await player.seekTo(Duration(milliseconds: layer.timing.startMs));
    _modeBeforePaint = _mode;
    _loadForEditing(layer, layer.timing.startMs);
    if (mounted) setState(() => _mode = ClipEditMode.paint);
  }

  Future<void> _seekTo(int ms) async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    _cancelFreeze();
    await player.pause();
    await player.seekTo(Duration(milliseconds: ms.clamp(0, _durationMs).toInt()));
  }

  /// Stores the drawing as layers and leaves a clean canvas (still in paint mode) for the next one.
  Future<void> _confirmLayer() async {
    if (_mode != ClipEditMode.paint || _drawing.isEmpty) return;
    _draftTimer?.cancel();
    _drawing.following = false;
    await _player?.pause();
    if (!await _commitDrawing()) return;
    _editingId = null;
    _drawing.replaceFromJson(const []);
    _draftSig = jsonEncode(_drawing.toJson());
    _editLegacyEndMs = null;
    final position = _player?.value.position.inMilliseconds ?? _editStartMs;
    if (mounted) setState(() => _editStartMs = _frameMs(position));
  }

  /// Timeline height cap: 26% of the available height, never below 120 nor above 220 dp.
  static double _timelineCap(double avail) => (avail * 0.26).clamp(120.0, 220.0).toDouble();

  Widget _layerTimeline({required bool enabled, double? maxHeight, double? maxLaneRows}) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: _layerTimelineRaw(enabled: enabled, maxHeight: maxHeight, maxLaneRows: maxLaneRows),
      );

  Widget _layerTimelineRaw({required bool enabled, double? maxHeight, double? maxLaneRows}) => TelestratorLayerTimeline(
        maxHeight: maxHeight,
        maxLaneRows: maxLaneRows,
        layers: _layers,
        selectedId: _selectedLayerId,
        durationMs: _durationMs,
        trimStartMs: _startMs.round(),
        trimEndMs: _endMs.round(),
        positionMs: _sourceMs,
        enabled: enabled && !_saving,
        editingIds: _editingIds,
        onSelect: _selectLayer,
        onTimingChanged: _onLayerTiming,
        onDelete: _deleteLayer,
        onEdit: _editLayer,
        onDuplicate: _duplicateLayer,
        onMoveZ: _moveLayerZ,
        onSeek: _seekTo,
        showBaseTrack: true,
        trimEditing: _tool == ClipEditMode.trim,
        minTrimMs: _minimumClipMs,
        onTrimStart: () {
          _cancelFreeze();
          _player?.pause();
        },
        onTrimChanged: (s, e) => _changeRange(RangeValues(s.toDouble(), e.toDouble())),
        speedSegments: _tool == ClipEditMode.speed ? _segments : null,
        selectedSpeedIndex: _selectedSegment,
        onSpeedSelect: _selectSegment,
        onSpeedChanged: _changeSegmentRange,
        onSpeedDragStart: () {
          _cancelFreeze();
          _player?.pause();
        },
        zoomRegions: _tool == ClipEditMode.zoom ? _zooms : null,
        selectedZoomIndex: _selectedZoom,
        onZoomSelect: _selectZoom,
        onZoomChanged: _changeZoomRange,
        onZoomDragStart: () {
          _cancelFreeze();
          _player?.pause();
        },
      );

  // endregion

  // region Zoom editing

  ZoomRegion? get _selectedZoomRegion {
    final i = _selectedZoom;
    return i != null && i < _zooms.length ? _zooms[i] : null;
  }

  /// New region (3 s, ease 300 ms) at the playhead in the nearest free gap; never overlaps.
  void _addZoom([ZoomRect? rect]) {
    final player = _player;
    if (player == null) return;
    final range = freeZoomRange(
      _zooms,
      atMs: _relative(player.value.position.inMilliseconds).clamp(0, _trimLengthMs).toInt(),
      lengthMs: _trimLengthMs,
    );
    if (range == null) return;
    HapticFeedback.selectionClick();
    final region = ZoomRegion(
      id: const Uuid().v4(),
      startMs: range.start,
      endMs: range.end,
      rect: rect ?? ZoomPresets.center,
    );
    setState(() {
      _zooms = normalizeZoomRegions([..._zooms, region]);
      _selectedZoom = _zooms.indexWhere((z) => z.id == region.id);
    });
  }

  void _selectZoom(int? index) {
    if (index == _selectedZoom) return;
    if (index != null && index < _zooms.length) {
      _player?.seekTo(Duration(milliseconds: _startMs.round() + _zooms[index].startMs));
    }
    setState(() => _selectedZoom = index);
  }

  void _deleteZoom() {
    final i = _selectedZoom;
    if (i == null || i >= _zooms.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _zooms = [..._zooms]..removeAt(i);
      _selectedZoom = null;
    });
  }

  /// The timeline already clamps the range to the neighbours, so order and no-overlap are kept.
  void _changeZoomRange(int i, int start, int end) {
    if (i >= _zooms.length || end - start < 1) return;
    setState(() => _zooms = [..._zooms]..[i] = _zooms[i].copyWith(startMs: start, endMs: end));
  }

  void _setZoomRect(ZoomRect rect) {
    final i = _selectedZoom;
    if (i == null || i >= _zooms.length) return;
    setState(() => _zooms = [..._zooms]..[i] = _zooms[i].copyWith(rect: rect));
  }

  /// A preset reframes the selected region, or creates a region when none is selected.
  void _applyZoomPreset(ZoomRect rect) {
    HapticFeedback.selectionClick();
    if (_selectedZoomRegion == null) {
      _addZoom(rect);
    } else {
      _setZoomRect(rect);
    }
  }

  /// Accessible alternative to the pinch: grows / shrinks the framing by [factor] (>1 = closer).
  void _nudgeZoom(double factor) {
    final region = _selectedZoomRegion;
    if (region == null) return;
    HapticFeedback.selectionClick();
    _setZoomRect(adjustZoomRect(region.rect, scale: factor));
  }

  // endregion

  // region Analysis editing

  void _addSegment() {
    final player = _player;
    if (player == null) return;
    final length = _trimLengthMs;
    if (length < speedMinSegmentMs) return;
    // Fits in the free gap nearest to the playhead; segments never overlap.
    final range = freeSpeedRange(_segments, atMs: _relative(player.value.position.inMilliseconds), lengthMs: length);
    if (range == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _segments = normalizeSpeedSegments(
          [..._segments, SpeedSegment(startMs: range.start, endMs: range.end, rate: _pendingRate)]);
      _selectedSegment = _segments.indexWhere((s) => s.startMs == range.start && s.endMs == range.end);
    });
  }

  void _selectSegment(int? index) {
    if (index == _selectedSegment) return;
    if (index != null && index < _segments.length) {
      _player?.seekTo(Duration(milliseconds: _startMs.round() + _segments[index].startMs));
    }
    setState(() => _selectedSegment = index);
  }

  void _deleteSegment(int i) {
    if (i >= _segments.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _segments = [..._segments]..removeAt(i);
      _selectedSegment = null;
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

  /// The timeline already clamps the range to the neighbours, so order and no-overlap are kept.
  void _changeSegmentRange(int i, int start, int end) {
    if (i >= _segments.length || end - start < 1) return;
    setState(() => _segments = [..._segments]..[i] = _segments[i].copyWith(startMs: start, endMs: end));
  }

  void _addFreeze() {
    final player = _player;
    if (player == null) return;
    final at = _relative(_frameMs(player.value.position.inMilliseconds)).clamp(0, _trimLengthMs).toInt();
    HapticFeedback.selectionClick();
    setState(() {
      _freezes = [..._freezes.where((f) => f.atMs != at), FreezePoint(atMs: at, holdMs: _pendingHoldMs)]
        ..sort((a, b) => a.atMs.compareTo(b.atMs));
    });
  }

  /// Speed segments exactly as the export receives them; the preview plays these.
  List<SpeedSegment> get _effectiveSegments => normalizeSpeedSegments([
        for (final s in _segments)
          if (s.rate != 1) s,
      ], lengthMs: _trimLengthMs);

  ClipAnalysis _analysisForSave() {
    final length = _trimLengthMs;
    return ClipAnalysis(
      speedSegments: _effectiveSegments,
      freezePoints: [
        for (final f in _freezes)
          if (f.atMs <= length) f,
      ],
      zoomRegions: normalizeZoomRegions(_zooms, lengthMs: length),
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
    final l10n = AppLocalizations.of(context);
    if (_saving || _failed || _durationMs <= 0) return;
    final startMs = _startMs.round();
    final endMs = _endMs.round();
    if (endMs - startMs < _minimumClipMs) {
      setState(() => _error = (l) => l.viewerEditMinSelection);
      return;
    }
    final sourcePath = widget.clip.stored?.filePath;
    if (sourcePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.viewerAuditNoSource)));
      return;
    }

    // Layers entirely outside the trim cannot be baked in: tell the user before they are left out.
    final outside = layersOutsideTrim(_layers, trimStartMs: startMs, trimEndMs: endMs);
    if (outside.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLocalizations.of(dialogContext).clipEditOutsideTitle),
          content: Text(
            outside.length == 1
                ? AppLocalizations.of(dialogContext).clipEditOutsideOne
                : AppLocalizations.of(dialogContext).clipEditOutsideMany(outside.length),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(dialogContext).clipEditCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(dialogContext).clipEditContinue),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    // The source sidecar must be on disk first; a failure is already reported to the user.
    _draftTimer?.cancel();
    await _flushLayers();
    if (!mounted) return;

    setState(() { _saving = true; _error = null; });
    _cancelFreeze();
    TelestratorBitmaps? bitmaps;
    String? writtenPath;
    try {
      await _player?.pause();
      final db = ref.read(libraryDatabaseProvider);
      final sourceId = widget.clip.clipId;
      if (sourceId == null) throw StateError(l10n.viewerEditMissingClipId);
      final sourceRow = await db.clip(sourceId);
      if (sourceRow == null) throw StateError(l10n.viewerEditMissingSession);

      // A fresh file id guarantees the source recording is never overwritten.
      final newId = const Uuid().v4();
      final outputPath = p.join(p.dirname(sourcePath), '$newId.mp4');
      final titleBase = (widget.clip.title ?? l10n.viewerEditDefaultTitle).trim();
      final title = titleBase.isEmpty ? l10n.viewerEditTrimmedTitle : l10n.viewerEditEditedTitle(titleBase);
      // Every layer visible inside the trim, bottom to top by z, each stroke carrying layerId/z/
      // kind and its `visibility` on the trimmed-clip axis (see telestratorExportStrokes). The
      // exporter only understands coloured polylines (zones and spotlights arrive as their
      // outline + hatching approximation).
      final strokes = telestratorExportStrokes(_layers, trimStartMs: startMs, trimEndMs: endMs);
      // Texts are rasterised here (Dart, theme font) and travel as PNG `bitmaps` beside `strokes`.
      bitmaps = await telestratorExportBitmaps(
        _layers,
        trimStartMs: startMs,
        trimEndMs: endMs,
        outputSize: telestratorRasterSize(_player?.value.size ?? Size.zero),
      );
      final analysis = _analysisForSave();
      // Free the decoder/surface held by the preview before the native transcoder asks for one.
      await _releasePlayerForExport();
      if (!mounted) return;
      // Manual freezes and the freezes of `freeze` layers become one list for the native side;
      // only the manual analysis is kept in the clip's sidecar.
      final nativeAnalysis = analysis.copyWith(
        freezePoints: planFreezePoints(
          manual: analysis.freezePoints,
          elements: _layers,
          trimStartMs: startMs,
          trimEndMs: endMs,
        ),
      );
      final exportFuture = _exportChannel.invokeMethod<String>('trimAnnotate', {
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
        if (!bitmaps.isEmpty) 'bitmaps': bitmaps.items,
        // Speed segments and freezes (times relative to the trimmed clip) are baked
        // in natively. Omitted when empty so the plain trim path stays untouched.
        if (nativeAnalysis.speedSegments.isNotEmpty || nativeAnalysis.freezePoints.isNotEmpty)
          'analysis': _nativeAnalysis(nativeAnalysis),
        // Tactical zooms on the trimmed axis (before speed); applied after the drawings so they zoom with the picture.
        if (nativeAnalysis.zoomRegions.isNotEmpty) 'zooms': nativeZoomsPayload(nativeAnalysis.zoomRegions),
      });
      final String? renderedPath;
      try {
        renderedPath = await exportFuture.timeout(_exportTimeout);
      } on TimeoutException {
        // No native cancellation: whatever it writes later is deleted as soon as it arrives.
        unawaited(exportFuture.then((late) => _deleteQuietly(late ?? outputPath), onError: (_) => _deleteQuietly(outputPath)));
        if (mounted && !_abandoned) setState(() => _error = (l) => l.viewerAuditExportTimeout);
        return;
      }
      writtenPath = renderedPath;
      if (_abandoned || !mounted) {
        await _deleteQuietly(renderedPath ?? outputPath);
        return;
      }
      if (renderedPath == null) throw StateError(l10n.viewerEditExporterNoOutput);
      final file = File(renderedPath);
      if (!await file.exists() || await file.length() == 0) {
        throw StateError(l10n.viewerEditOutputEmpty);
      }

      // The sidecar keeps the editable analysis beside the new clip (times relative to the source
      // trim, i.e. the pre-speed timeline).
      String? sidecarWarning;
      try {
        await ClipAnalysisStore.save(renderedPath, analysis);
      } catch (error) {
        // The analysis is an optional sidecar; the exported clip itself is already valid.
        sidecarWarning = l10n.viewerEditSidecarWarning('$error');
      }

      final now = DateTime.now();
      try {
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
      } catch (_) {
        // The row was not (fully) written: do not leave the exported MP4 orphaned.
        await db.deleteClips([newId]).then((_) {}, onError: (_) {});
        await _deleteQuietly(renderedPath);
        writtenPath = null;
        rethrow;
      }
      if (!mounted) return;
      // The drawings are baked into the new video (not written as a sidecar: that would draw them
      // twice, and speed changes / holds shift the timeline). Say so explicitly.
      final baked = strokes.isNotEmpty || !bitmaps.isEmpty;
      final zoomed = analysis.zoomRegions.isNotEmpty;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.viewerEditSavedCopy +
                (baked ? ' ${l10n.viewerEditSavedBaked}' : '') +
                (zoomed ? ' ${l10n.viewerZoomSavedBaked}' : '') +
                (sidecarWarning == null ? '' : ' $sidecarWarning'),
          ),
          duration: Duration(seconds: baked || sidecarWarning != null ? 8 : 4),
        ),
      );
      _leaving = true;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (writtenPath != null) await _deleteQuietly(writtenPath);
      if (mounted) setState(() => _error = (l) => l.viewerEditSaveFailed('$error'));
    } finally {
      await bitmaps?.dispose();
      if (mounted) setState(() => _saving = false);
      // Success, error, timeout: bring the preview back where it was (not if the user left).
      if (mounted && !_abandoned && !_leaving) unawaited(_restorePlayer());
    }
  }

  /// Pauses and disposes the preview controller, remembering position and speed. The video widget is
  /// replaced by a placeholder first so no surface keeps referencing the controller.
  Future<void> _releasePlayerForExport() async {
    final player = _player;
    if (player == null) return;
    final value = player.value;
    _resumeAt = value.position;
    _resumeSpeed = value.playbackSpeed;
    if (value.isInitialized && value.aspectRatio > 0) _releasedAspect = value.aspectRatio;
    _cancelFreeze();
    _ticker?.stop();
    _wasPlaying = false;
    player.removeListener(_onPlayer);
    setState(() {
      _player = null;
      _playerReleased = true;
      _restoreError = null;
    });
    // Let the frame drop the VideoPlayer widget before the controller (and its surface) goes away.
    // Timeout: with the app in background no frame is scheduled and endOfFrame would never complete.
    await WidgetsBinding.instance.endOfFrame.timeout(const Duration(milliseconds: 800), onTimeout: () {});
    try {
      await player.pause();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (error) {
      debugPrint('ClipEditPage: player.dispose failed: $error');
    }
  }

  /// Re-creates and initialises the controller at the position it had before the export.
  Future<void> _restorePlayer() async {
    if (!mounted || _player != null || _restoring || !_playerReleased) return;
    final stored = widget.clip.stored;
    if (stored == null) return;
    _restoring = true;
    final player = stored.createPlayer();
    setState(() {
      _player = player;
      _restoreError = null;
    });
    try {
      await player.initialize();
      if (!mounted || !identical(player, _player)) return;
      await player.setVolume(0);
      await player.pause();
      await player.seekTo(_resumeAt);
      await player.setPlaybackSpeed(_followActive ? _followRate : _resumeSpeed);
      if (!mounted || !identical(player, _player)) return;
      player.addListener(_onPlayer);
      _syncClock(player);
      setState(() => _playerReleased = false);
    } catch (error) {
      if (identical(player, _player)) _player = null;
      unawaited(player.dispose().catchError((Object _) {}));
      if (mounted) setState(() => _restoreError = '$error');
    } finally {
      _restoring = false;
    }
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  /// There is no native cancellation: leaving only makes the result be ignored (and its file deleted).
  Future<void> _confirmLeaveWhileSaving() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l = AppLocalizations.of(dialogContext);
        return AlertDialog(
          title: Text(l.viewerAuditLeaveTitle),
          content: Text(l.viewerAuditLeaveBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(l.viewerAuditLeaveStay)),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(l.viewerAuditLeaveExit)),
          ],
        );
      },
    );
    if (leave != true || !mounted) return;
    _abandoned = true;
    Navigator.of(context).pop(false);
  }

  // region Build

  Widget _videoStack(VideoPlayerController player, {required bool painting}) {
    final framing = !painting && _tool == ClipEditMode.zoom ? _selectedZoomRegion : null;
    // Drawings and texts are anchored to the picture, so they sit inside the zoomed content. While a
    // framing is being edited (or painting) the full frame is shown.
    return AspectRatio(
      aspectRatio: player.value.aspectRatio,
      child: Stack(fit: StackFit.expand, children: [
        ZoomPreview(
          zooms: _zooms,
          trimStartMs: _startMs.round(),
          sourceMs: _sourceMs,
          enabled: !painting && framing == null,
          child: Stack(fit: StackFit.expand, children: [
            VideoPlayer(player),
            if (painting)
              TelestratorCanvas(controller: _drawing, enabled: true, clock: _clock)
            else
              IgnorePointer(
                child: _LayersOverlay(layers: _layers, sourceMs: _sourceMs, hold: _hold, paused: !player.value.isPlaying),
              ),
          ]),
        ),
        if (framing != null) ZoomFrameEditor(rect: framing.rect, enabled: !_saving, onChanged: _setZoomRect),
      ]),
    );
  }

  /// Stands in for the video while its controller is released for the native export (or being
  /// re-created afterwards); keeps the picture box so the 58% layout does not move.
  Widget _releasedPlaceholder(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final failed = _restoreError != null;
    return AspectRatio(
      aspectRatio: _releasedAspect,
      child: DecoratedBox(
        key: const ValueKey('clip-edit-player-released'),
        decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(fit: BoxFit.scaleDown, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 280), child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (failed) ...[
                Text(
                  l10n.viewerExportRestoreFailed(_restoreError!),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.error),
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  key: const ValueKey('clip-edit-restore-retry'),
                  onPressed: _restoring || _saving ? null : _restorePlayer,
                  child: Text(l10n.viewerExportRetry),
                ),
              ] else ...[
                Icon(Icons.movie_creation_outlined, color: scheme.onSurfaceVariant),
                const SizedBox(height: 8),
                Text(
                  l10n.viewerExportPlayerReleased,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ]))),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final initialized = player?.value.isInitialized ?? false;
    if (_mode == ClipEditMode.paint && initialized && !_playerReleased) return _buildPaint(context, player!);

    final l10n = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);
    // Phone in landscape: compact AppBar and a side panel instead of a bottom zone.
    final phoneLandscape = screen.width > screen.height && screen.height < 560;
    final canSave = initialized && !_saving && !_failed && _durationMs > _minimumClipMs;
    return PopScope(
      canPop: !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _saving) _confirmLeaveWhileSaving();
      },
      child: Scaffold(
        appBar: VincereAppBar(
          brand: BrandMode.markOnly,
          bottom: _saving
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(30),
                  child: Semantics(
                    liveRegion: true,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const LinearProgressIndicator(minHeight: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                        child: Text(l10n.viewerAuditExporting, style: Theme.of(context).textTheme.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                  ),
                )
              : null,
          toolbarHeight: phoneLandscape ? 44 : null,
          title: Text(l10n.viewerEditTitle),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              // The header is a single row: very large text would push the title and navigation out.
              child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.34, child: FilledButton.tonal(
                key: const ValueKey('clip-edit-save'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 14)),
                onPressed: canSave ? _saveEditedClip : null,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _saving
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined, size: 18),
                  const SizedBox(width: 6),
                  Text(_saving ? l10n.viewerEditSaving : l10n.viewerLayoutSave),
                ]),
              )),
            ),
          ],
        ),
        body: SafeArea(
          child: WideContentFrame(
            maxWidth: 1280,
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final h = box.maxHeight;
              final tablet = screen.shortestSide >= 600;
              final twoPane = phoneLandscape || w >= 900;
              final playerArea = Center(
                child: _playerReleased
                    ? _releasedPlaceholder(l10n)
                    : initialized
                    ? _videoStack(player!, painting: false)
                    : _failed
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(_error?.call(l10n) ?? l10n.viewerEditOpenFallback, textAlign: TextAlign.center),
                          )
                        : const CircularProgressIndicator(),
              );
              if (twoPane) {
                // Player and controls side by side; the player box depends only on the available
                // size, never on the layers or the open panel.
                final panelWidth = phoneLandscape ? math.min(340.0, w * 0.45) : w * 0.4;
                return Row(children: [
                  Expanded(child: playerArea),
                  SizedBox(
                    key: const ValueKey('clip-edit-side-panel'),
                    width: panelWidth,
                    child: _bottomZone(
                      context,
                      player,
                      initialized,
                      timelineMax: phoneLandscape ? h : (h * 0.45).clamp(200.0, 420.0).toDouble(),
                      laneRows: phoneLandscape ? 2 : null,
                    ),
                  ),
                ]);
              }
              // Vertical: guaranteed player height (58% phone, 60% tablet) computed from the available
              // height; the rest belongs to the bottom zone whose Expanded is the timeline.
              final playerHeight = h * (tablet ? 0.60 : 0.58);
              return Column(children: [
                SizedBox(key: const ValueKey('clip-edit-player-area'), height: playerHeight, width: double.infinity, child: playerArea),
                Expanded(child: _bottomZone(context, player, initialized, timelineMax: _timelineCap(h))),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  /// Height reserved for the tool bar (4 dp padding + 48 dp buttons); the context sheet sits above it.
  static const _toolBarExtent = 52.0;

  /// Everything under (or beside) the player: transport + scrubber in one row, the timeline in the
  /// Expanded slot, the tool bar, and the context sheet floating above the tool bar.
  Widget _bottomZone(
    BuildContext context,
    VideoPlayerController? player,
    bool initialized, {
    required double timelineMax,
    double? laneRows,
  }) {
    final l10n = AppLocalizations.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(builder: (context, zone) {
      final sheetMax = math.max(zone.maxHeight * 0.30, 110.0);
      return Stack(children: [
        Column(children: [
          _transportRow(l10n, player, initialized, showTotal: zone.maxWidth >= 340 && MediaQuery.textScalerOf(context).scale(10) <= 15),
          Expanded(
            child: initialized || _playerReleased
                ? Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                      child: _layerTimeline(enabled: true, maxHeight: timelineMax, maxLaneRows: laneRows),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Text(_error!(l10n), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          SizedBox(height: _toolBarExtent, child: _toolBar(context, enabled: initialized && !_saving)),
        ]),
        Positioned(
          left: 0,
          right: 0,
          bottom: _toolBarExtent,
          child: _contextSheet(context, initialized, sheetMax, reduce),
        ),
      ]);
    });
  }

  /// Previous / play / next + scrubber + times in a single row.
  Widget _transportRow(AppLocalizations l10n, VideoPlayerController? player, bool initialized, {required bool showTotal}) {
    final tabular = Theme.of(context).textTheme.labelSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final timeScaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    const compact = BoxConstraints(minWidth: 44, minHeight: 44);
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [
          IconButton(
            tooltip: l10n.viewerReviewPrevFrame,
            constraints: compact,
            padding: EdgeInsets.zero,
            onPressed: initialized && !_saving ? () => _stepFrame(-1) : null,
            icon: const Icon(Icons.skip_previous),
          ),
          IconButton.filled(
            key: const ValueKey('clip-edit-play-pause'),
            iconSize: 26,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: EdgeInsets.zero,
            onPressed: initialized && !_saving ? _togglePreview : null,
            icon: Icon(player?.value.isPlaying == true ? Icons.pause : Icons.play_arrow),
          ),
          IconButton(
            tooltip: l10n.viewerReviewNextFrame,
            constraints: compact,
            padding: EdgeInsets.zero,
            onPressed: initialized && !_saving ? () => _stepFrame(1) : null,
            icon: const Icon(Icons.skip_next),
          ),
          if (player != null && initialized)
            Expanded(
              child: ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: player,
                builder: (context, value, _) {
                  final position = value.position.inMilliseconds.clamp(0, _durationMs).toDouble();
                  final max = _durationMs.toDouble().clamp(1, double.infinity).toDouble();
                  return Row(children: [
                    Text(_time(position), style: tabular, textScaler: timeScaler),
                    Expanded(
                      child: Slider(
                        key: const ValueKey('clip-edit-preview-position'),
                        min: 0,
                        max: max,
                        value: position.clamp(0, max).toDouble(),
                        onChangeStart: !_saving ? (_) { _cancelFreeze(); player.pause(); } : null,
                        onChanged: !_saving ? (ms) {
                          player.seekTo(Duration(milliseconds: ms.round()));
                        } : null,
                      ),
                    ),
                    if (showTotal) Text(_time(_durationMs.toDouble()), style: tabular, textScaler: timeScaler),
                  ]);
                },
              ),
            )
          else
            const Spacer(),
        ]),
      ),
    );
  }

  /// Speed / zoom options as a bottom sheet over the zone: capped at ~30% of it, scrolls inside and
  /// never changes the player or timeline size.
  Widget _contextSheet(BuildContext context, bool initialized, double maxHeight, bool reduce) {
    final scheme = Theme.of(context).colorScheme;
    final show = initialized && (_tool == ClipEditMode.speed || _tool == ClipEditMode.zoom);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
      reverseDuration: reduce ? Duration.zero : const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: show
          ? Material(
              key: ValueKey('clip-context-sheet-$_tool'),
              color: scheme.surfaceContainerHigh,
              elevation: 3,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: SizedBox(width: double.infinity, child: _modePanel(context, initialized)),
              ),
            )
          : const SizedBox.shrink(key: ValueKey('clip-context-sheet-none')),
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
        backgroundColor: VincerePalette.of(context).heroSurface,
        body: SafeArea(
          child: Column(children: [
            Expanded(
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
                child: TelestratorToolbar(
                  controller: _drawing,
                  timing: _timing,
                  onTimingChanged: _onTimingSelection,
                  onConfirmLayer: _confirmLayer,
                ),
              ),
            ),
              ]),
            ),
            Material(
              color: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                child: Builder(builder: (context) {
                  final cap = _timelineCap(MediaQuery.sizeOf(context).height);
                  return ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: cap),
                    child: _layerTimeline(enabled: true, maxHeight: cap),
                  );
                }),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// Extensible tool list (zoom, board, text can be appended later).
  List<({ClipEditMode mode, IconData icon, String label, String key})> _tools(AppLocalizations l10n) => [
        (mode: ClipEditMode.trim, icon: Icons.content_cut, label: l10n.clipEditModeTrim, key: 'clip-tool-trim'),
        (mode: ClipEditMode.paint, icon: Icons.draw_outlined, label: l10n.clipEditModePaint, key: 'clip-tool-paint'),
        (mode: ClipEditMode.speed, icon: Icons.speed, label: l10n.clipEditModeSpeed, key: 'clip-tool-speed'),
        (mode: ClipEditMode.zoom, icon: Icons.zoom_in_map, label: l10n.viewerZoomTool, key: 'clip-tool-zoom'),
        (mode: ClipEditMode.board, icon: Icons.sports_handball, label: l10n.viewerZoomBoard, key: 'clip-tool-board'),
      ];

  Widget _toolBar(BuildContext context, {required bool enabled}) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      label: l10n.viewerNleToolbar,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Row(children: [
          for (final t in _tools(l10n))
            Expanded(
              child: Tooltip(
                message: t.mode == ClipEditMode.trim ? l10n.viewerNleTrimHint : t.label,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AnimatedContainer(
                    duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: _tool == t.mode ? scheme.secondaryContainer : Colors.transparent,
                      borderRadius: BorderRadius.circular(kControlRadius),
                    ),
                    child: InkWell(
                      key: ValueKey(t.key),
                      borderRadius: BorderRadius.circular(kControlRadius),
                      onTap: enabled ? () => _toggleTool(t.mode) : null,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Semantics(
                          button: true,
                          selected: _tool == t.mode,
                          label: t.label,
                          excludeSemantics: true,
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                              t.icon,
                              size: 24,
                              color: !enabled
                                  ? scheme.onSurface.withValues(alpha: 0.38)
                                  : _tool == t.mode
                                      ? scheme.onSecondaryContainer
                                      : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 2),
                            // Capped so the fixed-height toolbar never overflows at large system text scales.
                            MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.3,
                              child: Text(t.label, style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _modePanel(BuildContext context, bool initialized) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    switch (_tool) {
      case null:
      case ClipEditMode.trim:
      case ClipEditMode.paint:
      case ClipEditMode.board:
        return const SizedBox.shrink();
      case ClipEditMode.zoom:
        final region = _selectedZoomRegion;
        Widget preset(String key, String label, ZoomRect rect) => ActionChip(
              key: ValueKey(key),
              label: Text(label),
              onPressed: initialized && !_saving ? () => _applyZoomPreset(rect) : null,
            );
        return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                FilledButton.tonalIcon(
                  key: const ValueKey('clip-zoom-add'),
                  onPressed: initialized && !_saving ? _addZoom : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.viewerZoomAdd),
                ),
                preset('clip-zoom-preset-6m', l10n.viewerZoomPreset6m, ZoomPresets.zone6m),
                preset('clip-zoom-preset-9m', l10n.viewerZoomPreset9m, ZoomPresets.zone9m),
                preset('clip-zoom-preset-goal', l10n.viewerZoomPresetGoal, ZoomPresets.goal),
                if (region != null) ...[
                  IconButton(
                    key: const ValueKey('clip-zoom-out'),
                    tooltip: l10n.telestratorTimelineZoomOut,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: _saving ? null : () => _nudgeZoom(1 / 1.15),
                    icon: const Icon(Icons.remove),
                  ),
                  IconButton(
                    key: const ValueKey('clip-zoom-in'),
                    tooltip: l10n.telestratorTimelineZoomIn,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: _saving ? null : () => _nudgeZoom(1.15),
                    icon: const Icon(Icons.add),
                  ),
                  IconButton(
                    key: const ValueKey('clip-zoom-delete'),
                    tooltip: l10n.telestratorLayerDelete,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    color: scheme.error,
                    onPressed: _saving ? null : _deleteZoom,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ]),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_zooms.isEmpty ? l10n.viewerZoomEmpty : l10n.viewerZoomHint,
                    key: const ValueKey('clip-zoom-hint'), style: small),
              ),
            ]),
        );
      case ClipEditMode.speed:
        final selected = _selectedSegment != null && _selectedSegment! < _segments.length ? _segments[_selectedSegment!] : null;
        final activeRate = selected?.rate ?? _pendingRate;
        return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (final r in speedRates)
                  ChoiceChip(
                    key: ValueKey('clip-speed-rate-$r'),
                    label: Text(speedRateLabel(r)),
                    selected: activeRate == r,
                    onSelected: (_) => _setRate(r),
                  ),
                FilledButton.tonalIcon(
                  key: const ValueKey('clip-speed-add'),
                  onPressed: initialized && !_saving ? _addSegment : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.clipEditSpeedAdd),
                ),
                if (selected != null)
                  IconButton(
                    key: const ValueKey('clip-speed-delete'),
                    tooltip: l10n.telestratorLayerDelete,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    color: scheme.error,
                    onPressed: _saving ? null : () => _deleteSegment(_selectedSegment!),
                    icon: const Icon(Icons.delete_outline),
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
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(l10n.viewerSpeedLayersNote, key: const ValueKey('clip-speed-layers-note'), style: small),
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
                          label: Text('${speedRateLabel(s.rate)} ${_time(s.startMs.toDouble())}'),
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
        borderRadius: BorderRadius.circular(12),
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

/// Read-only layers over the paused/playing preview: each visible layer (see
/// [telestratorVisible]) is drawn with its own controller, so windows hide outside their range and
/// freezes appear only while their hold lasts.
class _LayersOverlay extends StatelessWidget {
  const _LayersOverlay({required this.layers, required this.sourceMs, required this.hold, required this.paused});

  final List<TelestratorElement> layers;
  final ValueListenable<int> sourceMs;
  final ValueListenable<int?> hold;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    if (layers.isEmpty) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([sourceMs, hold]),
      builder: (context, _) {
        final held = hold.value;
        // A paused preview rarely lands on the exact millisecond: allow one frame of tolerance.
        final tolerance = paused && held == null ? 34 : 0;
        return Stack(fit: StackFit.expand, children: [
          for (final layer in layers)
            if (telestratorVisible(
              layer.timing,
              positionMs: sourceMs.value,
              holdFrameMs: held ?? (paused ? sourceMs.value : null),
              toleranceMs: tolerance,
            ))
              _LayerView(key: ValueKey(layer.id), element: layer, sourceMs: sourceMs, hold: hold),
        ]);
      },
    );
  }
}

/// Clock of one layer: source time (or the held frame) relative to the layer's own start.
class _LayerClock implements ValueListenable<int> {
  _LayerClock(this.source, this.hold, this.startMs);

  final ValueListenable<int> source;
  final ValueListenable<int?> hold;
  final int startMs;

  @override
  int get value => (hold.value ?? source.value) - startMs;

  @override
  void addListener(VoidCallback listener) {
    source.addListener(listener);
    hold.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    source.removeListener(listener);
    hold.removeListener(listener);
  }
}

class _LayerView extends StatefulWidget {
  const _LayerView({super.key, required this.element, required this.sourceMs, required this.hold});

  final TelestratorElement element;
  final ValueListenable<int> sourceMs;
  final ValueListenable<int?> hold;

  @override
  State<_LayerView> createState() => _LayerViewState();
}

class _LayerViewState extends State<_LayerView> {
  final _controller = TelestratorController();
  late _LayerClock _clock = _LayerClock(widget.sourceMs, widget.hold, widget.element.timing.startMs);

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _controller.replaceFromJson([for (final s in widget.element.strokes) Map<String, dynamic>.from(s)]);

  @override
  void didUpdateWidget(_LayerView old) {
    super.didUpdateWidget(old);
    if (!identical(old.element.strokes, widget.element.strokes)) _load();
    if (old.element.timing.startMs != widget.element.timing.startMs) {
      _clock = _LayerClock(widget.sourceMs, widget.hold, widget.element.timing.startMs);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TelestratorCanvas(
        controller: _controller,
        enabled: false,
        // A freeze rests where it was drawn; only windows move.
        clock: widget.element.isWindow ? _clock : null,
      );
}
