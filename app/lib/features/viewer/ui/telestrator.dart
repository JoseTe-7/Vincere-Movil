import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../clips/motion_track.dart';
import '../clips/telestrator_timing.dart'
    show
        OverlayLayerKind,
        TextOverlay,
        TextOverlayStyle,
        partitionStrokes,
        textOverlayDefaultSize,
        textOverlayMaxSize,
        textOverlayMinSize;
import '../clips/text_overlay_paint.dart';
import 'telestrator_hit.dart';
import 'telestrator_shapes.dart';
import 'telestrator_text_dialog.dart';

/// One freehand or shape line. Points are fractions of the video's width and height, so a stroke
/// stays on the same spot of the picture when the screen rotates or the layout changes.
///
/// [color] already contains the opacity in its alpha channel (the native exporters only understand
/// ARGB colours). [width] (logical pixels) and [opacity] are optional editor metadata: legacy
/// drawings lack them and are painted with the default thickness.
@immutable
class TelestratorStroke {
  TelestratorStroke(this.color, List<Offset> points, {this.width, double? opacity, this.style, this.group, this.track})
      : points = List<Offset>.unmodifiable(points),
        opacity = opacity ?? color.a;

  final Color color;
  final List<Offset> points;
  final double? width;
  final double opacity;

  /// Arrow style name (informational, for editors that restore the selector).
  final String? style;

  /// Strokes drawn by one gesture (an arrow with its head or dashes, a court) share a group: they
  /// are erased and animated together.
  final String? group;

  /// Motion of the whole group; only the first stroke of a group carries it.
  final MotionTrack? track;

  TelestratorStroke withPoint(Offset point) =>
      TelestratorStroke(color, [...points, point], width: width, opacity: opacity, style: style, group: group, track: track);

  TelestratorStroke withTrack(MotionTrack? next) =>
      TelestratorStroke(color, points, width: width, opacity: opacity, style: style, group: group, track: next);
}

/// Editable shaded area: translucent fill plus outline, with draggable vertices.
@immutable
class TelestratorZone {
  TelestratorZone(List<Offset> vertices, this.color, {this.width, double? opacity})
      : vertices = List<Offset>.unmodifiable(vertices),
        opacity = opacity ?? color.a;

  final List<Offset> vertices;

  /// Outline colour with opacity baked into alpha; the fill is a see-through version of it.
  final Color color;
  final double? width;
  final double opacity;

  Color get fillColor => color.withValues(alpha: color.a * 0.32);

  TelestratorZone withVertices(List<Offset> next) =>
      TelestratorZone(next, color, width: width, opacity: opacity);

  TelestratorZone withStyle({Color? color, double? opacity}) =>
      TelestratorZone(vertices, color ?? this.color, width: width, opacity: opacity ?? this.opacity);
}

/// Editable overhead spotlight over a player: [center] is where the player stands.
@immutable
class TelestratorSpot {
  const TelestratorSpot(this.center, this.radius, this.color, {this.track});

  final Offset center;

  /// Halo radius as a fraction of the frame width.
  final double radius;
  final Color color;

  /// Optional motion (positions of the centre over time, see [MotionTrack]).
  final MotionTrack? track;

  /// Static move: a recorded motion travels with the spot.
  TelestratorSpot moved(Offset to) => TelestratorSpot(to, radius, color, track: track?.shifted(to - center));

  TelestratorSpot withTrack(MotionTrack? next) => TelestratorSpot(center, radius, color, track: next);
}

enum TelestratorHitKind { stroke, zone, spot, text }

/// Element found under a finger by [TelestratorController.hitTest].
@immutable
class TelestratorHit {
  const TelestratorHit(this.kind, this.index, {this.group});

  final TelestratorHitKind kind;

  /// Index into strokes / zones / spots at the time of the hit.
  final int index;

  /// Group of the hit stroke (an arrow with its head and dashes), when it has one.
  final String? group;

  @override
  bool operator ==(Object other) =>
      other is TelestratorHit && other.kind == kind && other.index == index && other.group == group;

  @override
  int get hashCode => Object.hash(kind, index, group);
}

class _Snapshot {
  const _Snapshot(this.strokes, this.zones, this.spots, this.texts);

  final List<TelestratorStroke> strokes;
  final List<TelestratorZone> zones;
  final List<TelestratorSpot> spots;
  final List<TextOverlay> texts;
}

/// Drawing controller for one paused frame. The editor persists the result beside the source clip
/// through ClipDrawingsStore; the export pipeline inserts the marked frame as a timed freeze.
class TelestratorController extends ChangeNotifier {
  /// Twelve vivid colours that read on grass, courts and dark kit.
  static const colors = <Color>[
    Color(0xFFE53935), // red
    Color(0xFFFF7043), // orange
    Color(0xFFFFB300), // amber
    Color(0xFFFFEB3B), // yellow
    Color(0xFF9CCC65), // lime
    Color(0xFF43A047), // green
    Color(0xFF00BFA5), // teal
    Color(0xFF29B6F6), // sky
    Color(0xFF1E5BFF), // blue
    Color(0xFF8E24AA), // purple
    Color(0xFFEC407A), // pink
    Colors.white,
  ];

  static const minWidth = 2.0;
  static const maxWidth = 14.0;
  static const maxRecents = 6;
  static const _historyLimit = 80;

  List<TelestratorStroke> _strokes = [];
  List<TelestratorZone> _zones = [];
  List<TelestratorSpot> _spots = [];
  List<TextOverlay> _texts = [];
  final List<_Snapshot> _undo = [];
  final List<_Snapshot> _redo = [];

  Color _color = colors.first;
  double _opacity = 1;
  double _width = 5;
  final List<Color> _recents = [];
  int? _selectedZone;
  int? _selectedSpot;
  int? _selectedText;
  double _textSize = textOverlayDefaultSize;
  TextOverlayStyle _textStyle = TextOverlayStyle.pill;
  String? _selectedGroup;
  MotionRecorder? _recorder;
  bool _following = false;
  int _groupSeq = 0;
  TelestratorHit? _eraseCandidate;

  /// Set by hosts that can play the video under the canvas; shows the "follow" control.
  bool motionEnabled = false;

  TelestratorTool _tool = TelestratorTool.pen;
  ShapeOptions _options = const ShapeOptions();

  /// Aspect ratio (width / height) of the video the canvas covers; set by the canvas.
  double aspect = 16 / 9;

