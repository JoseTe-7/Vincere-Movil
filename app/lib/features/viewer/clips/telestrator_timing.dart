import 'clip_analysis.dart';

/// Temporal telestrator model: every drawing layer is either a `freeze` (the picture stops on a
/// frame while the annotation is shown) or a `window` (the annotation is visible over a source-time
/// range while the video keeps playing). Pure Dart: no `dart:ui`, Drift or Riverpod, so it can be
/// shared by the editor preview, the sidecar store, the export payload and the unit tests.
///
/// All times are milliseconds of the **source** video; trim, speed and freezes are applied later.
/// See `docs/ESPECIFICACION_TELESTRATOR_TEMPORAL.md`.

const int telestratorFreezeDefaultMs = 2000;
const int telestratorFreezeMinMs = 1000;
const int telestratorFreezeMaxMs = 5000;
const int telestratorWindowDefaultMs = 2500;
const int telestratorWindowMinMs = 500;
const int telestratorWindowMaxMs = 30000;

/// Selector options of the editor («Congelar imagen» 2 / 3 / 4 s).
const List<int> telestratorFreezeOptionsMs = [2000, 3000, 4000];

/// Hard limit of layers per clip and the total hold time that triggers a warning in the editor.
const int telestratorMaxLayers = 30;
const int telestratorHoldWarningMs = 20000;

enum TelestratorTimingMode { freeze, window }

/// What a layer draws. One layer holds exactly one element (an arrow, a zone, a spotlight, a text
/// or a set of free strokes); see [partitionStrokes].
enum OverlayLayerKind { spot, arrow, zone, text, stroke }

OverlayLayerKind? _kindFromName(Object? raw) {
  for (final k in OverlayLayerKind.values) {
    if (k.name == raw) return k;
  }
  return null;
}

/// Visual summary of a layer (for the timeline bar). Derived from the first stroke when absent.
class OverlayStyle {
  const OverlayStyle({this.color, this.width, this.opacity});

  final int? color;
  final double? width;
  final double? opacity;

  Map<String, Object> toJson() => {'color': ?color, 'width': ?width, 'opacity': ?opacity};

