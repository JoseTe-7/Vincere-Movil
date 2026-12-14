import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../core/media/media_store.dart';
import '../../core/orientation_lock.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_providers.dart';
import '../library/presentation/clip_availability.dart';
import '../viewer/clips/clip_drawings.dart';
import '../viewer/tags/tags.dart';
import '../viewer/ui/clip_list.dart';
import '../viewer/ui/telestrator.dart';
import '../viewer/ui/telestrator_toolbar.dart';
import 'clip_filter.dart';
import 'dossier.dart';
import 'library_clips_provider.dart';

/// Index (within the playable clips) of the clip being presented.
class PresentationIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void set(int value) => state = value;
}

final presentationIndexProvider =
    NotifierProvider.autoDispose<PresentationIndexNotifier, int>(PresentationIndexNotifier.new);

/// Clips of a dossier that can actually be played, in dossier order, and how many were skipped.
class PresentationPlan {
  const PresentationPlan({required this.entries, required this.skipped});

  final List<({DossierItem item, LibraryClip clip})> entries;
  final int skipped;
}

/// Pure planning step: keeps the dossier order and skips items whose clip is missing from the
/// library or whose file is gone ([exists] decides).
PresentationPlan planPresentation(
  Dossier dossier,
  Map<String, LibraryClip> clipsById, {
  bool Function(LibraryClip clip)? exists,
}) {
  final entries = <({DossierItem item, LibraryClip clip})>[];
  var skipped = 0;
  for (final item in dossier.items) {
    final clip = clipsById[item.clipId];
    if (clip == null || !(exists?.call(clip) ?? true)) {
      skipped++;
      continue;
    }
    entries.add((item: item, clip: clip));
  }
  return PresentationPlan(entries: entries, skipped: skipped);
}

/// Fullscreen coach presentation of a dossier: one clip at a time with its tactical note.
class PresentationPage extends ConsumerStatefulWidget {
  const PresentationPage({super.key, required this.dossierId});

  final String dossierId;

  static Route<void> route(String dossierId) => MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PresentationPage(dossierId: dossierId),
      );

  @override
  ConsumerState<PresentationPage> createState() => _PresentationPageState();
}

class _PresentationPageState extends ConsumerState<PresentationPage> with WidgetsBindingObserver {
  static const _hideAfter = Duration(seconds: 3);
  static const _skip = Duration(seconds: 5);