  TelestratorTool get tool => _tool;
  ShapeOptions get options => _withHead(_options);
  Color get color => _color;
  double get opacity => _opacity;
  double get width => _width;
  List<Color> get recents => List.unmodifiable(_recents);
  int? get selectedZone => _selectedZone;
  int? get selectedSpot => _selectedSpot;
  int? get selectedText => _selectedText;
  double get textSize => _textSize;
  TextOverlayStyle get textStyle => _textStyle;
  List<TextOverlay> get texts => List.unmodifiable(_texts);
  String? get selectedGroup => _selectedGroup;
  bool get hasMotionSelection => _selectedSpot != null || _selectedGroup != null;
  bool get following => _following;
  bool get recording => _recorder != null;
  TelestratorHit? get eraseCandidate => _eraseCandidate;

  /// Whether any element moves (the host then keeps a clock running while the video plays).
  bool get hasMotion => _spots.any((s) => s.track != null) || _strokes.any((s) => s.track != null);

  /// Arrow head grows with the line thickness (1.0 at the default thickness).
  double get headScale => (_width / 6).clamp(0.6, 2.2).toDouble();

  ShapeOptions _withHead(ShapeOptions o) =>
      ShapeOptions(curveSign: o.curveSign, court: o.court, arrowStyle: o.arrowStyle, headScale: headScale);

  /// Colour used for new strokes: base colour with the current opacity.
  Color get drawColor => _color.withValues(alpha: _opacity);

  List<TelestratorStroke> get strokes => List.unmodifiable(_strokes);
  List<TelestratorZone> get zones => List.unmodifiable(_zones);
  List<TelestratorSpot> get spots => List.unmodifiable(_spots);
  bool get isEmpty => _strokes.isEmpty && _zones.isEmpty && _spots.isEmpty && _texts.isEmpty;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  set tool(TelestratorTool value) {
    if (_tool == value) return;
    _tool = value;
    _selectedZone = null;
    _selectedText = null;
    _eraseCandidate = null;
    if (value == TelestratorTool.eraser) {
      _selectedSpot = null;
      _selectedGroup = null;
      _following = false;
      _recorder = null;
    }
    notifyListeners();
  }

  void setOptions({int? curveSign, CourtKind? court, ArrowStyle? arrowStyle}) {
    _options = ShapeOptions(
      curveSign: curveSign ?? _options.curveSign,
      court: court ?? _options.court,
      arrowStyle: arrowStyle ?? _options.arrowStyle,
    );
    notifyListeners();
  }

  set color(Color c) {
    _color = c.withValues(alpha: 1);
    _restyleSelectedZone();
    _restyleSelectedText(color: _color);
    notifyListeners();
  }

  set opacity(double value) {
    _opacity = value.clamp(0.1, 1.0).toDouble();
    _restyleSelectedZone();
    notifyListeners();
  }

  set width(double value) {
    _width = value.clamp(minWidth, maxWidth).toDouble();
    notifyListeners();
  }

  /// Remembers a custom colour (most recent first, at most [maxRecents], no duplicates).
  void rememberColor(Color c) {
    final solid = c.withValues(alpha: 1);
    _recents.removeWhere((e) => e.toARGB32() == solid.toARGB32());
    _recents.insert(0, solid);
    if (_recents.length > maxRecents) _recents.removeRange(maxRecents, _recents.length);
    notifyListeners();
  }

  void _restyleSelectedText({Color? color, double? size, TextOverlayStyle? style}) {
    final i = _selectedText;
    if (i == null || i >= _texts.length) return;
    _texts = [..._texts]..[i] = _texts[i].copyWith(
        color: color?.toARGB32(),
        size: size,
        style: style,
        bg: color == null ? null : _plateFor(color),
      );
  }

  /// Plate colour that keeps the text readable: dark under light text and the other way round.
  static int _plateFor(Color text) => text.computeLuminance() > 0.5 ? 0xFF000000 : 0xFFFFFFFF;

  /// Size of new texts (fraction of the frame height); also resizes the selected one.
  set textSize(double value) {
    _textSize = value.clamp(textOverlayMinSize, textOverlayMaxSize).toDouble();
    _restyleSelectedText(size: _textSize);
    notifyListeners();
  }

  set textStyle(TextOverlayStyle value) {
    _textStyle = value;
    _restyleSelectedText(style: value);
    notifyListeners();
  }

  void _restyleSelectedZone() {
    final i = _selectedZone;
    if (i == null || i >= _zones.length) return;
    _zones = [..._zones]..[i] = _zones[i].withStyle(color: drawColor, opacity: _opacity);
  }

  // region History

  _Snapshot _snapshot() => _Snapshot(_strokes, _zones, _spots, _texts);

  void _restore(_Snapshot s) {
    _strokes = s.strokes;
    _zones = s.zones;
    _spots = s.spots;
    _texts = s.texts;
    if (_selectedText != null && _selectedText! >= _texts.length) _selectedText = null;
    if (_selectedZone != null && _selectedZone! >= _zones.length) _selectedZone = null;
    if (_selectedSpot != null && _selectedSpot! >= _spots.length) _selectedSpot = null;
    if (_selectedGroup != null && !_strokes.any((s) => s.group == _selectedGroup)) _selectedGroup = null;
    _recorder = null;
    _eraseCandidate = null;
  }