  static OverlayStyle? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final c = raw['color'], w = raw['width'], o = raw['opacity'];
    return OverlayStyle(
      color: c is num && c.isFinite ? c.toInt() : null,
      width: w is num && w.isFinite ? w.toDouble() : null,
      opacity: o is num && o.isFinite ? o.toDouble().clamp(0.0, 1.0).toDouble() : null,
    );
  }

  static OverlayStyle? fromStrokes(List<Map<String, Object?>> strokes) {
    for (final s in strokes) {
      if (s['child'] == true) continue;
      final c = s['color'], w = s['width'], o = s['opacity'];
      if (c is! num) continue;
      return OverlayStyle(
        color: c.toInt(),
        width: w is num ? w.toDouble() : null,
        opacity: o is num ? o.toDouble() : null,
      );
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is OverlayStyle && other.color == color && other.width == width && other.opacity == opacity;

  @override
  int get hashCode => Object.hash(color, width, opacity);
}

int _clampInt(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);

int? _readInt(Object? value) => value is num && value.isFinite ? value.toInt() : null;

/// Look of a text layer: a rounded plate behind the text (`pill`) or bare text with a soft shadow.
enum TextOverlayStyle { pill, clean }

const double textOverlayMinSize = 0.03;
const double textOverlayMaxSize = 0.2;
const double textOverlayDefaultSize = 0.07;

/// A text over the picture. Position and size are fractions of the frame (centre of the box, and
/// font size as a fraction of the frame HEIGHT), so it keeps its place at any resolution. Stored in
/// a layer as one stroke `{color, points: [[x, y]], opacity, shape: {type: 'text', ...}}`: the
/// polyline part is only a placeholder so version-1 readers see a harmless one-point stroke.
class TextOverlay {
  const TextOverlay({
    required this.text,
    required this.x,
    required this.y,
    this.size = textOverlayDefaultSize,
    this.color = 0xFFFFFFFF,
    this.style = TextOverlayStyle.pill,
    this.bg = 0xFF000000,
    this.bgOpacity = 0.6,
    this.align = 'center',
  });

  final String text;
  final double x;
  final double y;
  final double size;

  /// ARGB of the text.
  final int color;
  final TextOverlayStyle style;

  /// ARGB of the plate (only used by `pill`; its transparency is [bgOpacity]).
  final int bg;
  final double bgOpacity;

  /// `left` | `center` | `right`.
  final String align;

  TextOverlay copyWith({
    String? text,
    double? x,
    double? y,
    double? size,
    int? color,
    TextOverlayStyle? style,
    int? bg,
    double? bgOpacity,
    String? align,
  }) => TextOverlay(
        text: text ?? this.text,
        x: x ?? this.x,
        y: y ?? this.y,
        size: size ?? this.size,
        color: color ?? this.color,
        style: style ?? this.style,
        bg: bg ?? this.bg,
        bgOpacity: bgOpacity ?? this.bgOpacity,
        align: align ?? this.align,
      );

  Map<String, Object> toShape() => {
        'type': 'text',
        'text': text,
        'x': x,
        'y': y,
        'size': size,
        'color': color,
        'style': style.name,
        'bg': bg,
        'bgOpacity': bgOpacity,
        'align': align,
      };

  /// The stroke entry that carries this text inside a layer.
  Map<String, Object> toStroke() => {
        'color': color,
        'points': [
          [x, y],
        ],
        'opacity': 1.0,
        'shape': toShape(),
      };

  /// Tolerant reader of a `shape: {type: 'text'}` map: missing optional fields take their defaults
  /// and numbers are clamped. Null when it holds no (non-blank) text.
  static TextOverlay? fromShape(Object? raw, {int? fallbackColor}) {
    if (raw is! Map || raw['type'] != 'text') return null;
    final text = raw['text'];
    if (text is! String || text.trim().isEmpty) return null;
    double unit(Object? v, double d) => v is num && v.isFinite ? v.toDouble().clamp(0.0, 1.0).toDouble() : d;
    final color = raw['color'];
    final bg = raw['bg'];
    final size = raw['size'];
    final align = raw['align'];
    return TextOverlay(
      text: text,
      x: unit(raw['x'], 0.5),
      y: unit(raw['y'], 0.5),
      size: size is num && size.isFinite
          ? size.toDouble().clamp(textOverlayMinSize, textOverlayMaxSize).toDouble()
          : textOverlayDefaultSize,
      color: color is num ? color.toInt() : (fallbackColor ?? 0xFFFFFFFF),
      style: raw['style'] == 'clean' ? TextOverlayStyle.clean : TextOverlayStyle.pill,
      bg: bg is num ? bg.toInt() : 0xFF000000,
      bgOpacity: unit(raw['bgOpacity'], 0.6),
      align: align == 'left' || align == 'right' ? align as String : 'center',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TextOverlay &&
      other.text == text &&
      other.x == x &&
      other.y == y &&
      other.size == size &&
      other.color == color &&
      other.style == style &&
      other.bg == bg &&
      other.bgOpacity == bgOpacity &&
      other.align == align;

  @override
  int get hashCode => Object.hash(text, x, y, size, color, style, bg, bgOpacity, align);
}

bool _isTextStroke(Map<String, Object?> stroke) {
  final shape = stroke['shape'];
  return shape is Map && shape['type'] == 'text';
}

/// Texts held by [strokes] (a layer's geometry), in order.
List<TextOverlay> textOverlaysOf(Iterable<Map<String, Object?>> strokes) => [
      for (final s in strokes)
        if (_isTextStroke(s))
          if (TextOverlay.fromShape(s['shape'], fallbackColor: s['color'] is num ? (s['color'] as num).toInt() : null)
              case final t?)
            t,
    ];

/// Layers that carry at least one text (they need the bitmap export).
List<TelestratorElement> textLayersOf(Iterable<TelestratorElement> layers) => [
      for (final l in layers)
        if (l.strokes.any(_isTextStroke)) l,
    ];

/// When a layer is shown. `freeze`: [startMs] is the frame displayed and [freezeMs] the hold
/// (null = "use the global setting"). `window`: visible for `startMs <= t < endMs`.
class TelestratorTiming {
  const TelestratorTiming.freeze({required this.startMs, this.freezeMs})
      : mode = TelestratorTimingMode.freeze,
        endMs = null;

  const TelestratorTiming.window({required this.startMs, required int this.endMs})
      : mode = TelestratorTimingMode.window,
        freezeMs = null;

  final TelestratorTimingMode mode;
  final int startMs;
  final int? freezeMs;

  /// Exclusive end of a window; always null for a freeze.
  final int? endMs;

  bool get isFreeze => mode == TelestratorTimingMode.freeze;
  bool get isWindow => mode == TelestratorTimingMode.window;

  /// Window length in ms (0 for a freeze).
  int get windowMs => isWindow ? endMs! - startMs : 0;

  /// Hold of a freeze, falling back to [fallbackMs] when the layer predates per-layer holds.
  int holdMs(int fallbackMs) => _clampInt(freezeMs ?? fallbackMs, telestratorFreezeMinMs, telestratorFreezeMaxMs);

  TelestratorTiming moveTo(int newStartMs) => isFreeze
      ? TelestratorTiming.freeze(startMs: newStartMs, freezeMs: freezeMs)
      : TelestratorTiming.window(startMs: newStartMs, endMs: newStartMs + windowMs);

  Map<String, Object> toJson() => {
        'mode': mode.name,
        'startMs': startMs,
        'freezeMs': ?freezeMs,
        'endMs': ?endMs,
      };

  @override
  bool operator ==(Object other) =>
      other is TelestratorTiming &&
      other.mode == mode &&
      other.startMs == startMs &&
      other.freezeMs == freezeMs &&
      other.endMs == endMs;

  @override
  int get hashCode => Object.hash(mode, startMs, freezeMs, endMs);

  /// Sanitising reader of a `timing` object; unknown modes read as `freeze`, `freezeMs` is clamped
  /// to 1000..5000 and an invalid window falls back to 2500 ms.
  static TelestratorTiming sanitize(Map raw, {required int fallbackStartMs}) {
    final start = _readInt(raw['startMs']);
    final startMs = start != null && start >= 0 ? start : fallbackStartMs;
    if (raw['mode'] == 'window') {
      final end = _readInt(raw['endMs']);
      return TelestratorTiming.window(
        startMs: startMs,
        endMs: end != null && end > startMs ? end : startMs + telestratorWindowDefaultMs,
      );
    }
    final hold = _readInt(raw['freezeMs']);
    return TelestratorTiming.freeze(
      startMs: startMs,
      freezeMs: hold == null ? null : _clampInt(hold, telestratorFreezeMinMs, telestratorFreezeMaxMs),
    );
  }
}

/// One layer of the telestrator: a snapshot of strokes (sidecar `drawings[]` entry) plus its timing.
/// [strokes] stay as plain JSON maps (the editor controller owns their rich representation).
class TelestratorElement {
  const TelestratorElement({
    required this.id,
    required this.atMs,
    required this.strokes,
    required this.timing,
    this.endMs,
    this.origin = 'authored',
    OverlayLayerKind? kind,
    this.z = 0,
    this.style,
  }) : declaredKind = kind;

  final String id;

  /// Kind written by the layer model (`kind` in the sidecar); null for entries that predate it.
  /// A declared kind makes the layer independent: it is never fused with another one.
  final OverlayLayerKind? declaredKind;

  /// Painting order (higher on top) among the layers of a clip.
  final int z;

  /// Explicit style summary; see [effectiveStyle].
  final OverlayStyle? style;

  /// Declared kind, or the one inferred from the strokes.
  OverlayLayerKind get kind => declaredKind ?? inferLayerKind(strokes);

  /// True for layers of the independent-layer model (one layer = one element).
  bool get independent => declaredKind != null;

  OverlayStyle? get effectiveStyle => style ?? OverlayStyle.fromStrokes(strokes);

  int get startMs => timing.startMs;

  /// Exclusive end of the visible range of a window; null for a freeze.
  int? get windowEndMs => timing.endMs;

  /// Geometry of the layer (normalised 0..1 strokes; text as `shape: {type: 'text', ...}`).
  List<Map<String, Object?>> get geometry => strokes;

  /// Always equal to `timing.startMs` (kept for readers that only know the legacy field).
  final int atMs;

  /// Legacy frame-interval end of a freeze; never the end of a window (that is `timing.endMs`).
  final int? endMs;
  final List<Map<String, Object?>> strokes;
  final TelestratorTiming timing;
  final String origin;

  bool get isFreeze => timing.isFreeze;
  bool get isWindow => timing.isWindow;

  /// Longest motion track (ms of the element's own clock) among its strokes; 0 when static.
  int get trackDurationMs => strokesTrackDurationMs(strokes);

  TelestratorElement copyWith({
    String? id,
    List<Map<String, Object?>>? strokes,
    TelestratorTiming? timing,
    int? endMs,
    String? origin,
    OverlayLayerKind? kind,
    int? z,
    OverlayStyle? style,
  }) {
    final newTiming = timing ?? this.timing;
    return TelestratorElement(
      id: id ?? this.id,
      atMs: newTiming.startMs,
      strokes: strokes ?? this.strokes,
      timing: newTiming,
      // A window never carries the legacy frame-interval end.
      endMs: newTiming.isWindow ? null : (endMs ?? this.endMs),
      origin: origin ?? this.origin,
      kind: kind ?? declaredKind,
      z: z ?? this.z,
      style: style ?? this.style,
    );
  }

  /// Sidecar entry. The layer-model fields (`kind`, `z`, `style`) are additive and only written
  /// for independent layers, so version-1 readers (and legacy entries) are unaffected.
  Map<String, Object> toJson() => {
        'id': id,
        'atMs': atMs,
        'endMs': ?endMs,
        'strokes': strokes,
        'timing': timing.toJson(),
        'origin': origin,
        if (declaredKind != null) ...{
          'kind': declaredKind!.name,
          'z': z,
          if (effectiveStyle != null) 'style': effectiveStyle!.toJson(),
        },
      };

  /// This layer with its kind made explicit (so it becomes independent).
  TelestratorElement declared() => declaredKind != null ? this : copyWith(kind: kind);

  /// Partitions a legacy entry that mixes several elements into one layer per element, in memory.
  /// The first part keeps the id; the others get `<id>#<n>`. Single-element entries come back
  /// unchanged (not declared), so reading never rewrites anything by itself.
  List<TelestratorElement> splitByKind() {
    if (declaredKind != null) return [this];
    final parts = partitionStrokes(strokes);
    if (parts.length <= 1) return [this];
    return [
      for (final (i, part) in parts.indexed)
        TelestratorElement(
          id: i == 0 ? id : '$id#$i',
          atMs: atMs,
          strokes: part.strokes,
          timing: timing,
          endMs: endMs,
          origin: origin,
          kind: part.kind,
          z: z + i,
        ),
    ];
  }

  /// Reads (and migrates) a sidecar entry. Returns null when it holds no usable stroke.
  /// [index] only feeds the deterministic id given to entries written before ids existed.
  static TelestratorElement? fromJson(Object? raw, {int index = 0}) {
    if (raw is! Map) return null;
    final rawStrokes = raw['strokes'];
    if (rawStrokes is! List) return null;
    final strokes = <Map<String, Object?>>[
      for (final s in rawStrokes)
        if (s is Map && s['points'] is List) {for (final e in s.entries) e.key.toString(): e.value},
    ];
    if (strokes.isEmpty) return null;

    final at = _readInt(raw['atMs']);
    final atMs = at != null && at >= 0 ? at : 0;
    final legacyEnd = _readInt(raw['endMs']);
    final rawTiming = raw['timing'];
    final hasId = raw['id'] is String && (raw['id'] as String).isNotEmpty;
    final id = hasId ? raw['id'] as String : 'legacy-$atMs-$index';

    TelestratorTiming timing;
    var origin = raw['origin'] == 'migrated' ? 'migrated' : 'authored';
    if (rawTiming is Map) {
      timing = TelestratorTiming.sanitize(rawTiming, fallbackStartMs: atMs);
    } else {
      origin = 'migrated';
      final track = strokesTrackDurationMs(strokes);
      timing = strokesHaveTrack(strokes)
          ? TelestratorTiming.window(
              startMs: atMs,
              endMs: atMs + (track > telestratorWindowDefaultMs ? track : telestratorWindowDefaultMs),
            )
          : TelestratorTiming.freeze(startMs: atMs);
    }
    final kind = _kindFromName(raw['kind']);
    final z = _readInt(raw['z']);
    return TelestratorElement(
      id: id,
      atMs: timing.startMs,
      strokes: strokes,
      timing: timing,
      endMs: timing.isWindow ? null : (legacyEnd != null && legacyEnd > timing.startMs ? legacyEnd : null),
      origin: origin,
      kind: kind,
      z: z ?? 0,
      style: kind == null ? null : OverlayStyle.fromJson(raw['style']),
    );
  }
}

/// The layer model of the telestrator (one layer = one element). Evolution of [TelestratorElement].
typedef OverlayLayer = TelestratorElement;

/// Kind of a set of strokes: spotlight, zone, text, arrow (styled stroke) or plain strokes.
OverlayLayerKind inferLayerKind(List<Map<String, Object?>> strokes) {
  OverlayLayerKind? found;
  for (final s in strokes) {
    final shape = s['shape'];
    final type = shape is Map ? shape['type'] : null;
    if (type == 'spot') return OverlayLayerKind.spot;
    if (type == 'zone') {
      found = OverlayLayerKind.zone;
    } else if (type == 'text') {
      found ??= OverlayLayerKind.text;
    } else if (s['style'] is String && found == null) {
      found = OverlayLayerKind.arrow;
    }
  }
  return found ?? OverlayLayerKind.stroke;
}

/// Splits the strokes of a drawing into elements, in order of first appearance. Strokes sharing a
/// `group` (an arrow, a spotlight, any shape) are one element; a zone master takes its `child`
/// hatching; a text is its own element; ungrouped free strokes form one `stroke` element.
List<({OverlayLayerKind kind, List<Map<String, Object?>> strokes})> partitionStrokes(
  List<Map<String, Object?>> strokes,
) {
  final buckets = <List<Map<String, Object?>>>[];
  final byGroup = <String, List<Map<String, Object?>>>{};
  List<Map<String, Object?>>? lastZone;
  List<Map<String, Object?>>? freehand;
  for (final s in strokes) {
    final shape = s['shape'];
    final type = shape is Map ? shape['type'] : null;
    final group = s['group'];
    if (group is String) {
      final bucket = byGroup.putIfAbsent(group, () {
        final b = <Map<String, Object?>>[];
        buckets.add(b);
        return b;
      });
      bucket.add(s);
    } else if (type == 'zone' || type == 'text') {
      final b = [s];
      buckets.add(b);
      lastZone = type == 'zone' ? b : null;
    } else if (s['child'] == true && lastZone != null) {
      lastZone.add(s);
    } else {
      if (freehand == null) {
        freehand = <Map<String, Object?>>[];
        buckets.add(freehand);
      }
      freehand.add(s);
    }
  }
  return [for (final b in buckets) (kind: inferLayerKind(b), strokes: b)];
}

/// Reads sidecar `drawings[]` entries into the layer model: migrates legacy entries, fuses legacy
/// same-frame freezes, splits legacy multi-element entries by kind (in memory) and gives every
/// legacy layer a `z` (by start order). Independent layers are neither fused nor split.
/// Nothing is rewritten: the file only changes when the user edits.
List<TelestratorElement> readLayers(Iterable<Object?> raw) {
  final elements = <TelestratorElement>[];
  var i = 0;
  for (final entry in raw) {
    final e = TelestratorElement.fromJson(entry, index: i++);
    if (e != null) elements.add(e);
  }
  final merged = mergeSameFrameFreezes(elements);
  final out = <TelestratorElement>[];
  var nextLegacyZ = 0;
  for (final e in merged) {
    if (e.independent) {
      out.add(e);
      continue;
    }
    for (final part in e.splitByKind()) {
      out.add(part.copyWith(z: nextLegacyZ++, kind: part.kind));
    }
  }
  return out;
}

/// Layers ordered bottom to top (stable for equal `z`).
List<TelestratorElement> layersByZ(Iterable<TelestratorElement> layers) {
  final indexed = layers.toList().indexed.toList()
    ..sort((a, b) {
      final c = a.$2.z.compareTo(b.$2.z);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexed) e.$2];
}

/// Next free `z` (on top of every existing layer).
int nextLayerZ(Iterable<TelestratorElement> layers) =>
    layers.isEmpty ? 0 : layers.map((l) => l.z).reduce((a, b) => a > b ? a : b) + 1;

/// Moves [id] [delta] positions in the stacking order (positive = up) and renumbers `z` densely.
/// The returned list keeps the order of [layers].
List<TelestratorElement> moveLayerZ(List<TelestratorElement> layers, String id, int delta) {
  final ordered = layersByZ(layers);
  final from = ordered.indexWhere((l) => l.id == id);
  if (from < 0) return layers;
  final to = (from + delta).clamp(0, ordered.length - 1);
  final moved = ordered.removeAt(from);
  ordered.insert(to, moved);
  final byId = {for (final (i, l) in ordered.indexed) l.id: l.copyWith(z: i)};
  return [for (final l in layers) byId[l.id]!];
}

/// Strokes of [layer] stamped with `layerId`, `z` and `kind` (what the native exporters sort by).
List<Map<String, Object?>> _stamped(TelestratorElement layer) => [
      for (final s in layer.strokes)
        if (!_isTextStroke(s))
          {...s, 'layerId': layer.id, 'z': layer.z, 'kind': layer.kind.name},
    ];

/// Layers as the JSON maps of the overlay export route (gallery / share, `drawings` argument):
/// every stroke carries `layerId`/`z`/`kind`; independent `freeze` layers of the same frame become
/// one pause (the native route makes one still per drawing) with strokes ordered by `z`; windows
/// stay separate. A freeze with its own hold adds `holdMs`.
List<Map<String, Object?>> overlayDrawingsJson(Iterable<TelestratorElement> layers) {
  final out = <Map<String, Object?>>[];
  final frames = <TelestratorElement>[];
  for (final l in layersByZ(layers)) {
    // Texts travel as bitmaps (see telestratorExportBitmaps), never as polylines.
    if (l.strokes.every(_isTextStroke)) continue;
    if (l.isFreeze) {
      final i = frames.indexWhere((m) => telestratorSameFrame(m, l));
      if (i < 0) {
        frames.add(l.copyWith(strokes: _stamped(l)));
      } else {
        final base = frames[i];
        final holds = [base.timing.freezeMs, l.timing.freezeMs].whereType<int>();
        frames[i] = TelestratorElement(
          id: base.id,
          atMs: base.atMs,
          strokes: [...base.strokes, ..._stamped(l)],
          timing: TelestratorTiming.freeze(
            startMs: base.timing.startMs,
            freezeMs: holds.isEmpty ? null : holds.reduce((a, b) => a > b ? a : b),
          ),
          endMs: [base.endMs, l.endMs].whereType<int>().fold<int?>(null, (a, b) => a == null || b > a ? b : a),
          origin: base.origin,
          kind: base.declaredKind,
          z: base.z,
        );
      }
    } else {
      out.add(_json(l.copyWith(strokes: _stamped(l))));
    }
  }
  for (final f in frames) {
    out.add(_json(f));
  }
  out.sort((a, b) => (a['atMs'] as int).compareTo(b['atMs'] as int));
  return out;
}

Map<String, Object?> _json(TelestratorElement e) => {
      ...e.toJson(),
      if (e.isFreeze && e.timing.freezeMs != null) 'holdMs': e.timing.freezeMs!,
    };

/// The `strokes` payload of `trimAnnotate` on the trimmed-clip axis: one entry per stroke of every
/// layer that is visible inside `[trimStartMs, trimEndMs]` (see [telestratorExportVisibility]),
/// ordered bottom to top by `z`, each carrying `layerId`, `z`, `kind` and `visibility`.
List<Map<String, Object>> telestratorExportStrokes(
  Iterable<TelestratorElement> layers, {
  required int trimStartMs,
  required int trimEndMs,
}) {
  // Text strokes (`shape.type == 'text'`) are skipped here: they are exported as `bitmaps`
  // (rasterised in Dart, see telestratorExportBitmaps).
  final out = <Map<String, Object>>[];
  for (final layer in layersByZ(layers)) {
    final visibility = telestratorExportVisibility(layer.timing, trimStartMs: trimStartMs, trimEndMs: trimEndMs);
    if (visibility == null) continue;
    // Only windows move; a freeze is shown at the position it was drawn (its anchor).
    final movingGroups = <String>{
      if (layer.isWindow)
        for (final stroke in layer.strokes)
          if (stroke['group'] is String && stroke['track'] != null) stroke['group'] as String,
    };
    // Layer start on the trimmed clip's timeline (the native overlay clock origin).
    final entryStartMs = layer.timing.startMs - trimStartMs;
    for (final stroke in layer.strokes) {
      if (_isTextStroke(stroke)) continue;
      final moving = stroke['group'] is String && movingGroups.contains(stroke['group']);
      out.add(<String, Object>{
        'color': stroke['color'] as int,
        'points': [
          for (final point in stroke['points'] as List) List<double>.from(point as List),
        ],
        if (moving) ...{
          // Groups are namespaced by layer so two layers never share a motion.
          'group': '${layer.id}:${stroke['group']}',
          'startMs': entryStartMs,
          if (stroke['role'] is String) 'role': stroke['role'] as String,
          if (stroke['anchor'] is List) 'anchor': List<double>.from(stroke['anchor'] as List),
          if (stroke['track'] is List)
            'track': [for (final key in stroke['track'] as List) List<num>.from(key as List)],
        },
        if (stroke['width'] is num) 'width': (stroke['width'] as num).toDouble(),
        if (stroke['opacity'] is num) 'opacity': (stroke['opacity'] as num).toDouble(),
        'layerId': layer.id,
        'z': layer.z,
        'kind': layer.kind.name,
        'visibility': visibility,
      });
    }
  }
  return out;
}

/// Layers whose range lies entirely outside the trim (they are not exported).
List<TelestratorElement> layersOutsideTrim(
  Iterable<TelestratorElement> layers, {
  required int trimStartMs,
  required int trimEndMs,
}) => [
      for (final l in layers)
        if (telestratorExportVisibility(l.timing, trimStartMs: trimStartMs, trimEndMs: trimEndMs) == null) l,
    ];

bool strokesHaveTrack(List<Map<String, Object?>> strokes) =>
    strokes.any((s) => s['track'] is List && (s['track'] as List).isNotEmpty);

/// Largest `t` among the keys of every stroke's `track` (`[[t, x, y], ...]`).
int strokesTrackDurationMs(List<Map<String, Object?>> strokes) {
  var longest = 0;
  for (final s in strokes) {
    final track = s['track'];
    if (track is! List) continue;
    for (final key in track) {
      if (key is List && key.isNotEmpty && key.first is num) {
        final t = (key.first as num).round();
        if (t > longest) longest = t;
      }
    }
  }
  return longest;
}

/// Same frame test of the sidecar: timestamps 1 ms apart, or overlapping frame intervals.
bool telestratorSameFrame(TelestratorElement a, TelestratorElement b) {
  if ((a.atMs - b.atMs).abs() <= 1) return true;
  final ae = a.endMs, be = b.endMs;
  return ae != null && be != null && b.atMs < ae && a.atMs < be;
}

/// Orders by start time and merges only legacy (non-independent) `freeze` layers of the same frame
/// (strokes concatenated, the longer hold wins). Windows and independent layers are never merged.
/// The first layer keeps its id.
List<TelestratorElement> mergeSameFrameFreezes(Iterable<TelestratorElement> input) {
  final ordered = input.toList()..sort((a, b) => a.atMs.compareTo(b.atMs));
  final merged = <TelestratorElement>[];
  for (final element in ordered) {
    final i = element.isFreeze && !element.independent
        ? merged.indexWhere((m) => m.isFreeze && !m.independent && telestratorSameFrame(m, element))
        : -1;
    if (i < 0) {
      merged.add(element);
      continue;
    }
    final base = merged[i];
    final holds = [base.timing.freezeMs, element.timing.freezeMs].whereType<int>();
    final end = [base.endMs, element.endMs].whereType<int>();
    merged[i] = TelestratorElement(
      id: base.id,
      atMs: base.atMs,
      strokes: [...base.strokes, ...element.strokes],
      timing: TelestratorTiming.freeze(
        startMs: base.timing.startMs,
        freezeMs: holds.isEmpty ? null : holds.reduce((a, b) => a > b ? a : b),
      ),
      endMs: end.isEmpty ? null : end.reduce((a, b) => a > b ? a : b),
      origin: base.origin,
    );
  }
  return merged;
}

/// THE visibility rule shared (as a port) by the editor preview, the Android exporter and the iOS
/// exporter. [positionMs] is the current source time; [holdFrameMs] is the frame on screen while a
/// hold (freeze) is in progress, else null.
///
/// - `window`: visible when `start <= t < end`; during a hold, `t` is the held frame.
/// - `freeze`: visible only during the hold of its own frame.
///
/// [toleranceMs] widens the frame match for a paused preview, where the player rarely lands on
/// the exact millisecond.
bool telestratorVisible(
  TelestratorTiming timing, {
  required int positionMs,
  int? holdFrameMs,
  int toleranceMs = 0,
}) {
  final t = holdFrameMs ?? positionMs;
  if (timing.isFreeze) {
    return holdFrameMs != null && (holdFrameMs - timing.startMs).abs() <= toleranceMs;
  }
  return t + toleranceMs >= timing.startMs && t < timing.endMs!;
}

/// Per-stroke `visibility` of the `trimAnnotate` payload on the trimmed-clip axis `R = S - T0`,
/// or null when the layer is not exported (outside the trim, or a window under one frame).
Map<String, Object>? telestratorExportVisibility(
  TelestratorTiming timing, {
  required int trimStartMs,
  required int trimEndMs,
  int minWindowMs = 33,
}) {
  if (timing.isFreeze) {
    if (timing.startMs < trimStartMs || timing.startMs > trimEndMs) return null;
    return {'kind': 'freeze', 'atMs': timing.startMs - trimStartMs};
  }
  final start = timing.startMs < trimStartMs ? trimStartMs : timing.startMs;
  final end = timing.endMs! > trimEndMs ? trimEndMs : timing.endMs!;
  if (end - start < minWindowMs) return null;
  return {'kind': 'window', 'startMs': start - trimStartMs, 'endMs': end - trimStartMs};
}

/// Unifies manual [FreezePoint]s (already on the R axis) and the freezes of `freeze` layers into
/// one list. Freezes landing on the same frame become one hold with the maximum duration.
/// Freezes outside `[0, L]` are dropped; holds are clamped to 1000..5000 ms.
List<FreezePoint> planFreezePoints({
  required List<FreezePoint> manual,
  required Iterable<TelestratorElement> elements,
  required int trimStartMs,
  required int trimEndMs,
  int defaultHoldMs = telestratorFreezeDefaultMs,
}) {
  final length = trimEndMs - trimStartMs;
  final byAt = <int, int>{};
  void add(int at, int hold) {
    if (at < 0 || at > length) return;
    final h = _clampInt(hold, telestratorFreezeMinMs, telestratorFreezeMaxMs);
    final current = byAt[at];
    if (current == null || h > current) byAt[at] = h;
  }

  for (final f in manual) {
    add(f.atMs, f.holdMs);
  }
  for (final e in elements) {
    if (!e.isFreeze) continue;
    add(e.timing.startMs - trimStartMs, e.timing.holdMs(defaultHoldMs));
  }
  final keys = byAt.keys.toList()..sort();
  return [for (final at in keys) FreezePoint(atMs: at, holdMs: byAt[at]!)];
}

/// Output length: sum of every Play piece divided by its rate, plus every hold (holds are never
/// scaled by speed).
int plannedOutputDurationMs({
  required int lengthMs,
  required List<SpeedSegment> segments,
  required List<FreezePoint> freezes,
}) {
  final cuts = <int>{0, lengthMs};
  for (final s in segments) {
    cuts..add(_clampInt(s.startMs, 0, lengthMs))..add(_clampInt(s.endMs, 0, lengthMs));
  }
  final bounds = cuts.toList()..sort();
  var total = 0.0;
  for (var i = 0; i < bounds.length - 1; i++) {
    final a = bounds[i], b = bounds[i + 1];
    var rate = 1.0;
    for (final s in segments) {
      if (s.startMs <= a && b <= s.endMs && s.rate > 0) rate = s.rate;
    }
    total += (b - a) / rate;
  }
  for (final f in freezes) {
    total += f.holdMs;
  }
  return total.round();
}

/// Inserts [element], replacing the layer with the same id, then merges same-frame freezes.
List<TelestratorElement> upsertElement(List<TelestratorElement> layers, TelestratorElement element) =>
    mergeSameFrameFreezes([
      for (final l in layers)
        if (l.id != element.id) l,
      element,
    ]);

List<TelestratorElement> removeElementById(List<TelestratorElement> layers, String id) =>
    [for (final l in layers) if (l.id != id) l];
