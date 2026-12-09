import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:vincere_handball/app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../clips/clip_analysis.dart';
import '../clips/telestrator_timing.dart';
import '../clips/zoom_region.dart';
import 'telestrator_toolbar.dart' show telestratorSeconds;

/// `m:ss` (whole seconds) for bars and the ruler.
String _short(int ms) {
  final total = (ms / 1000).floor();
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

/// `m:ss.d` for the readout of the selected layer.
String _clock(int ms) {
  final tenths = ((ms % 1000) / 100).floor();
  return '${_short(ms)}.$tenths';
}

/// `2.5` magnification label of a zoom region.
String _zoomFactor(ZoomRegion r) => r.rect.factor.toStringAsFixed(1);

IconData _kindIcon(OverlayLayerKind kind) => switch (kind) {
      OverlayLayerKind.spot => Icons.flashlight_on_outlined,
      OverlayLayerKind.arrow => Icons.north_east,
      OverlayLayerKind.zone => Icons.pentagon_outlined,
      OverlayLayerKind.text => Icons.title,
      OverlayLayerKind.stroke => Icons.edit_outlined,
    };

String _kindLabel(AppLocalizations l10n, OverlayLayerKind kind) => switch (kind) {
      OverlayLayerKind.spot => l10n.telestratorKindSpot,
      OverlayLayerKind.arrow => l10n.telestratorKindArrow,
      OverlayLayerKind.zone => l10n.telestratorKindZone,
      OverlayLayerKind.text => l10n.telestratorKindText,
      OverlayLayerKind.stroke => l10n.telestratorKindStroke,
    };

/// Multi-track timeline of the drawing layers (Premiere / CapCut style, sized for touch), shown
/// under the video in the normal mode and while painting.
///
/// One bar per layer with the icon of its kind, its own colour and its range; overlapping layers
/// stack in lanes. The axis is the whole source video and scrolls horizontally (with zoom) when the
/// clip is long. Tap selects (the owner seeks to the start), dragging the body moves, the 48 dp
/// handles of the selected bar change start / end, and `freeze` layers are pause markers. Edits are
/// reported once, when the gesture ends. The actions of the selected layer (edit, duplicate, z order,
/// delete) sit in the header.
class TelestratorLayerTimeline extends StatefulWidget {
  const TelestratorLayerTimeline({
    super.key,
    required this.layers,
    required this.selectedId,
    required this.durationMs,
    required this.trimStartMs,
    required this.trimEndMs,
    required this.positionMs,
    required this.onSelect,
    required this.onTimingChanged,
    required this.onDelete,
    this.onEdit,
    this.onDuplicate,
    this.onMoveZ,
    this.onSeek,
    this.editingIds = const {},
    this.enabled = true,
    this.fallbackHoldMs = telestratorFreezeDefaultMs,
    this.maxHeight,
    this.maxLaneRows,
    this.showBaseTrack = false,
    this.trimEditing = false,
    this.onTrimChanged,
    this.onTrimStart,
    this.minTrimMs = 500,
    this.speedSegments,
    this.selectedSpeedIndex,
    this.onSpeedSelect,
    this.onSpeedChanged,
    this.onSpeedDragStart,
    this.zoomRegions,
    this.selectedZoomIndex,
    this.onZoomSelect,
    this.onZoomChanged,
    this.onZoomDragStart,
  });

  /// Zoom track (times relative to the trimmed clip). Shown when not null; bars never overlap.
  final List<ZoomRegion>? zoomRegions;
  final int? selectedZoomIndex;

  /// Tap on a region (index) or on an empty part of the zoom track (null).
  final ValueChanged<int?>? onZoomSelect;

  /// New range of region `index` while a marker or the bar is dragged; already clamped to its neighbours.
  final void Function(int index, int startMs, int endMs)? onZoomChanged;
  final VoidCallback? onZoomDragStart;

  /// Speed track (times relative to the trimmed clip). Shown when not null; bars never overlap.
  final List<SpeedSegment>? speedSegments;
  final int? selectedSpeedIndex;

  /// Tap on a segment (index) or on an empty part of the speed track (null).
  final ValueChanged<int?>? onSpeedSelect;

  /// New range of segment `index` (relative ms) while a marker or the bar is dragged; already clamped to its neighbours.
  final void Function(int index, int startMs, int endMs)? onSpeedChanged;
  final VoidCallback? onSpeedDragStart;

  /// Shows the base video track (the clip itself) above the layer tracks.
  final bool showBaseTrack;

  /// Shows the 48 dp start / end handles on the base track.
  final bool trimEditing;

  /// New trim range (source ms), reported while a trim handle is dragged.
  final void Function(int startMs, int endMs)? onTrimChanged;

  /// A trim handle drag began (the owner pauses the preview).
  final VoidCallback? onTrimStart;

  /// Shortest allowed trimmed length.
  final int minTrimMs;

  final List<TelestratorElement> layers;
  final String? selectedId;
  final int durationMs;
  final int trimStartMs;
  final int trimEndMs;

  /// Source time of the playhead.
  final ValueListenable<int> positionMs;
  final ValueChanged<String> onSelect;
  final void Function(String id, TelestratorTiming timing) onTimingChanged;
  final ValueChanged<String> onDelete;

  /// Reopens the layer in the paint mode. Hidden when null.
  final ValueChanged<String>? onEdit;

  /// Clones the layer. Hidden when null.
  final ValueChanged<String>? onDuplicate;

  /// Moves the layer in the stacking order (`+1` up, `-1` down). Hidden when null.
  final void Function(String id, int delta)? onMoveZ;

  /// Tap on an empty part of the track.
  final ValueChanged<int>? onSeek;

  /// Layers currently open in the paint canvas (their edit action is disabled).
  final Set<String> editingIds;
  final bool enabled;
  final int fallbackHoldMs;

  /// When set, the whole timeline is capped to this height: ruler and base / speed / zoom tracks stay
  /// fixed on top and the layer lanes scroll vertically inside the remaining space.
  final double? maxHeight;

  /// Cap (in rows) of the layer lanes viewport. Defaults to 3.5 rows (2 on short screens) when
  /// [maxHeight] is null and to "whatever fits" otherwise.
  final double? maxLaneRows;

  @override
  State<TelestratorLayerTimeline> createState() => _TelestratorLayerTimelineState();
}

enum _Drag { move, start, end }

enum _TrimDrag { start, end }

class _TelestratorLayerTimelineState extends State<TelestratorLayerTimeline> {
  // Compact density: 44 dp rows, 26 dp bars. Handles are 44 dp hit boxes (grip painted inside).
  static const _rowHeight = 44.0;
  static const _barHeight = 26.0;
  static const _rulerHeight = 18.0;
  static const _handle = 44.0;
  static const _pad = 16.0;
  static const _minBarWidth = 40.0;
  static const _freezeWidth = 56.0;

  /// Minimum px per second of the unzoomed axis: longer clips scroll instead of squeezing.
  static const _minPxPerSecond = 24.0;
  static const _zoomSteps = [1.0, 2.0, 4.0, 8.0];

  final _scroll = ScrollController();
  int _zoomIndex = 0;
  double _trackWidth = 1;
  double _viewport = 1;

  String? _dragId;
  _Drag? _dragKind;
  TelestratorTiming? _base;
  TelestratorTiming? _draft;
  double _dx = 0;

  int get _duration => math.max(widget.durationMs, 1);

  TelestratorTiming _timingOf(TelestratorElement e) => e.id == _dragId && _draft != null ? _draft! : e.timing;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(TelestratorLayerTimeline old) {
    super.didUpdateWidget(old);
    final id = widget.selectedId;
    if (id != null && id != old.selectedId && _dragId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(id));
    }
  }

  /// Scrolls the axis so the selected layer is on screen.
  void _reveal(String id) {
    if (!mounted || !_scroll.hasClients) return;
    final layer = widget.layers.where((l) => l.id == id).firstOrNull;
    if (layer == null) return;
    final left = _pad + layer.timing.startMs / _duration * _trackWidth;
    final offset = _scroll.offset;
    if (left >= offset + 8 && left <= offset + _viewport - 8) return;
    final target = (left - _viewport / 3).clamp(0.0, _scroll.position.maxScrollExtent).toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(target, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
    }
  }

  void _zoom(int delta) {
    final next = (_zoomIndex + delta).clamp(0, _zoomSteps.length - 1);
    if (next == _zoomIndex) return;
    HapticFeedback.selectionClick();
    final ratio = _zoomSteps[next] / _zoomSteps[_zoomIndex];
    final oldOffset = _scroll.hasClients ? _scroll.offset : 0.0;
    setState(() => _zoomIndex = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo((oldOffset * ratio).clamp(0.0, _scroll.position.maxScrollExtent).toDouble());
    });
  }

  void _startDrag(TelestratorElement e, _Drag kind) {
    if (!widget.enabled) return;
    _dragId = e.id;
    _dragKind = kind;
    _base = e.timing;
    _draft = e.timing;
    _dx = 0;
    if (widget.selectedId != e.id) widget.onSelect(e.id);
  }

  void _updateDrag(double delta) {
    final base = _base;
    if (base == null || _trackWidth <= 0) return;
    _dx += delta;
    final dms = (_dx / _trackWidth * _duration).round();
    TelestratorTiming next;
    switch (_dragKind!) {
      case _Drag.move:
        final length = base.isWindow ? base.windowMs : 0;
        final start = (base.startMs + dms).clamp(0, math.max(0, _duration - length)).toInt();
        next = base.moveTo(start);
      case _Drag.start:
        final end = base.endMs!;
        final start = (base.startMs + dms).clamp(0, end - telestratorWindowMinMs).toInt();
        next = TelestratorTiming.window(startMs: start, endMs: end);
      case _Drag.end:
        final end = (base.endMs! + dms)
            .clamp(base.startMs + telestratorWindowMinMs, math.max(_duration, base.startMs + telestratorWindowMinMs))
            .toInt();
        next = TelestratorTiming.window(startMs: base.startMs, endMs: end);
    }
    if (next != _draft) setState(() => _draft = next);
  }

  int _trimBaseStart = 0;
  int _trimBaseEnd = 0;
  double _trimDx = 0;

  void _startTrim() {
    if (!widget.enabled) return;
    _trimBaseStart = widget.trimStartMs;
    _trimBaseEnd = widget.trimEndMs;
    _trimDx = 0;
    widget.onTrimStart?.call();
  }

  void _updateTrim(_TrimDrag kind, double delta) {
    final report = widget.onTrimChanged;
    if (report == null || _trackWidth <= 0) return;
    _trimDx += delta;
    final dms = (_trimDx / _trackWidth * _duration).round();
    final minLen = math.min(widget.minTrimMs, _duration);
    final start = kind == _TrimDrag.start ? (_trimBaseStart + dms).clamp(0, _trimBaseEnd - minLen).toInt() : _trimBaseStart;
    final end = kind == _TrimDrag.end ? (_trimBaseEnd + dms).clamp(_trimBaseStart + minLen, _duration).toInt() : _trimBaseEnd;
    if (start != widget.trimStartMs || end != widget.trimEndMs) report(start, end);
  }

  int _spBaseStart = 0;
  int _spBaseEnd = 0;
  int _spLo = 0;
  int _spHi = 0;
  double _spDx = 0;

  int get _trimLength => math.max(widget.trimEndMs - widget.trimStartMs, 1);

  void _startSpeedDrag(int i) {
    final segs = widget.speedSegments;
    if (!widget.enabled || segs == null || i >= segs.length) return;
    final bounds = speedSegmentBounds(segs, i, _trimLength);
    _spBaseStart = segs[i].startMs;
    _spBaseEnd = segs[i].endMs;
    _spLo = bounds.lo;
    _spHi = bounds.hi;
    _spDx = 0;
    if (widget.selectedSpeedIndex != i) widget.onSpeedSelect?.call(i);
    widget.onSpeedDragStart?.call();
  }

  void _updateSpeedDrag(int i, SpeedDragKind kind, double delta) {
    final segs = widget.speedSegments;
    if (segs == null || i >= segs.length || _trackWidth <= 0) return;
    _spDx += delta;
    final dms = (_spDx / _trackWidth * _duration).round();
    final r = dragSpeedRange(
        baseStart: _spBaseStart, baseEnd: _spBaseEnd, deltaMs: dms, kind: kind, lo: _spLo, hi: _spHi);
    if (r.start != segs[i].startMs || r.end != segs[i].endMs) widget.onSpeedChanged?.call(i, r.start, r.end);
  }

  int _zmBaseStart = 0;
  int _zmBaseEnd = 0;
  int _zmLo = 0;
  int _zmHi = 0;
  double _zmDx = 0;

  void _startZoomDrag(int i) {
    final regions = widget.zoomRegions;
    if (!widget.enabled || regions == null || i >= regions.length) return;
    final bounds = zoomRegionBounds(regions, i, _trimLength);
    _zmBaseStart = regions[i].startMs;
    _zmBaseEnd = regions[i].endMs;
    _zmLo = bounds.lo;
    _zmHi = bounds.hi;
    _zmDx = 0;
    if (widget.selectedZoomIndex != i) widget.onZoomSelect?.call(i);
    widget.onZoomDragStart?.call();
  }

  void _updateZoomDrag(int i, SpeedDragKind kind, double delta) {
    final regions = widget.zoomRegions;
    if (regions == null || i >= regions.length || _trackWidth <= 0) return;
    _zmDx += delta;
    final dms = (_zmDx / _trackWidth * _duration).round();
    final r = dragSpeedRange(
        baseStart: _zmBaseStart,
        baseEnd: _zmBaseEnd,
        deltaMs: dms,
        kind: kind,
        lo: _zmLo,
        hi: _zmHi,
        minMs: zoomMinRegionMs);
    if (r.start != regions[i].startMs || r.end != regions[i].endMs) widget.onZoomChanged?.call(i, r.start, r.end);
  }

  void _endDrag() {
    final id = _dragId;
    final draft = _draft;
    final base = _base;
    setState(() {
      _dragId = null;
      _dragKind = null;
      _base = null;
      _draft = null;
    });
    if (id != null && draft != null && draft != base) {
      HapticFeedback.selectionClick();
      widget.onTimingChanged(id, draft);
    }
  }

  /// Greedy lane assignment on pixel extents so overlapping layers never hide each other.
  List<int> _lanes(List<(double, double)> extents) {
    final order = List<int>.generate(extents.length, (i) => i)..sort((a, b) => extents[a].$1.compareTo(extents[b].$1));
    final laneEnds = <double>[];
    final lanes = List<int>.filled(extents.length, 0);
    for (final i in order) {
      var lane = laneEnds.indexWhere((end) => end <= extents[i].$1);
      if (lane < 0) {
        laneEnds.add(0);
        lane = laneEnds.length - 1;
      }
      laneEnds[lane] = extents[i].$2 + 2;
      lanes[i] = lane;
    }
    return lanes;
  }

  Color _colorOf(TelestratorElement e, ColorScheme scheme) {
    final argb = e.effectiveStyle?.color;
    return argb == null ? scheme.primary : Color(argb).withValues(alpha: 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final holds = [
      for (final e in widget.layers)
        if (e.isFreeze && e.timing.startMs >= widget.trimStartMs && e.timing.startMs <= widget.trimEndMs)
          e.timing.holdMs(widget.fallbackHoldMs),
    ].fold<int>(0, (a, b) => a + b);
    final selected = widget.layers.where((e) => e.id == widget.selectedId).firstOrNull;
    final bounded = widget.maxHeight != null;
    final column = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _header(context, l10n, scheme, selected, reduce),
      if (widget.layers.isEmpty && !widget.showBaseTrack)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            l10n.telestratorTimelineEmpty,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        )
      else if (bounded)
        Flexible(child: _tracks(context, l10n, scheme, reduce))
      else
        _tracks(context, l10n, scheme, reduce),
      if (holds > telestratorHoldWarningMs)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            l10n.telestratorHoldsWarning,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ),
    ]);
    return bounded ? ConstrainedBox(constraints: BoxConstraints(maxHeight: widget.maxHeight!), child: column) : column;
  }

  Widget _header(BuildContext context, AppLocalizations l10n, ColorScheme scheme, TelestratorElement? sel, bool reduce) {
    final theme = Theme.of(context);
    final zoomEnabled = widget.layers.isNotEmpty || widget.showBaseTrack;
    String readout;
    final spIndex = widget.selectedSpeedIndex;
    final spSegs = widget.speedSegments;
    final zmIndex = widget.selectedZoomIndex;
    final zmRegions = widget.zoomRegions;
    if (sel == null && spSegs != null && spIndex != null && spIndex < spSegs.length) {
      final s = spSegs[spIndex];
      readout = '${speedRateLabel(s.rate)} · ${_clock(s.startMs)}–${_clock(s.endMs)}';
    } else if (sel == null && zmRegions != null && zmIndex != null && zmIndex < zmRegions.length) {
      final z = zmRegions[zmIndex];
      readout = l10n.viewerZoomReadout(_zoomFactor(z), _clock(z.startMs), _clock(z.endMs));
    } else if (widget.trimEditing && sel == null) {
      readout = '${l10n.viewerEditStart(_clock(widget.trimStartMs))} · ${l10n.viewerEditEnd(_clock(widget.trimEndMs))}'
          ' · ${l10n.viewerNleDuration(_clock(widget.trimEndMs - widget.trimStartMs))}';
    } else if (sel == null) {
      readout = l10n.telestratorTimelineTitle(widget.layers.length);
    } else {
      final t = _timingOf(sel);
      final range = t.isFreeze
          ? l10n.telestratorLayerFreeze(_clock(t.startMs), telestratorSeconds(context, t.holdMs(widget.fallbackHoldMs)))
          : '${_clock(t.startMs)}–${_clock(t.endMs!)}';
      readout = '${_kindLabel(l10n, sel.kind)} · $range';
      if (widget.editingIds.contains(sel.id)) readout += ' · ${l10n.telestratorLayerEditing}';
    }
    final ordered = sel == null ? const <TelestratorElement>[] : layersByZ(widget.layers);
    final zIndex = sel == null ? -1 : ordered.indexWhere((l) => l.id == sel.id);
    final canAct = widget.enabled && sel != null;
    return LayoutBuilder(builder: (context, box) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (zoomEnabled && _zoomSteps.length > 1) ...[
            _action(
              key: const ValueKey('telestrator-zoom-out'),
              icon: Icons.zoom_out,
              tooltip: l10n.telestratorTimelineZoomOut,
              onPressed: _zoomIndex > 0 ? () => _zoom(-1) : null,
            ),
            _action(
              key: const ValueKey('telestrator-zoom-in'),
              icon: Icons.zoom_in,
              tooltip: l10n.telestratorTimelineZoomIn,
              onPressed: _zoomIndex < _zoomSteps.length - 1 ? () => _zoom(1) : null,
            ),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.max(0, box.maxWidth - 8)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: AnimatedSwitcher(
                duration: reduce ? Duration.zero : const Duration(milliseconds: 150),
                child: Text(
                  readout,
                  key: ValueKey(readout),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          if (sel != null) ...[
            if (widget.onEdit != null)
              _action(
                key: const ValueKey('telestrator-layer-edit'),
                icon: Icons.brush_outlined,
                tooltip: l10n.telestratorLayerEdit,
                onPressed: canAct && !widget.editingIds.contains(sel.id) ? () => widget.onEdit!(sel.id) : null,
              ),
            if (widget.onDuplicate != null)
              _action(
                key: const ValueKey('telestrator-layer-duplicate'),
                icon: Icons.copy_outlined,
                tooltip: l10n.telestratorLayerDuplicate,
                onPressed: canAct ? () => widget.onDuplicate!(sel.id) : null,
              ),
            if (widget.onMoveZ != null) ...[
              _action(
                key: const ValueKey('telestrator-layer-forward'),
                icon: Icons.flip_to_front,
                tooltip: l10n.telestratorLayerForward,
                onPressed: canAct && zIndex < ordered.length - 1 ? () => widget.onMoveZ!(sel.id, 1) : null,
              ),
              _action(
                key: const ValueKey('telestrator-layer-backward'),
                icon: Icons.flip_to_back,
                tooltip: l10n.telestratorLayerBackward,
                onPressed: canAct && zIndex > 0 ? () => widget.onMoveZ!(sel.id, -1) : null,
              ),
            ],
            _action(
              key: const ValueKey('telestrator-layer-delete'),
              icon: Icons.delete_outline,
              tooltip: l10n.telestratorLayerDelete,
              color: scheme.error,
              onPressed: canAct ? () => widget.onDelete(sel.id) : null,
            ),
          ],
        ],
      );
    });
  }

  Widget _action({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    Color? color,
  }) {
    return IconButton(
      key: key,
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed();
            },
      icon: Icon(icon, size: 24, color: onPressed == null ? null : color),
    );
  }

  Widget _tracks(BuildContext context, AppLocalizations l10n, ColorScheme scheme, bool reduce) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final maxLanesHeight = widget.maxLaneRows != null
        ? widget.maxLaneRows! * _rowHeight + 8
        : widget.maxHeight != null
            ? double.infinity
            : (screenHeight < 500 ? 2 * _rowHeight : 3.5 * _rowHeight);
    final selected = widget.selectedId;
    return LayoutBuilder(builder: (context, box) {
      _viewport = box.maxWidth;
      final zoom = _zoomSteps[_zoomIndex];
      _trackWidth = math.max(box.maxWidth - 2 * _pad, _duration / 1000 * _minPxPerSecond) * zoom;
      final contentWidth = _trackWidth + 2 * _pad;
      double x(int ms) => _pad + ms / _duration * _trackWidth;
      final fixedH = _rulerHeight +
          ((widget.showBaseTrack ? 1 : 0) + (widget.speedSegments != null ? 1 : 0) + (widget.zoomRegions != null ? 1 : 0)) * _rowHeight;
      // When even the fixed tracks do not fit, the whole timeline scrolls vertically instead of overflowing.
      final whole = widget.maxHeight != null && box.maxHeight.isFinite && box.maxHeight < fixedH;
      Widget lanesViewport(Widget lanes) => widget.maxHeight != null && !whole ? Flexible(child: lanes) : lanes;
      Widget wrapColumn(Widget col) => whole ? SingleChildScrollView(key: const ValueKey('telestrator-timeline-vscroll'), child: col) : col;

      final extents = <(double, double)>[
        for (final e in widget.layers)
          () {
            final t = _timingOf(e);
            if (t.isFreeze) {
              final left = (x(t.startMs) - _freezeWidth / 2).clamp(0.0, math.max(0.0, contentWidth - _freezeWidth)).toDouble();
              return (left, left + _freezeWidth);
            }
            final left = x(t.startMs);
            return (left, left + math.max(x(t.endMs!) - left, _minBarWidth));
          }(),
      ];
      final lanes = _lanes(extents);
      final laneCount = lanes.isEmpty ? 1 : lanes.reduce(math.max) + 1;
      final lanesHeight = widget.layers.isEmpty ? 0.0 : laneCount * _rowHeight + 8;

      return DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SingleChildScrollView(
            key: const ValueKey('telestrator-timeline-scroll'),
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: contentWidth,
              child: Stack(children: [
                wrapColumn(Column(mainAxisSize: MainAxisSize.min, children: [
                  _ruler(context, scheme, x),
                  if (widget.showBaseTrack) _baseTrack(context, l10n, scheme, x, contentWidth, reduce),
                  if (widget.speedSegments != null) _speedTrack(context, l10n, scheme, x, contentWidth, reduce),
                  if (widget.zoomRegions != null) _zoomRegionTrack(context, l10n, scheme, x, contentWidth, reduce),
                  lanesViewport(ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxLanesHeight),
                    child: SingleChildScrollView(
                      key: const ValueKey('telestrator-lanes-scroll'),
                      child: SizedBox(
                        height: lanesHeight,
                        child: Stack(children: [
                          Positioned(
                            left: x(widget.trimStartMs),
                            width: math.max(0, x(widget.trimEndMs) - x(widget.trimStartMs)),
                            top: 0,
                            bottom: 0,
                            child: ColoredBox(color: scheme.primary.withValues(alpha: 0.10)),
                          ),
                          if (widget.onSeek != null)
                            Positioned.fill(
                              child: GestureDetector(
                                key: const ValueKey('telestrator-track-background'),
                                behavior: HitTestBehavior.translucent,
                                onTapUp: widget.enabled
                                    ? (d) => widget.onSeek!(
                                          ((d.localPosition.dx - _pad) / _trackWidth * _duration).round().clamp(0, _duration).toInt(),
                                        )
                                    : null,
                              ),
                            ),
                          for (final (i, e) in widget.layers.indexed)
                            ..._bar(context, l10n, scheme, e, extents[i], lanes[i], contentWidth, reduce, e.id == selected),
                        ]),
                      ),
                    ),
                  )),
                ])),
                ValueListenableBuilder<int>(
                  valueListenable: widget.positionMs,
                  builder: (context, ms, _) => Positioned(
                    left: x(ms.clamp(0, _duration).toInt()) - 0.75,
                    top: 0,
                    bottom: 0,
                    width: 1.5,
                    child: IgnorePointer(child: ColoredBox(color: scheme.onSurface.withValues(alpha: 0.8))),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    });
  }

  /// The clip itself: the trimmed range is the solid bar; while trimming, 48 dp handles sit on its
  /// edges (inside when the bar is wide enough, outside otherwise).
  Widget _baseTrack(BuildContext context, AppLocalizations l10n, ColorScheme scheme, double Function(int) x,
      double contentWidth, bool reduce) {
    final left = x(widget.trimStartMs);
    final right = x(widget.trimEndMs);
    final width = math.max(0.0, right - left);
    final editing = widget.trimEditing;
    final wide = width >= 2 * _handle;
    double clampLeft(double v) => v.clamp(0.0, math.max(0.0, contentWidth - _handle)).toDouble();
    final on = scheme.onPrimary;
    Widget handle(_TrimDrag kind, String label, double at, Alignment grip, Color color) => Positioned(
          left: at,
          top: 0,
          width: _handle,
          height: _rowHeight,
          child: Semantics(
            label: label,
            child: GestureDetector(
              key: ValueKey('clip-trim-handle-${kind.name}'),
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: widget.enabled ? (_) => _startTrim() : null,
              onHorizontalDragUpdate: widget.enabled ? (d) => _updateTrim(kind, d.delta.dx) : null,
              child: Align(
                alignment: grip,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Container(
                    width: 4,
                    height: _barHeight * 0.55,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              ),
            ),
          ),
        );
    return SizedBox(
      height: _rowHeight,
      child: Stack(children: [
        Positioned(
          left: _pad,
          width: _trackWidth,
          top: (_rowHeight - _barHeight) / 2,
          height: _barHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(color: scheme.onSurface.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
          ),
        ),
        Positioned(
          left: left,
          width: width,
          top: (_rowHeight - _barHeight) / 2,
          height: _barHeight,
          child: Semantics(
            label: '${l10n.viewerNleBaseTrack}, ${l10n.viewerNleDuration(_clock(widget.trimEndMs - widget.trimStartMs))}',
            child: AnimatedContainer(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 150),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: editing ? 1 : 0.85),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRect(
                child: OverflowBox(
                  minWidth: 0,
                  maxWidth: double.infinity,
                  alignment: Alignment.centerLeft,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.movie_outlined, size: 18, color: on),
                    if (width >= 104) ...[
                      const SizedBox(width: 4),
                      Text(
                        l10n.viewerNleBaseTrack,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: on, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
        if (editing) ...[
          handle(_TrimDrag.start, l10n.telestratorLayerStart, clampLeft(wide ? left : left - _handle),
              wide ? Alignment.centerLeft : Alignment.centerRight, wide ? on : scheme.onSurface),
          handle(_TrimDrag.end, l10n.telestratorLayerEnd, clampLeft(wide ? right - _handle : right),
              wide ? Alignment.centerRight : Alignment.centerLeft, wide ? on : scheme.onSurface),
        ],
      ]),
    );
  }

  /// Speed track: one bar per segment on the trimmed range (colour by slow / fast, label `0.5x`).
  /// The selected bar has two 48 dp markers (start / end) and its body drags to move it.
  Widget _speedTrack(BuildContext context, AppLocalizations l10n, ColorScheme scheme, double Function(int) x,
      double contentWidth, bool reduce) {
    final segs = widget.speedSegments!;
    final origin = widget.trimStartMs;
    final selectedIndex = widget.selectedSpeedIndex;
    final textTheme = Theme.of(context).textTheme;
    double clampLeft(double v) => v.clamp(0.0, math.max(0.0, contentWidth - _handle)).toDouble();
    final children = <Widget>[
      Positioned(
        left: x(widget.trimStartMs),
        width: math.max(0, x(widget.trimEndMs) - x(widget.trimStartMs)),
        top: 0,
        height: _rowHeight,
        child: GestureDetector(
          key: const ValueKey('clip-speed-track'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? () => widget.onSpeedSelect?.call(null) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: (_rowHeight - _barHeight) / 2),
            child: DecoratedBox(
              decoration: BoxDecoration(color: scheme.onSurface.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ),
    ];
    final markers = <Widget>[];
    for (final (i, s) in segs.indexed) {
      final left = x(origin + s.startMs);
      final right = x(origin + s.endMs);
      final width = math.max(right - left, 24.0);
      final selected = i == selectedIndex;
      final base = s.rate < 1 ? scheme.tertiary : scheme.secondary;
      final on = ThemeData.estimateBrightnessForColor(base) == Brightness.dark
          ? VincerePalette.of(context).onHero
          : VincerePalette.of(context).heroSurface;
      final label = '${speedRateLabel(s.rate)}, ${_clock(s.startMs)}–${_clock(s.endMs)}';
      children.add(Positioned(
        left: left,
        width: width,
        top: 0,
        height: _rowHeight,
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: GestureDetector(
            key: ValueKey('clip-speed-bar-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled
                ? () {
                    HapticFeedback.selectionClick();
                    widget.onSpeedSelect?.call(i);
                  }
                : null,
            onHorizontalDragStart: widget.enabled ? (_) => _startSpeedDrag(i) : null,
            onHorizontalDragUpdate: widget.enabled ? (d) => _updateSpeedDrag(i, SpeedDragKind.move, d.delta.dx) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: (_rowHeight - _barHeight) / 2),
              child: AnimatedContainer(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 150),
              curve: Curves.easeOutCubic,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: base.withValues(alpha: selected ? 1 : 0.85),
                borderRadius: BorderRadius.circular(10),
                border: selected ? Border.all(color: scheme.onSurface, width: 2) : null,
              ),
              child: ClipRect(
                child: OverflowBox(
                  minWidth: 0,
                  maxWidth: double.infinity,
                  child: Text(
                    speedRateLabel(s.rate),
                    style: textTheme.labelSmall?.copyWith(
                        color: on, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
              ),
            ),
          ),
        ),
      ));
      if (selected) {
        final wide = width >= 2 * _handle;
        Widget marker(SpeedDragKind kind, String text, double at, Alignment grip) => Positioned(
              left: clampLeft(at),
              top: 0,
              width: _handle,
              height: _rowHeight,
              child: Semantics(
                label: text,
                child: GestureDetector(
                  key: ValueKey('clip-speed-marker-${kind.name}'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: widget.enabled ? (_) => _startSpeedDrag(i) : null,
                  onHorizontalDragUpdate: widget.enabled ? (d) => _updateSpeedDrag(i, kind, d.delta.dx) : null,
                  child: Align(
                    alignment: grip,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Container(
                        width: 4,
                        height: _barHeight * 0.55,
                        decoration: BoxDecoration(color: wide ? on : scheme.onSurface, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                  ),
                ),
              ),
            );
        markers
          ..add(marker(SpeedDragKind.start, l10n.telestratorLayerStart, wide ? left : left - _handle,
              wide ? Alignment.centerLeft : Alignment.centerRight))
          ..add(marker(SpeedDragKind.end, l10n.telestratorLayerEnd, wide ? left + width - _handle : left + width,
              wide ? Alignment.centerRight : Alignment.centerLeft));
      }
    }
    return SizedBox(height: _rowHeight, child: Stack(children: [...children, ...markers]));
  }

  /// Zoom track: one bar per region on the trimmed range (label `×2.0`), same gestures and 48 dp
  /// markers as the speed track.
  Widget _zoomRegionTrack(BuildContext context, AppLocalizations l10n, ColorScheme scheme, double Function(int) x,
      double contentWidth, bool reduce) {
    final regions = widget.zoomRegions!;
    final origin = widget.trimStartMs;
    final selectedIndex = widget.selectedZoomIndex;
    final textTheme = Theme.of(context).textTheme;
    double clampLeft(double v) => v.clamp(0.0, math.max(0.0, contentWidth - _handle)).toDouble();
    final base = scheme.primary;
    final on = ThemeData.estimateBrightnessForColor(base) == Brightness.dark
        ? VincerePalette.of(context).onHero
        : VincerePalette.of(context).heroSurface;
    final children = <Widget>[
      Positioned(
        left: x(widget.trimStartMs),
        width: math.max(0, x(widget.trimEndMs) - x(widget.trimStartMs)),
        top: 0,
        height: _rowHeight,
        child: GestureDetector(
          key: const ValueKey('clip-zoom-track'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? () => widget.onZoomSelect?.call(null) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: (_rowHeight - _barHeight) / 2),
            child: DecoratedBox(
              decoration: BoxDecoration(color: scheme.onSurface.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ),
    ];
    final markers = <Widget>[];
    for (final (i, r) in regions.indexed) {
      final left = x(origin + r.startMs);
      final right = x(origin + r.endMs);
      final width = math.max(right - left, 24.0);
      final selected = i == selectedIndex;
      final text = '×${_zoomFactor(r)}';
      children.add(Positioned(
        left: left,
        width: width,
        top: 0,
        height: _rowHeight,
        child: Semantics(
          button: true,
          selected: selected,
          label: l10n.viewerZoomReadout(_zoomFactor(r), _clock(r.startMs), _clock(r.endMs)),
          child: GestureDetector(
            key: ValueKey('clip-zoom-bar-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled
                ? () {
                    HapticFeedback.selectionClick();
                    widget.onZoomSelect?.call(i);
                  }
                : null,
            onHorizontalDragStart: widget.enabled ? (_) => _startZoomDrag(i) : null,
            onHorizontalDragUpdate: widget.enabled ? (d) => _updateZoomDrag(i, SpeedDragKind.move, d.delta.dx) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: (_rowHeight - _barHeight) / 2),
              child: AnimatedContainer(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 150),
              curve: Curves.easeOutCubic,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: base.withValues(alpha: selected ? 1 : 0.85),
                borderRadius: BorderRadius.circular(10),
                border: selected ? Border.all(color: scheme.onSurface, width: 2) : null,
              ),
              child: ClipRect(
                child: OverflowBox(
                  minWidth: 0,
                  maxWidth: double.infinity,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.zoom_in, size: 16, color: on),
                    const SizedBox(width: 2),
                    Text(
                      text,
                      style: textTheme.labelSmall?.copyWith(
                          color: on, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ]),
                ),
              ),
              ),
            ),
          ),
        ),
      ));
      if (selected) {
        final wide = width >= 2 * _handle;
        Widget marker(SpeedDragKind kind, String label, double at, Alignment grip) => Positioned(
              left: clampLeft(at),
              top: 0,
              width: _handle,
              height: _rowHeight,
              child: Semantics(
                label: label,
                child: GestureDetector(
                  key: ValueKey('clip-zoom-marker-${kind.name}'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: widget.enabled ? (_) => _startZoomDrag(i) : null,
                  onHorizontalDragUpdate: widget.enabled ? (d) => _updateZoomDrag(i, kind, d.delta.dx) : null,
                  child: Align(
                    alignment: grip,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Container(
                        width: 4,
                        height: _barHeight * 0.55,
                        decoration: BoxDecoration(color: wide ? on : scheme.onSurface, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                  ),
                ),
              ),
            );
        markers
          ..add(marker(SpeedDragKind.start, l10n.telestratorLayerStart, wide ? left : left - _handle,
              wide ? Alignment.centerLeft : Alignment.centerRight))
          ..add(marker(SpeedDragKind.end, l10n.telestratorLayerEnd, wide ? left + width - _handle : left + width,
              wide ? Alignment.centerRight : Alignment.centerLeft));
      }
    }
    return SizedBox(height: _rowHeight, child: Stack(children: [...children, ...markers]));
  }

  Widget _ruler(BuildContext context, ColorScheme scheme, double Function(int) x) {
    const steps = [500, 1000, 2000, 5000, 10000, 15000, 30000, 60000, 120000, 300000];
    final step = steps.firstWhere((s) => s / _duration * _trackWidth >= 64, orElse: () => steps.last);
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    return SizedBox(
      height: _rulerHeight,
      child: Stack(children: [
        for (var ms = 0; ms <= _duration; ms += step)
          Positioned(
            left: x(ms) + 3,
            top: 4,
            child: Text(_short(ms), style: style, maxLines: 1, softWrap: false),
          ),
      ]),
    );
  }

  List<Widget> _bar(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme scheme,
    TelestratorElement e,
    (double, double) extent,
    int lane,
    double contentWidth,
    bool reduce,
    bool selected,
  ) {
    final t = _timingOf(e);
    final inTrim = t.isFreeze
        ? t.startMs >= widget.trimStartMs && t.startMs <= widget.trimEndMs
        : t.endMs! > widget.trimStartMs && t.startMs < widget.trimEndMs;
    final base = _colorOf(e, scheme);
    final on = ThemeData.estimateBrightnessForColor(base) == Brightness.dark ? VincerePalette.of(context).onHero : VincerePalette.of(context).heroSurface;
    final width = extent.$2 - extent.$1;
    final kind = _kindLabel(l10n, e.kind);
    final range = t.isFreeze
        ? telestratorSeconds(context, t.holdMs(widget.fallbackHoldMs))
        : '${_short(t.startMs)}–${_short(t.endMs!)}';
    final label = t.isFreeze
        ? '$kind, ${l10n.telestratorLayerFreeze(_clock(t.startMs), range)}'
        : '$kind, ${l10n.telestratorLayerWindow(_clock(t.startMs), _clock(t.endMs!))}';
    final showText = width >= 104;
    final textStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: on,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    final body = AnimatedContainer(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      height: _barHeight,
      width: width,
      padding: EdgeInsets.symmetric(horizontal: selected && t.isWindow ? 14 : 8),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: base.withValues(alpha: inTrim ? (selected ? 1 : 0.8) : 0.3),
        borderRadius: BorderRadius.circular(10),
        border: selected ? Border.all(color: scheme.onSurface, width: 2) : null,
      ),
      child: ClipRect(
        child: OverflowBox(minWidth: 0, maxWidth: double.infinity, alignment: Alignment.centerLeft, child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(_kindIcon(e.kind), size: 18, color: on),
          if (t.isFreeze) ...[
            const SizedBox(width: 2),
            Icon(Icons.pause, size: 14, color: on),
          ],
          if (showText || t.isFreeze) ...[
            const SizedBox(width: 4),
            Text(range, style: textStyle, maxLines: 1, softWrap: false, overflow: TextOverflow.clip),
          ],
        ])),
      ),
    );
    final handles = t.isWindow && selected;
    // Handles are 48 dp wide siblings of the bar (so they are hit-tested): inside it when it is wide
    // enough, outside it otherwise.
    final wide = width >= 2 * _handle;
    double clampLeft(double v) => v.clamp(0.0, math.max(0.0, contentWidth - _handle)).toDouble();
    final rowTop = 4 + lane * _rowHeight;
    final gripColor = wide ? on : scheme.onSurface;
    return [
      Positioned(
        left: extent.$1,
        top: rowTop,
        width: width,
        height: _rowHeight,
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: GestureDetector(
            key: ValueKey('telestrator-layer-${e.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled
                ? () {
                    HapticFeedback.selectionClick();
                    widget.onSelect(e.id);
                  }
                : null,
            onHorizontalDragStart: widget.enabled ? (_) => _startDrag(e, _Drag.move) : null,
            onHorizontalDragUpdate: widget.enabled ? (d) => _updateDrag(d.delta.dx) : null,
            onHorizontalDragEnd: widget.enabled ? (_) => _endDrag() : null,
            onHorizontalDragCancel: widget.enabled ? _endDrag : null,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: (_rowHeight - _barHeight) / 2), child: body),
          ),
        ),
      ),
      if (handles) ...[
        _handleBox(l10n.telestratorLayerStart, e, _Drag.start,
            left: clampLeft(wide ? extent.$1 : extent.$1 - _handle),
            top: rowTop,
            color: gripColor,
            grip: wide ? Alignment.centerLeft : Alignment.centerRight),
        _handleBox(l10n.telestratorLayerEnd, e, _Drag.end,
            left: clampLeft(wide ? extent.$2 - _handle : extent.$2),
            top: rowTop,
            color: gripColor,
            grip: wide ? Alignment.centerRight : Alignment.centerLeft),
      ],
    ];
  }


  Widget _handleBox(String label, TelestratorElement e, _Drag kind,
      {required double left, required double top, required Color color, required Alignment grip}) {
    return Positioned(
      left: left,
      top: top,
      width: _handle,
      height: _rowHeight,
      child: Semantics(
        label: label,
        child: GestureDetector(
          key: ValueKey('telestrator-handle-${kind.name}-${e.id}'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: widget.enabled ? (_) => _startDrag(e, kind) : null,
          onHorizontalDragUpdate: widget.enabled ? (d) => _updateDrag(d.delta.dx) : null,
          onHorizontalDragEnd: widget.enabled ? (_) => _endDrag() : null,
          onHorizontalDragCancel: widget.enabled ? _endDrag : null,
          child: Align(
            alignment: grip,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Container(
                width: 4,
                height: _barHeight * 0.5,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