  void _checkpoint() {
    _undo.add(_snapshot());
    if (_undo.length > _historyLimit) _undo.removeAt(0);
    _redo.clear();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_snapshot());
    _restore(_undo.removeLast());
    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_snapshot());
    _restore(_redo.removeLast());
    notifyListeners();
  }

  void clear() {
    if (isEmpty) return;
    _checkpoint();
    _strokes = [];
    _zones = [];
    _spots = [];
    _texts = [];
    _selectedZone = null;
    _selectedSpot = null;
    _selectedText = null;
    _selectedGroup = null;
    _recorder = null;
    notifyListeners();
  }

  /// Marks the start of a continuous edit (a drag) as one undo step.
  void beginEdit() => _checkpoint();

  // endregion

  // region Strokes and shapes

  /// Adds a finished shape (outline in the colour, hatching see-through) as one undo step.
  void addShape(ShapeResult shape) {
    if (shape.isEmpty) return;
    _checkpoint();
    final style = _tool == TelestratorTool.arrow ? options.arrowStyle.name : null;
    final fillColor = drawColor.withValues(alpha: _opacity * 0.5);
    final group = 'g${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_groupSeq++}';
    // The first stroke of a group is its "master" (it carries the motion track and the anchor).
    final lines = [
      for (final line in shape.fill) (line, fillColor, null),
      for (final line in shape.outline) (line, drawColor, style),
    ];
    _strokes = [
      ..._strokes,
      for (final (line, color, lineStyle) in lines)
        TelestratorStroke(color, line, width: _width, opacity: _opacity, style: lineStyle, group: group),
    ];
    notifyListeners();
  }

  void begin(Offset point) {
    _checkpoint();
    _strokes = [..._strokes, TelestratorStroke(drawColor, [point], width: _width, opacity: _opacity)];
    notifyListeners();
  }

  void extend(Offset point) {
    if (_strokes.isEmpty) return;
    // Stroke points are immutable snapshots; replace the last stroke instead of mutating it.
    _strokes = [..._strokes]..[_strokes.length - 1] = _strokes.last.withPoint(point);
    notifyListeners();
  }

  // endregion

  // region Zones

  /// Creates a rectangular zone from two opposite corners and selects it.
  void addZoneRect(Offset a, Offset b) {
    final rect = Rect.fromPoints(a, b);
    if (rect.width < 0.01 || rect.height < 0.01) return;
    _checkpoint();
    _zones = [
      ..._zones,
      TelestratorZone(
        [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft],
        drawColor,
        width: _width,
        opacity: _opacity,
      ),
    ];
    _selectedZone = _zones.length - 1;
    notifyListeners();
  }

  void selectZone(int? index) {
    if (_selectedZone == index) return;
    _selectedZone = index;
    notifyListeners();
  }

  void moveVertex(int zone, int vertex, Offset to) {
    if (zone >= _zones.length || vertex >= _zones[zone].vertices.length) return;
    final next = [..._zones[zone].vertices]..[vertex] = Offset(to.dx.clamp(0.0, 1.0).toDouble(), to.dy.clamp(0.0, 1.0).toDouble());
    _zones = [..._zones]..[zone] = _zones[zone].withVertices(next);
    notifyListeners();
  }

  /// Inserts a vertex so it becomes index [at]; returns that index.
  int insertVertex(int zone, int at, Offset point) {
    if (zone >= _zones.length) return -1;
    _checkpoint();
    final next = [..._zones[zone].vertices]..insert(at, point);
    _zones = [..._zones]..[zone] = _zones[zone].withVertices(next);
    notifyListeners();
    return at;
  }

  /// Removes a vertex; a zone always keeps at least 3.
  bool removeVertex(int zone, int vertex) {
    if (zone >= _zones.length || _zones[zone].vertices.length <= 3) return false;
    _checkpoint();
    final next = [..._zones[zone].vertices]..removeAt(vertex);
    _zones = [..._zones]..[zone] = _zones[zone].withVertices(next);
    notifyListeners();
    return true;
  }

  // endregion

  // region Texts

  /// Adds a text centred on [at] (frame fractions) in the current colour, size and style and selects
  /// it. Blank text adds nothing and returns -1.
  int addText(String text, Offset at) {
    final value = text.trim();
    if (value.isEmpty) return -1;
    _checkpoint();
    _texts = [
      ..._texts,
      TextOverlay(
        text: value,
        x: at.dx.clamp(0.0, 1.0).toDouble(),
        y: at.dy.clamp(0.0, 1.0).toDouble(),
        size: _textSize,
        color: _color.toARGB32(),
        style: _textStyle,
        bg: _plateFor(_color),
      ),
    ];
    _selectedText = _texts.length - 1;
    notifyListeners();
    return _selectedText!;
  }

  /// Replaces the words of text [index]; blank removes it.
  void editText(int index, String text) {
    if (index < 0 || index >= _texts.length) return;
    final value = text.trim();
    if (value == _texts[index].text) return;
    _checkpoint();
    if (value.isEmpty) {
      _texts = [..._texts]..removeAt(index);
      _selectedText = null;
    } else {
      _texts = [..._texts]..[index] = _texts[index].copyWith(text: value);
    }
    notifyListeners();
  }

  void selectText(int? index) {
    if (_selectedText == index) return;
    _selectedText = index;
    final i = index;
    if (i != null && i < _texts.length) {
      // The sliders and the colour row show (and then edit) the style of the selected text.
      _textSize = _texts[i].size;
      _textStyle = _texts[i].style;
      _color = Color(_texts[i].color).withValues(alpha: 1);
    }
    notifyListeners();
  }

  void moveText(int index, Offset to) {
    if (index >= _texts.length) return;
    _texts = [..._texts]..[index] = _texts[index].copyWith(
        x: to.dx.clamp(0.0, 1.0).toDouble(),
        y: to.dy.clamp(0.0, 1.0).toDouble(),
      );
    notifyListeners();
  }

  /// Index of the text under [local] (px in a canvas of [size]), topmost first.
  int? textAt(Offset local, Size size) {
    if (size.isEmpty) return null;
    for (var i = _texts.length - 1; i >= 0; i--) {
      if (layoutTextOverlay(_texts[i], size).box.inflate(8).contains(local)) return i;
    }
    return null;
  }

  // endregion

  // region Spotlights

  /// Places a spotlight; returns its index.
  int addSpot(Offset at) {
    _checkpoint();
    final radius = 0.035 + (_width - minWidth) / (maxWidth - minWidth) * 0.05;
    _spots = [..._spots, TelestratorSpot(at, radius, drawColor)];
    notifyListeners();
    return _spots.length - 1;
  }

  void selectSpot(int? index) {
    if (_selectedSpot == index && _selectedGroup == null) return;
    _selectedSpot = index;
    _selectedGroup = null;
    notifyListeners();
  }

  void moveSpot(int index, Offset to) {
    if (index >= _spots.length) return;
    _spots = [..._spots]..[index] = _spots[index].moved(
        Offset(to.dx.clamp(0.0, 1.0).toDouble(), to.dy.clamp(0.0, 1.0).toDouble()));
    notifyListeners();
  }

  // endregion

  // region Motion

  /// Selects the animatable element under [hit] (a spotlight or an arrow group); null clears.
  void selectHit(TelestratorHit? hit) {
    final spot = hit?.kind == TelestratorHitKind.spot ? hit!.index : null;
    final group = hit?.kind == TelestratorHitKind.stroke ? hit!.group : null;
    if (_selectedSpot == spot && _selectedGroup == group) return;
    _selectedSpot = spot;
    _selectedGroup = group;
    notifyListeners();
  }

  void clearSelection() {
    if (!hasMotionSelection) return;
    _selectedSpot = null;
    _selectedGroup = null;
    notifyListeners();
  }

  /// Follow mode: the host plays the video at 0.5x and finger drags are recorded as motion.
  set following(bool value) {
    if (_following == value) return;
    if (!value) _finishRecording();
    _following = value;
    notifyListeners();
  }

  Offset? _groupAnchor(String group) {
    for (final s in _strokes) {
      if (s.group == group && s.points.isNotEmpty) return s.points.first;
    }
    return null;
  }

  MotionTrack? _groupTrack(String group) {
    for (final s in _strokes) {
      if (s.group == group && s.track != null) return s.track;
    }
    return null;
  }

  MotionTrack? get selectedTrack {
    final spot = _selectedSpot;
    if (spot != null && spot < _spots.length) return _spots[spot].track;
    final group = _selectedGroup;
    return group == null ? null : _groupTrack(group);
  }

  Offset? get _selectedAnchor {
    final spot = _selectedSpot;
    if (spot != null && spot < _spots.length) return _spots[spot].center;
    final group = _selectedGroup;
    return group == null ? null : _groupAnchor(group);
  }

  void _applySelectedTrack(MotionTrack? track) {
    final spot = _selectedSpot;
    if (spot != null && spot < _spots.length) {
      _spots = [..._spots]..[spot] = _spots[spot].withTrack(track);
      return;
    }
    final group = _selectedGroup;
    if (group == null) return;
    var first = true;
    _strokes = [
      for (final s in _strokes)
        if (s.group == group)
          () {
            final next = s.withTrack(first ? track : null);
            first = false;
            return next;
          }()
        else
          s,
    ];
  }

  /// Displacement of every animated stroke group at [tMs] (video ms since the drawing started).
  Map<String, Offset> groupOffsets(int tMs) {
    final out = <String, Offset>{};
    for (final s in _strokes) {
      final g = s.group, track = s.track;
      if (g == null || track == null || s.points.isEmpty) continue;
      out[g] = track.offsetAt(tMs, s.points.first);
    }
    return out;
  }

  Offset spotOffset(TelestratorSpot spot, int tMs) => spot.track?.offsetAt(tMs, spot.center) ?? Offset.zero;

  /// Starts recording the selected element at video time [tMs]; the finger is at [finger] (frame
  /// fractions). The whole recording is one undo step. Returns false when nothing is selected.
  bool beginRecording(int tMs, Offset finger) {
    final anchor = _selectedAnchor;
    if (anchor == null || _recorder != null) return false;
    final current = selectedTrack;
    final t0 = tMs < 0 ? 0 : tMs;
    final origin = current?.at(t0) ?? anchor;
    var prefix = current?.keysBefore(t0) ?? <MotionKey>[];
    if (prefix.isEmpty && t0 > 0) prefix = [MotionKey(0, anchor.dx, anchor.dy)];
    _checkpoint();
    _recorder = MotionRecorder(startMs: t0, origin: origin, fingerStart: finger, prefix: prefix);
    _applySelectedTrack(_recorder!.provisional());
    notifyListeners();
    return true;
  }

  void recordMove(int tMs, Offset finger) {
    final rec = _recorder;
    if (rec == null) return;
    rec.add(tMs < 0 ? 0 : tMs, finger);
    _applySelectedTrack(rec.provisional());
    notifyListeners();
  }

  /// Finishes the recording: the samples are simplified and stored. A tap without any movement
  /// leaves the drawing untouched (and no undo step).
  void endRecording() {
    if (_recorder == null) return;
    _finishRecording();
    notifyListeners();
  }

  void _finishRecording() {
    final rec = _recorder;
    if (rec == null) return;
    _recorder = null;
    final moved = rec.rawKeys.length >= 2;
    if (!moved) {
      if (_undo.isNotEmpty) _restore(_undo.removeLast());
      return;
    }
    _applySelectedTrack(rec.finish());
  }

  // endregion

  // region Hit testing and eraser

  /// Element under [local] (px inside a canvas of [size]) with a [tolerance] for fingers. Topmost
  /// first: strokes, spotlights, then zones. With [animatableOnly] only arrows and spotlights count.
  TelestratorHit? hitTest(Offset local, Size size, {int tMs = 0, double tolerance = telestratorHitTolerance, bool animatableOnly = false}) {
    if (size.isEmpty) return null;
    if (!animatableOnly) {
      final text = textAt(local, size);
      if (text != null) return TelestratorHit(TelestratorHitKind.text, text);
    }
    final offsets = groupOffsets(tMs);
    for (var i = _strokes.length - 1; i >= 0; i--) {
      final s = _strokes[i];
      if (animatableOnly && (s.group == null || s.style == null)) continue;
      final shift = s.group == null ? Offset.zero : (offsets[s.group] ?? Offset.zero);
      final reach = tolerance + (s.width ?? 5) / 2;
      if (distanceToPolyline(local, s.points, size, shift: shift) <= reach) {
        return TelestratorHit(TelestratorHitKind.stroke, i, group: s.group);
      }
    }
    final frac = Offset(local.dx / size.width, local.dy / size.height);
    for (var i = _spots.length - 1; i >= 0; i--) {
      final spot = _spots[i];
      final shift = spotOffset(spot, tMs);
      final centre = Offset((spot.center.dx + shift.dx) * size.width, (spot.center.dy + shift.dy) * size.height);
      final rx = spot.radius * size.width + tolerance;
      final ry = spot.radius * SpotlightGeometry.flatten * size.width + tolerance;
      final dx = (local.dx - centre.dx) / rx, dy = (local.dy - centre.dy) / ry;
      final inHalo = dx * dx + dy * dy <= 1;
      final inBeam = SpotlightGeometry(spot.center, spot.radius, size.width / size.height).contains(frac - shift);
      if (inHalo || inBeam) return TelestratorHit(TelestratorHitKind.spot, i);
    }
    if (!animatableOnly) {
      for (var i = _zones.length - 1; i >= 0; i--) {
        final vs = _zones[i].vertices;
        if (pointInPolygon(frac, vs) || distanceToPolygonEdge(local, vs, size) <= tolerance) {
          return TelestratorHit(TelestratorHitKind.zone, i);
        }
      }
    }
    return null;
  }

  /// Marks the element that a tap-and-release would erase (shown with a subtle highlight).
  void setEraseCandidate(TelestratorHit? hit) {
    if (_eraseCandidate == hit) return;
    _eraseCandidate = hit;
    notifyListeners();
  }

  /// Removes the element of [hit] (an arrow takes its head and dashes along) as one undo step.
  bool erase(TelestratorHit hit) {
    switch (hit.kind) {
      case TelestratorHitKind.stroke:
        if (hit.index >= _strokes.length) return false;
        _checkpoint();
        final group = hit.group;
        _strokes = group == null
            ? ([..._strokes]..removeAt(hit.index))
            : [for (final s in _strokes) if (s.group != group) s];
      case TelestratorHitKind.zone:
        if (hit.index >= _zones.length) return false;
        _checkpoint();
        _zones = [..._zones]..removeAt(hit.index);
      case TelestratorHitKind.spot:
        if (hit.index >= _spots.length) return false;
        _checkpoint();
        _spots = [..._spots]..removeAt(hit.index);
      case TelestratorHitKind.text:
        if (hit.index >= _texts.length) return false;
        _checkpoint();
        _texts = [..._texts]..removeAt(hit.index);
        _selectedText = null;
    }
    _eraseCandidate = null;
    if (_selectedZone != null && _selectedZone! >= _zones.length) _selectedZone = null;
    if (_selectedSpot != null && _selectedSpot! >= _spots.length) _selectedSpot = null;
    if (_selectedGroup != null && !_strokes.any((s) => s.group == _selectedGroup)) _selectedGroup = null;
    notifyListeners();
    return true;
  }

  // endregion

  // region Persistence

  static List<List<double>> _pts(Iterable<Offset> points) => [for (final p in points) <double>[p.dx, p.dy]];

  /// JSON-safe snapshot used by the clip drawing sidecar and the native export pipeline. Zones and
  /// spotlights are emitted as an editable "master" entry (with `shape` metadata) followed by
  /// `child` polylines that approximate them for exporters that only understand polylines.
  List<Map<String, Object>> toJson() {
    final out = <Map<String, Object>>[];
    // Groups that move: their members carry `anchor`/`role` so exporters translate them together.
    final anchors = <String, Offset>{
      for (final s in _strokes)
        if (s.group != null && s.track != null && s.points.isNotEmpty) s.group!: s.points.first,
    };
    for (final stroke in _strokes) {
      final group = stroke.group;
      final moving = group != null && anchors.containsKey(group);
      out.add(<String, Object>{
        'color': stroke.color.toARGB32(),
        'points': _pts(stroke.points),
        if (stroke.width != null) 'width': stroke.width!,
        'opacity': stroke.opacity,
        if (stroke.style != null) 'style': stroke.style!,
        if (group != null) 'group': group,
        if (moving) 'role': stroke.track != null ? 'master' : 'child',
        if (moving) 'anchor': <double>[anchors[group]!.dx, anchors[group]!.dy],
        if (stroke.track != null) 'track': stroke.track!.toJson(),
      });
    }
    for (final zone in _zones) {
      final poly = zonePolylines(zone.vertices, aspect);
      if (poly.isEmpty) continue;
      out.add(<String, Object>{
        'color': zone.color.toARGB32(),
        'points': _pts(poly.outline.first),
        if (zone.width != null) 'width': zone.width!,
        'opacity': zone.opacity,
        'shape': <String, Object>{'type': 'zone', 'vertices': _pts(zone.vertices)},
      });
      for (final line in poly.fill) {
        out.add(<String, Object>{
          'color': zone.fillColor.toARGB32(),
          'points': _pts(line),
          if (zone.width != null) 'width': zone.width!,
          'child': true,
        });
      }
    }
    for (final (index, spot) in _spots.indexed) {
      final poly = SpotlightGeometry(spot.center, spot.radius, aspect).polylines();
      // Members of one spotlight share a group and the anchor (its centre), so the flattened
      // approximation moves with the centre in exporters that only know polylines.
      final group = 'spot$index';
      final anchor = <double>[spot.center.dx, spot.center.dy];
      out.add(<String, Object>{
        'color': spot.color.toARGB32(),
        'points': _pts(poly.outline.first),
        'opacity': spot.color.a,
        'shape': <String, Object>{
          'type': 'spot',
          'x': spot.center.dx,
          'y': spot.center.dy,
          'radius': spot.radius,
        },
        'group': group,
        'role': 'master',
        'anchor': anchor,
        if (spot.track != null) 'track': spot.track!.toJson(),
      });
      for (final line in poly.outline.skip(1)) {
        out.add(<String, Object>{
          'color': spot.color.toARGB32(),
          'points': _pts(line),
          'child': true,
          'group': group,
          'role': 'child',
          'anchor': anchor,
        });
      }
      for (final line in poly.fill) {
        out.add(<String, Object>{
          'color': spot.color.withValues(alpha: spot.color.a * 0.55).toARGB32(),
          'points': _pts(line),
          'child': true,
          'group': group,
          'role': 'child',
          'anchor': anchor,
        });
      }
    }
    for (final text in _texts) {
      out.add(text.toStroke());
    }
    return out;
  }

  /// The drawing split into one entry per element (an arrow, a zone, a spotlight, a text, or the
  /// set of free strokes): the unit of an independent layer. Concatenating the `strokes` of every
  /// entry gives back [toJson]. Empty when nothing is drawn.
  List<({OverlayLayerKind kind, List<Map<String, Object>> strokes})> toLayers() => [
        for (final part in partitionStrokes([for (final s in toJson()) Map<String, Object?>.from(s)]))
          (
            kind: part.kind,
            strokes: [
              for (final s in part.strokes) {for (final e in s.entries) if (e.value != null) e.key: e.value!},
            ],
          ),
      ];

  /// Replaces the current drawing with a previously saved snapshot. Invalid entries are ignored so
  /// a damaged legacy sidecar cannot break clip review; entries without the new optional fields
  /// (thickness, opacity, shape) load as plain polylines with the default thickness.
  void replaceFromJson(List<Map<String, dynamic>> rawStrokes) {
    final strokes = <TelestratorStroke>[];
    final zones = <TelestratorZone>[];
    final spots = <TelestratorSpot>[];
    final texts = <TextOverlay>[];
    for (final raw in rawStrokes) {
      final colorValue = raw['color'];
      if (colorValue is! num) continue;
      if (raw['child'] == true) continue; // export approximation of an editable shape
      final strokeColor = Color(colorValue.toInt());
      final width = raw['width'] is num ? (raw['width'] as num).toDouble() : null;
      final opacity = raw['opacity'] is num ? (raw['opacity'] as num).toDouble().clamp(0.0, 1.0).toDouble() : null;
      final shape = raw['shape'];
      if (shape is Map) {
        if (shape['type'] == 'text') {
          final text = TextOverlay.fromShape(shape, fallbackColor: strokeColor.toARGB32());
          if (text != null) texts.add(text);
          continue;
        }
        if (shape['type'] == 'zone' && shape['vertices'] is List) {
          final vertices = _readPoints(shape['vertices'] as List);
          if (vertices.length >= 3) zones.add(TelestratorZone(vertices, strokeColor, width: width, opacity: opacity));
          continue;
        }
        if (shape['type'] == 'spot' && shape['x'] is num && shape['y'] is num && shape['radius'] is num) {
          spots.add(TelestratorSpot(
            Offset((shape['x'] as num).toDouble().clamp(0.0, 1.0).toDouble(), (shape['y'] as num).toDouble().clamp(0.0, 1.0).toDouble()),
            (shape['radius'] as num).toDouble().clamp(0.01, 0.3).toDouble(),
            strokeColor,
            track: MotionTrack.fromJson(raw['track']),
          ));
          continue;
        }
      }
      final rawPoints = raw['points'];
      if (rawPoints is! List) continue;
      final points = _readPoints(rawPoints);
      if (points.isNotEmpty) {
        strokes.add(TelestratorStroke(
          strokeColor,
          points,
          width: width,
          opacity: opacity,
          style: raw['style'] is String ? raw['style'] as String : null,
          group: raw['group'] is String ? raw['group'] as String : null,
          track: raw['group'] is String ? MotionTrack.fromJson(raw['track']) : null,
        ));
      }
    }
    // Older files have no groups or tracks; for the new ones only the first stroke of a group
    // keeps the track (a duplicate in later members is dropped).
    final seenGroups = <String>{};
    for (var i = 0; i < strokes.length; i++) {
      final g = strokes[i].group;
      if (g == null) continue;
      if (!seenGroups.add(g) && strokes[i].track != null) strokes[i] = strokes[i].withTrack(null);
    }
    _strokes = strokes;
    _zones = zones;
    _spots = spots;
    _texts = texts;
    _undo.clear();
    _redo.clear();
    _selectedZone = null;
    _selectedText = null;
    _selectedSpot = null;
    _selectedGroup = null;
    _recorder = null;
    _following = false;
    if (strokes.isNotEmpty) {
      final last = strokes.last;
      _color = last.color.withValues(alpha: 1);
      _opacity = last.opacity.clamp(0.1, 1.0).toDouble();
      if (last.width != null) _width = last.width!.clamp(minWidth, maxWidth).toDouble();
    }
    notifyListeners();
  }

  static List<Offset> _readPoints(List raw) {
    final points = <Offset>[];
    for (final value in raw) {
      if (value is! List || value.length < 2 || value[0] is! num || value[1] is! num) continue;
      points.add(Offset(
        (value[0] as num).toDouble().clamp(0.0, 1.0).toDouble(),
        (value[1] as num).toDouble().clamp(0.0, 1.0).toDouble(),
      ));
    }
    return points;
  }

  // endregion
}