  final _drawing = TelestratorController();
  PresentationPlan? _plan;
  VideoPlayerController? _controller;
  int _generation = 0;
  bool _loading = true;
  bool _failed = false;
  bool _controlsVisible = true;
  bool _completed = false;
  bool _slow = false;
  bool _drawMode = false;
  bool _resumeAfterDraw = false;
  int? _storedAtMs;
  int? _storedEndMs;
  bool _hadStoredDrawing = false;
  String? _drawingPath; // clip file the current drawing belongs to
  Timer? _hideTimer;
  Offset? _doubleTapAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _generation++;
    final c = _controller;
    _controller = null;
    c?.removeListener(_onTick);
    unawaited(c?.dispose());
    _drawing.dispose();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_controller?.pause());
  }

  int get _index => ref.read(presentationIndexProvider);

  bool _resolving = false;

  /// The browser store only answers asynchronously: look up which files are there first.
  Future<void> _resolveWeb(Dossier dossier, List<LibraryClip> clips) async {
    final store = ref.read(mediaStoreProvider);
    final present = <String>{};
    for (final c in clips) {
      final path = c.entry.clip.filePath;
      if (clipFileAvailable(path) && await store.exists(path)) present.add(path);
    }
    if (!mounted) return;
    setState(() => _resolve(dossier, clips, present: present));
  }

  void _resolve(Dossier dossier, List<LibraryClip> clips, {Set<String>? present}) {
    final plan = planPresentation(
      dossier,
      {for (final c in clips) c.id: c},
      exists: (c) => present?.contains(c.entry.clip.filePath) ?? File(c.entry.clip.filePath).existsSync(),
    );
    _plan = plan;
    if (plan.skipped > 0) {
      final l10n = AppLocalizations.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.presentationSkipped(plan.skipped))));
        }
      });
    }
    if (plan.entries.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _open(0));
  }

  Future<void> _open(int index) async {
    final plan = _plan;
    if (plan == null || index < 0 || index >= plan.entries.length || !mounted) return;
    final generation = ++_generation;
    ref.read(presentationIndexProvider.notifier).set(index);
    final old = _controller;
    old?.removeListener(_onTick);
    setState(() {
      _controller = null;
      _loading = true;
      _failed = false;
      _completed = false;
      _drawMode = false;
    });
    // Let the frame drop the old VideoPlayer widget before its controller goes away.
    await WidgetsBinding.instance.endOfFrame;
    await old?.dispose();
    if (!mounted || generation != _generation) return;
    final clip = plan.entries[index].clip.entry.clip;
    VideoPlayerController? opened;
    try {
      // Web refs resolve to an object URL; native paths are opened as files.
      opened = kIsWeb
          ? VideoPlayerController.networkUrl(Uri.parse(await ref.read(mediaStoreProvider).playableUri(clip.filePath)))
          : VideoPlayerController.file(File(clip.filePath));
      final controller = opened;
      if (!mounted || generation != _generation) {
        await controller.dispose();
        return;
      }
      await controller.initialize();
      if (!mounted || generation != _generation) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(false);
      await controller.setPlaybackSpeed(_slow ? 0.5 : 1);
      // Library clips with trim fields were already cut on disk when saved (trimAnnotate), so the
      // file plays from its first frame to its last.
      controller.addListener(_onTick);
      setState(() {
        _controller = controller;
        _loading = false;
      });
      await controller.play();
      _revealControls();
    } catch (e) {
      debugPrint('Presentation could not play ${clip.filePath}: $e');
      // Leave the state before disposing, so no frame renders a dead controller.
      if (mounted && generation == _generation) {
        setState(() {
          if (identical(_controller, opened)) _controller = null;
          _loading = false;
          _failed = true;
          _controlsVisible = true;
        });
      }
      await opened?.dispose();
    }
  }

  void _onTick() {
    final c = _controller;
    if (c == null) return;
    final v = c.value;
    final done = v.isInitialized && v.duration > Duration.zero && v.position >= v.duration && !v.isPlaying;
    if (done != _completed && mounted) {
      setState(() {
        _completed = done;
        if (done) _controlsVisible = true;
      });
    }
  }

  void _go(int delta) {
    final plan = _plan;
    if (plan == null) return;
    final target = _index + delta;
    if (target < 0 || target >= plan.entries.length) return;
    HapticFeedback.selectionClick();
    unawaited(_open(target));
  }

  void _revealControls() {
    _hideTimer?.cancel();
    if (!_controlsVisible && mounted) setState(() => _controlsVisible = true);
    _hideTimer = Timer(_hideAfter, () {
      if (mounted && !_drawMode && !_completed && !_failed) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    if (_controlsVisible && !_completed && !_failed) {
      _hideTimer?.cancel();
      setState(() => _controlsVisible = false);
    } else {
      _revealControls();
    }
  }

  Future<void> _togglePlay() async {
    final c = _controller;
    if (c == null) return;
    HapticFeedback.selectionClick();
    if (c.value.isPlaying) {
      await c.pause();
    } else {
      if (_completed) await c.seekTo(Duration.zero);
      await c.play();
    }
    _revealControls();
  }

  Future<void> _seekBy(Duration delta) async {
    final c = _controller;
    if (c == null) return;
    final max = c.value.duration;
    var target = c.value.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (target > max) target = max;
    await c.seekTo(target);
    _revealControls();
  }

  Future<void> _setSlow(bool slow) async {
    HapticFeedback.selectionClick();
    setState(() => _slow = slow);
    await _controller?.setPlaybackSpeed(slow ? 0.5 : 1);
    _revealControls();
  }

  // region Drawing

  Future<void> _startDrawing() async {
    final c = _controller;
    final plan = _plan;
    if (c == null || plan == null || _drawMode) return;
    _resumeAfterDraw = c.value.isPlaying;
    await c.pause();
    _hideTimer?.cancel();
    final atMs = c.value.position.inMilliseconds;
    _drawing.replaceFromJson(const []);
    _hadStoredDrawing = false;
    _storedAtMs = null;
    _storedEndMs = null;
    final startIndex = _index;
    final path = plan.entries[startIndex].clip.entry.clip.filePath;
    _drawingPath = path;
    try {
      final stored = await ClipDrawingsStore.load(path);
      // The clip changed while loading: do not mix strokes between clips.
      if (!mounted || _index != startIndex || !identical(_controller, c)) {
        _drawing.replaceFromJson(const []);
        _hadStoredDrawing = false;
        _storedAtMs = null;
        _storedEndMs = null;
        _drawingPath = null;
        return;
      }
      for (final snapshot in stored) {
        final at = (snapshot['atMs'] as num?)?.toInt() ?? -1;
        final end = (snapshot['endMs'] as num?)?.toInt();
        if ((at - atMs).abs() <= 1 || (end != null && atMs >= at && atMs < end)) {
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
    } catch (_) {
      // A damaged sidecar must not block drawing on the frame.
    }
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _drawMode = true;
      _controlsVisible = true;
    });
  }

  Future<void> _finishDrawing() async {
    final c = _controller;
    final plan = _plan;
    if (!_drawMode) return;
    final strokes = _drawing.toJson();
    final atMs = _storedAtMs ?? c?.value.position.inMilliseconds ?? 0;
    final endMs = _storedEndMs ?? atMs + 34;
    final hadStored = _hadStoredDrawing;
    final resume = _resumeAfterDraw;
    setState(() => _drawMode = false);
    HapticFeedback.selectionClick();
    final path = _drawingPath;
    _drawingPath = null;
    if (plan != null && path != null && (strokes.isNotEmpty || hadStored)) {
      try {
        await ClipDrawingsStore.replaceAt(
          path,
          atMs: atMs,
          endMs: endMs,
          strokes: strokes,
        );
      } catch (e) {
        debugPrint('Presentation could not save the drawing: $e');
      }
    }
    if (!mounted) return;
    if (resume) await c?.play();
    _revealControls();
  }

  // endregion

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dossier = ref.watch(dossiersProvider).where((d) => d.id == widget.dossierId).firstOrNull;
    final clips = ref.watch(libraryClipsProvider);
    final index = ref.watch(presentationIndexProvider);
    if (_plan == null && dossier != null && clips.hasValue) {
      if (!kIsWeb) {
        _resolve(dossier, clips.requireValue);
      } else if (!_resolving) {
        _resolving = true;
        unawaited(_resolveWeb(dossier, clips.requireValue));
      }
    }
    final plan = _plan;

    Widget body;
    if (dossier == null || (plan != null && plan.entries.isEmpty)) {
      body = _Message(text: l10n.presentationEmpty, onClose: () => Navigator.of(context).maybePop());
    } else if (plan == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = _stage(context, l10n, plan, index);
    }
    return OrientationLock(
      orientations: const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
      child: Scaffold(backgroundColor: VincerePalette.of(context).heroSurface, body: body),
    );
  }

  Widget _stage(BuildContext context, AppLocalizations l10n, PresentationPlan plan, int index) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final fade = reduce ? Duration.zero : const Duration(milliseconds: 200);
    final entry = plan.entries[index.clamp(0, plan.entries.length - 1)];
    final labels = ref.watch(libraryLabelsProvider).value ?? const <String, ViewerTag>{};
    final clip = entry.clip.entry.clip;
    final title = clip.title ??
        clipName(l10n, entry.clip.entry.tagIds.map((id) => labels[id]).nonNulls.firstOrNull, clip.requestedAt);
    final note = entry.item.note.trim();
    final controller = _controller;
    final showControls = _controlsVisible && !_drawMode;

    return Stack(fit: StackFit.expand, children: [
      if (controller != null)
        Center(
          child: AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: Stack(fit: StackFit.expand, children: [
              VideoPlayer(controller),
              TelestratorCanvas(controller: _drawing, enabled: _drawMode),
            ]),
          ),
        ),
      if (_loading) const Center(child: CircularProgressIndicator()),
      if (_failed)
        Center(child: Text(l10n.presentationError, style: TextStyle(color: VincerePalette.of(context).onHero, fontSize: 20))),
      if (!_drawMode)
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, box) => GestureDetector(
              key: const ValueKey('presentation-gestures'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) {
                final x = d.localPosition.dx / box.maxWidth;
                if (x > 0.3 && x < 0.7) {
                  unawaited(_togglePlay());
                } else {
                  _toggleControls();
                }
              },
              onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
              onDoubleTap: () {
                final x = (_doubleTapAt?.dx ?? box.maxWidth / 2) / box.maxWidth;
                if (x < 0.4) {
                  unawaited(_seekBy(-_skip));
                } else if (x > 0.6) {
                  unawaited(_seekBy(_skip));
                }
              },
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -300) _go(1);
                if (v > 300) _go(-1);
              },
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 400) Navigator.of(context).maybePop();
              },
            ),
          ),
        ),
      // Tactical note, always visible while there is one.
      if (note.isNotEmpty && !_drawMode)
        Positioned(
          left: 24,
          right: 24,
          bottom: showControls ? 44 : 20,
          child: SafeArea(
            top: false,
            child: IgnorePointer(
              child: Container(
                key: const ValueKey('presentation-note'),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(color: VincerePalette.of(context).heroSurface.withValues(alpha: 0.72), borderRadius: BorderRadius.circular(kControlRadius)),
                child: Text(
                  note,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: VincerePalette.of(context).onHero, fontSize: 24, height: 1.25, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      // Controls.
      Positioned.fill(
        child: IgnorePointer(
          ignoring: !showControls,
          child: AnimatedOpacity(
            opacity: showControls ? 1 : 0,
            duration: fade,
            child: SafeArea(
              child: Stack(children: [
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Row(children: [
                    IconButton.filledTonal(
                      key: const ValueKey('presentation-close'),
                      tooltip: l10n.presentationClose,
                      iconSize: 28,
                      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close),
                    ),
                    const SizedBox(width: 12),
                    Text('${index + 1}/${plan.entries.length}',
                        key: const ValueKey('presentation-counter'),
                        style: TextStyle(color: VincerePalette.of(context).onHero, fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: VincerePalette.of(context).onHero, fontSize: 18)),
                    ),
                    _speedToggle(context, l10n),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      key: const ValueKey('presentation-draw'),
                      onPressed: _controller == null ? null : _startDrawing,
                      icon: const Icon(Icons.draw_outlined),
                      label: Text(l10n.presentationDraw),
                    ),
                  ]),
                ),
                Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      _bigButton(
                        key: const ValueKey('presentation-prev'),
                        tooltip: l10n.presentationPrevious,
                        icon: Icons.skip_previous_rounded,
                        onPressed: index > 0 ? () => _go(-1) : null,
                      ),
                      if (controller != null)
                        ValueListenableBuilder<VideoPlayerValue>(
                          valueListenable: controller,
                          builder: (_, v, _) => _bigButton(
                            key: const ValueKey('presentation-play'),
                            tooltip: v.isPlaying ? l10n.presentationPause : l10n.presentationPlay,
                            icon: v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            onPressed: _togglePlay,
                            size: 72,
                          ),
                        ),
                      _bigButton(
                        key: const ValueKey('presentation-next'),
                        tooltip: l10n.presentationNext,
                        icon: Icons.skip_next_rounded,
                        onPressed: index < plan.entries.length - 1 ? () => _go(1) : null,
                      ),
                    ]),
                  ),
                ),
                if (controller != null)
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 0,
                    child: VideoProgressIndicator(
                      controller,
                      allowScrubbing: true,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      colors: VideoProgressColors(
                        playedColor: Theme.of(context).colorScheme.primary,
                        bufferedColor: VincerePalette.of(context).onHero.withValues(alpha: 0.24),
                        backgroundColor: VincerePalette.of(context).onHero.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
      if (_drawMode) ...[
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FilledButton.icon(
                key: const ValueKey('presentation-draw-done'),
                onPressed: _finishDrawing,
                icon: const Icon(Icons.check),
                label: Text(l10n.presentationDrawDone),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(padding: const EdgeInsets.all(8), child: TelestratorToolbar(controller: _drawing)),
          ),
        ),
      ],
    ]);
  }

  Widget _bigButton({
    required Key key,
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
    double size = 64,
  }) =>
      IconButton.filledTonal(
        key: key,
        tooltip: tooltip,
        iconSize: size * 0.55,
        constraints: BoxConstraints.tightFor(width: size, height: size),
        style: IconButton.styleFrom(backgroundColor: VincerePalette.of(context).heroSurface.withValues(alpha: 0.55), foregroundColor: VincerePalette.of(context).onHero),
        onPressed: onPressed,
        icon: Icon(icon),
      );

  Widget _speedToggle(BuildContext context, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    Widget chip(String label, bool selected, String tooltip, VoidCallback onTap) => Tooltip(
          message: tooltip,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected ? scheme.primary : VincerePalette.of(context).heroSurface.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(label,
                  style: TextStyle(
                      color: selected ? scheme.onPrimary : VincerePalette.of(context).onHero, fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      chip('1x', !_slow, l10n.presentationNormal, () => _setSlow(false)),
      const SizedBox(width: 6),
      chip('0.5x', _slow, l10n.presentationSlow, () => _setSlow(true)),
    ]);
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onClose});

  final String text;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text, style: TextStyle(color: VincerePalette.of(context).onHero, fontSize: 20)),
          const SizedBox(height: 16),
          FilledButton.tonal(onPressed: onClose, child: const Icon(Icons.close)),
        ]),
      );
}