/// Draws [controller]'s drawing over the video and, when [enabled], edits it with a finger:
/// freehand with the pen, a shape dragged from start to end, tap-to-place spotlights and zones
/// whose vertices can be dragged. Sized to the video itself (inside its AspectRatio).
///
/// [clock] is the video time (ms since the drawing's own frame) used to place animated elements;
/// without it they rest at their drawn position. In follow mode (see
/// [TelestratorController.following]) a finger drag records the selected element's motion.
class TelestratorCanvas extends StatefulWidget {
  const TelestratorCanvas({super.key, required this.controller, required this.enabled, this.clock});

  final TelestratorController controller;
  final bool enabled;
  final ValueListenable<int>? clock;

  @override
  State<TelestratorCanvas> createState() => _TelestratorCanvasState();
}

class _TelestratorCanvasState extends State<TelestratorCanvas> {
  /// Visual vertex dot is 20pt; the touch target is 44pt.
  static const _handleHit = 22.0;

  final _preview = ValueNotifier<ShapeResult?>(null);
  Offset? _start;
  Offset? _current;
  Size _size = Size.zero;
  int? _dragZone;
  int? _dragVertex;
  int? _dragSpot;
  int? _dragText;
  bool _recordingPan = false;
  Offset? _lastErasePx;

  TelestratorController get _c => widget.controller;

  int get _t => math.max(0, widget.clock?.value ?? 0);


  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  Offset _rel(Offset p) => Offset(
        _size.width <= 0 ? 0 : (p.dx / _size.width).clamp(0, 1).toDouble(),
        _size.height <= 0 ? 0 : (p.dy / _size.height).clamp(0, 1).toDouble(),
      );

  Offset _px(Offset f) => Offset(f.dx * _size.width, f.dy * _size.height);

  double get _aspect => _size.height <= 0 ? 16 / 9 : _size.width / _size.height;

  int? _hitVertex(Offset local) {
    final zi = _c.selectedZone;
    if (zi == null || zi >= _c.zones.length) return null;
    final vs = _c.zones[zi].vertices;
    int? best;
    var bestDist = _handleHit;
    for (var i = 0; i < vs.length; i++) {
      final d = (_px(vs[i]) - local).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  /// Nearest side of the selected zone within reach: (index of the segment start, projected point).
  (int, Offset)? _hitSide(Offset local) {
    final zi = _c.selectedZone;
    if (zi == null || zi >= _c.zones.length) return null;
    final vs = _c.zones[zi].vertices;
    (int, Offset)? best;
    var bestDist = _handleHit;
    for (var i = 0; i < vs.length; i++) {
      final a = _px(vs[i]);
      final b = _px(vs[(i + 1) % vs.length]);
      final ab = b - a;
      final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
      if (len2 == 0) continue;
      final t = (((local - a).dx * ab.dx + (local - a).dy * ab.dy) / len2).clamp(0.0, 1.0).toDouble();
      final proj = a + ab * t;
      final d = (proj - local).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = (i, proj);
      }
    }
    return best;
  }

  int? _zoneAt(Offset local) {
    final p = _rel(local);
    final zones = _c.zones;
    for (var z = zones.length - 1; z >= 0; z--) {
      final vs = zones[z].vertices;
      var inside = false;
      for (var i = 0, j = vs.length - 1; i < vs.length; j = i++) {
        if ((vs[i].dy > p.dy) != (vs[j].dy > p.dy) &&
            p.dx < (vs[j].dx - vs[i].dx) * (p.dy - vs[i].dy) / (vs[j].dy - vs[i].dy) + vs[i].dx) {
          inside = !inside;
        }
      }
      if (inside) return z;
    }
    return null;
  }

  int? _spotAt(Offset local) {
    final p = _rel(local);
    final spots = _c.spots;
    for (var i = spots.length - 1; i >= 0; i--) {
      if (SpotlightGeometry(spots[i].center, spots[i].radius, _aspect).contains(p)) return i;
    }
    return null;
  }

  void _onTapDown(TapDownDetails d) {
    if (_c.tool == TelestratorTool.eraser && !_c.following) {
      _c.setEraseCandidate(_c.hitTest(d.localPosition, _size, tMs: _t));
    }
  }

  void _eraseAt(Offset local) {
    final hit = _c.hitTest(local, _size, tMs: _t);
    if (hit != null && _c.erase(hit)) HapticFeedback.selectionClick();
  }

  void _onTapUp(TapUpDetails d) {
    final local = d.localPosition;
    if (_c.following) {
      _c.selectHit(_c.hitTest(local, _size, tMs: _t, animatableOnly: true));
      return;
    }
    switch (_c.tool) {
      case TelestratorTool.eraser:
        final hit = _c.eraseCandidate ?? _c.hitTest(local, _size, tMs: _t);
        _c.setEraseCandidate(null);
        if (hit != null && _c.erase(hit)) HapticFeedback.selectionClick();
      case TelestratorTool.arrow:
        _c.selectHit(_c.hitTest(local, _size, tMs: _t, animatableOnly: true));
      case TelestratorTool.zone:
        if (_hitVertex(local) != null) return;
        final side = _hitSide(local);
        if (side != null) {
          HapticFeedback.selectionClick();
          _c.insertVertex(_c.selectedZone!, side.$1 + 1, _rel(side.$2));
        } else {
          _c.selectZone(_zoneAt(local));
        }
      case TelestratorTool.spotlight:
        final hit = _spotAt(local);
        _c.selectSpot(hit ?? _c.addSpot(_rel(local)));
      case TelestratorTool.text:
        _onTextTap(local);
      default:
        break;
    }
  }

  /// Text tool tap: an unselected text is selected, the selected one is edited, empty space starts a
  /// new text (blank input creates nothing).
  Future<void> _onTextTap(Offset local) async {
    final hit = _c.textAt(local, _size);
    if (hit != null && _c.selectedText != hit) {
      HapticFeedback.selectionClick();
      _c.selectText(hit);
      return;
    }
    final at = _rel(local);
    final initial = hit == null ? '' : _c.texts[hit].text;
    final value = await showTelestratorTextDialog(context, initial: initial);
    if (value == null || !mounted) return;
    if (hit == null) {
      if (_c.addText(value, at) >= 0) HapticFeedback.selectionClick();
    } else {
      _c.editText(hit, value);
    }
  }

  void _onPanStart(DragStartDetails d) {
    final local = d.localPosition;
    final p = _rel(local);
    if (_c.following) {
      // Pick something under the finger when nothing is selected yet, then start recording.
      if (!_c.hasMotionSelection) {
        _c.selectHit(_c.hitTest(local, _size, tMs: _t, animatableOnly: true));
      }
      if (_c.beginRecording(_t, p)) {
        _recordingPan = true;
        HapticFeedback.selectionClick();
      }
      return;
    }
    switch (_c.tool) {
      case TelestratorTool.eraser:
        _c.setEraseCandidate(null);
        _lastErasePx = local;
        _eraseAt(local);
      case TelestratorTool.pen:
        _c.begin(p);
      case TelestratorTool.zone:
        final vertex = _hitVertex(local);
        if (vertex != null) {
          _dragZone = _c.selectedZone;
          _dragVertex = vertex;
          _c.beginEdit();
        } else {
          _beginShape(p);
        }
      case TelestratorTool.text:
        final hit = _c.textAt(local, _size);
        if (hit != null) {
          _dragText = hit;
          _c.beginEdit();
          _c.selectText(hit);
        }
      case TelestratorTool.spotlight:
        final hit = _spotAt(local);
        if (hit != null) {
          _dragSpot = hit;
          _c.beginEdit();
        } else {
          _dragSpot = _c.addSpot(p);
        }
        _c.selectSpot(_dragSpot);
      default:
        _beginShape(p);
    }
  }

  void _beginShape(Offset p) {
    _start = p;
    _current = p;
    _updatePreview();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final p = _rel(d.localPosition);
    if (_recordingPan) {
      _c.recordMove(_t, p);
      return;
    }
    if (_c.tool == TelestratorTool.eraser && !_c.following) {
      final from = _lastErasePx ?? d.localPosition;
      final to = d.localPosition;
      // Sample along the finger path so a fast swipe cannot skip thin elements.
      final steps = math.max(1, ((to - from).distance / 8).ceil());
      for (var i = 1; i <= steps; i++) {
        _eraseAt(Offset.lerp(from, to, i / steps)!);
      }
      _lastErasePx = to;
      return;
    }
    if (_dragVertex != null && _dragZone != null) {
      _c.moveVertex(_dragZone!, _dragVertex!, p);
    } else if (_dragSpot != null) {
      _c.moveSpot(_dragSpot!, p);
    } else if (_dragText != null) {
      _c.moveText(_dragText!, p);
    } else if (_c.tool == TelestratorTool.pen) {
      _c.extend(p);
    } else if (_start != null) {
      _current = p;
      _updatePreview();
    }
  }

  void _updatePreview() {
    final s = _start, e = _current;
    _preview.value = (s == null || e == null) ? null : buildShape(_c.tool, s, e, _aspect, _c.options);
  }

  void _onPanEnd() {
    if (_recordingPan) {
      _recordingPan = false;
      _c.endRecording();
      return;
    }
    _lastErasePx = null;
    final s = _start, e = _current;
    final wasDragging = _dragVertex != null || _dragSpot != null || _dragText != null;
    _dragZone = _dragVertex = _dragSpot = _dragText = null;
    _start = _current = null;
    _preview.value = null;
    if (wasDragging || s == null || e == null) return;
    if (_c.tool == TelestratorTool.zone) {
      _c.addZoneRect(s, e);
    } else {
      _c.addShape(buildShape(_c.tool, s, e, _aspect, _c.options));
    }
  }

  void _onLongPressStart(LongPressStartDetails d) {
    if (_c.tool != TelestratorTool.zone) return;
    final vertex = _hitVertex(d.localPosition);
    if (vertex == null) return;
    if (_c.removeVertex(_c.selectedZone!, vertex)) HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) {
          _size = box.biggest;
          _c.aspect = _aspect;
          return GestureDetector(
            key: const ValueKey('review-canvas'),
            behavior: enabled ? HitTestBehavior.opaque : HitTestBehavior.translucent,
            onTapDown: enabled ? _onTapDown : null,
            onTapCancel: enabled ? () => _c.setEraseCandidate(null) : null,
            onTapUp: enabled ? _onTapUp : null,
            onPanStart: enabled ? _onPanStart : null,
            onPanUpdate: enabled ? _onPanUpdate : null,
            onPanEnd: enabled ? (_) => _onPanEnd() : null,
            onPanCancel: enabled
                ? () {
                    if (_recordingPan) {
                      _recordingPan = false;
                      _c.endRecording();
                    }
                    _lastErasePx = null;
                    _dragZone = _dragVertex = _dragSpot = _dragText = null;
                    _start = _current = null;
                    _preview.value = null;
                  }
                : null,
            onLongPressStart: enabled ? _onLongPressStart : null,
            child: CustomPaint(
              painter: _DrawingPainter(_c, _preview, widget.clock, showHandles: enabled),
              size: _size,
            ),
          );
        },
      ),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  _DrawingPainter(this.controller, this.preview, this.clock, {required this.showHandles})
      : super(repaint: Listenable.merge([controller, preview, if (clock != null) clock]));

  final TelestratorController controller;
  final ValueNotifier<ShapeResult?> preview;
  final ValueListenable<int>? clock;
  final bool showHandles;

  void _line(Canvas canvas, Size size, Color color, List<Offset> points, double width) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final pts = [for (final p in points) Offset(p.dx * size.width, p.dy * size.height)];
    if (pts.length == 1) {
      canvas.drawCircle(pts.single, width / 2, paint..style = PaintingStyle.fill);
      return;
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, paint);
  }

  Path _polygon(Size size, List<Offset> vertices) {
    final path = Path()..moveTo(vertices.first.dx * size.width, vertices.first.dy * size.height);
    for (final v in vertices.skip(1)) {
      path.lineTo(v.dx * size.width, v.dy * size.height);
    }
    return path..close();
  }

  void _paintZone(Canvas canvas, Size size, TelestratorZone zone, double defaultWidth, bool selected) {
    final path = _polygon(size, zone.vertices);
    canvas.drawPath(path, Paint()..color = zone.fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = zone.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = zone.width ?? defaultWidth
        ..strokeJoin = StrokeJoin.round,
    );
    if (!selected) return;
    final ring = Paint()
      ..color = zone.color.withValues(alpha: 1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final fill = Paint()..color = Colors.white;
    for (final v in zone.vertices) {
      final c = Offset(v.dx * size.width, v.dy * size.height);
      canvas.drawCircle(c, 10, fill); // 20pt dot
      canvas.drawCircle(c, 10, ring);
    }
  }

  void _paintSpot(Canvas canvas, Size size, TelestratorSpot spot, double aspect) {
    final g = SpotlightGeometry(spot.center, spot.radius, aspect);
    Offset px(Offset f) => Offset(f.dx * size.width, f.dy * size.height);
    final c = px(spot.center);
    final rx = g.radiusX * size.width;
    final ry = g.radiusY * size.height;
    final alpha = spot.color.a;
    final base = spot.color.withValues(alpha: 1);
    // Soft contact shadow under the halo.
    canvas.drawOval(
      Rect.fromCenter(center: c.translate(0, ry * 0.35), width: rx * 2.1, height: ry * 2.1),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    // Conic beam: transparent at the top edge, ~0.55 at the floor.
    final tl = px(g.topLeft), tr = px(g.topRight);
    final floor = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
    final beam = Path()
      ..moveTo(tl.dx, tl.dy)
      ..lineTo(tr.dx, tr.dy)
      ..lineTo(c.dx + rx, c.dy)
      ..arcTo(floor, 0, math.pi, false)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [base.withValues(alpha: 0), base.withValues(alpha: 0.55 * alpha)],
        ).createShader(Rect.fromLTRB(c.dx - rx, 0, c.dx + rx, math.max(c.dy, 1))),
    );
    // Halo ellipse on the floor.
    canvas.drawOval(floor, Paint()..color = base.withValues(alpha: 0.32 * alpha));
    canvas.drawOval(
      floor,
      Paint()
        ..color = base.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  /// Soft white ring around a spotlight's floor halo (selection / erase candidate).
  void _spotRing(Canvas canvas, Size size, TelestratorSpot spot, double aspect, double alpha) {
    final g = SpotlightGeometry(spot.center, spot.radius, aspect);
    final c = Offset(spot.center.dx * size.width, spot.center.dy * size.height);
    canvas.drawOval(
      Rect.fromCenter(center: c, width: g.radiusX * size.width * 2.25, height: g.radiusY * size.height * 2.25),
      Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final defaultWidth = (size.shortestSide * 0.012).clamp(3.0, 8.0).toDouble();
    final aspect = size.height <= 0 ? 16 / 9 : size.width / size.height;
    final t = math.max(0, clock?.value ?? 0);
    final offsets = controller.hasMotion ? controller.groupOffsets(t) : const <String, Offset>{};
    final showSelection =
        showHandles && (controller.following || controller.tool == TelestratorTool.arrow || controller.tool == TelestratorTool.spotlight);
    final candidate = controller.eraseCandidate;
    for (final (i, spot) in controller.spots.indexed) {
      final shift = controller.spotOffset(spot, t);
      canvas.save();
      canvas.translate(shift.dx * size.width, shift.dy * size.height);
      if (showSelection && controller.selectedSpot == i) _spotRing(canvas, size, spot, aspect, 0.7);
      if (candidate?.kind == TelestratorHitKind.spot && candidate!.index == i) _spotRing(canvas, size, spot, aspect, 0.45);
      _paintSpot(canvas, size, spot, aspect);
      canvas.restore();
    }
    final selected = showHandles && controller.tool == TelestratorTool.zone ? controller.selectedZone : null;
    final zones = controller.zones;
    for (var i = 0; i < zones.length; i++) {
      _paintZone(canvas, size, zones[i], defaultWidth, i == selected);
      if (candidate?.kind == TelestratorHitKind.zone && candidate!.index == i) {
        canvas.drawPath(
          _polygon(size, zones[i].vertices),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.42)
            ..style = PaintingStyle.stroke
            ..strokeWidth = (zones[i].width ?? defaultWidth) + 7
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    final selectedGroup = showSelection ? controller.selectedGroup : null;
    for (final (i, s) in controller.strokes.indexed) {
      final shift = s.group == null ? null : offsets[s.group];
      if (shift != null) {
        canvas.save();
        canvas.translate(shift.dx * size.width, shift.dy * size.height);
      }
      final width = s.width ?? defaultWidth;
      final highlighted = (s.group != null && s.group == selectedGroup);
      final erasing = candidate?.kind == TelestratorHitKind.stroke &&
          (s.group != null ? candidate!.group == s.group : candidate!.index == i);
      if (highlighted) _line(canvas, size, Colors.white.withValues(alpha: 0.3), s.points, width + 7);
      if (erasing) _line(canvas, size, Colors.white.withValues(alpha: 0.42), s.points, width + 9);
      _line(canvas, size, s.color, s.points, width);
      if (shift != null) canvas.restore();
    }
    final selectedText = showHandles && controller.tool == TelestratorTool.text ? controller.selectedText : null;
    for (final (i, text) in controller.texts.indexed) {
      final layout = layoutTextOverlay(text, size);
      paintTextLayout(canvas, text, layout);
      final ring = i == selectedText ? 0.9 : (candidate?.kind == TelestratorHitKind.text && candidate!.index == i ? 0.5 : 0.0);
      if (ring > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(layout.box.inflate(4), Radius.circular(layout.radius + 4)),
          Paint()
            ..color = Colors.white.withValues(alpha: ring)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    final shape = preview.value;
    if (shape != null) {
      final fill = controller.drawColor.withValues(alpha: controller.opacity * 0.5);
      final width = controller.width;
      for (final l in shape.fill) {
        _line(canvas, size, fill, l, width);
      }
      for (final l in shape.outline) {
        _line(canvas, size, controller.drawColor.withValues(alpha: controller.opacity * 0.8), l, width);
      }
    }
  }

  // Repaints are driven by the controller and the preview notifier; only a swap of either matters.
  @override
  bool shouldRepaint(_DrawingPainter old) =>
      old.controller != controller || old.preview != preview || old.clock != clock || old.showHandles != showHandles;
}
