import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'telestrator_shapes.dart';

/// One freehand line. Points are fractions of the video's width and height, so a stroke stays on
/// the same spot of the picture when the screen rotates or the layout changes.
@immutable
class TelestratorStroke {
  TelestratorStroke(this.color, List<Offset> points)
      : points = List<Offset>.unmodifiable(points);

  final Color color;
  final List<Offset> points;

  TelestratorStroke withPoint(Offset point) =>
      TelestratorStroke(color, [...points, point]);
}

/// Drawing controller for one paused frame. ReviewPage persists completed strokes beside the
/// source clip; the export pipeline can then insert the marked frame as a timed freeze.
class TelestratorController extends ChangeNotifier {
  /// Readable on grass, courts and dark kit.
  static const colors = [Color(0xFFE53935), Color(0xFFFFEB3B), Colors.white, Color(0xFF2196F3), Colors.black];

  final List<TelestratorStroke> _strokes = [];

  /// How many strokes each undo step owns (a pen line is 1; an arrow or a court is several).
  final List<int> _groups = [];
  Color _color = colors.first;

  TelestratorTool _tool = TelestratorTool.pen;
  ShapeOptions _options = const ShapeOptions();

  TelestratorTool get tool => _tool;
  ShapeOptions get options => _options;

  set tool(TelestratorTool value) {
    _tool = value;
    notifyListeners();
  }

  void setOptions({int? curveSign, double? metersAcross, CourtKind? court}) {
    _options = ShapeOptions(
      curveSign: curveSign ?? _options.curveSign,
      metersAcross: (metersAcross ?? _options.metersAcross).clamp(8.0, 45.0).toDouble(),
      court: court ?? _options.court,
    );
    notifyListeners();
  }

  /// Adds a finished shape (outline in the colour, hatching see-through) as one undo step.
  void addShape(ShapeResult shape) {
    if (shape.isEmpty) return;
    final fillColor = _color.withValues(alpha: 0.5);
    for (final line in shape.fill) {
      _strokes.add(TelestratorStroke(fillColor, line));
    }
    for (final line in shape.outline) {
      _strokes.add(TelestratorStroke(_color, line));
    }
    _groups.add(shape.fill.length + shape.outline.length);
    notifyListeners();
  }

  List<TelestratorStroke> get strokes => List.unmodifiable(_strokes);
  bool get isEmpty => _strokes.isEmpty;
  Color get color => _color;

  /// JSON-safe snapshot used by the clip drawing sidecar and native export pipeline.
  List<Map<String, Object>> toJson() => [
        for (final stroke in _strokes)
          <String, Object>{
            'color': stroke.color.toARGB32(),
            'points': [for (final point in stroke.points) <double>[point.dx, point.dy]],
          },
      ];

  /// Replaces the current strokes with a previously saved drawing snapshot.
  /// Invalid points are ignored so a damaged legacy sidecar cannot break clip review.
  void replaceFromJson(List<Map<String, dynamic>> rawStrokes) {
    _strokes.clear();
    _groups.clear();
    for (final raw in rawStrokes) {
      final colorValue = raw['color'];
      if (colorValue is! num) continue;
      final rawPoints = raw['points'];
      if (rawPoints is! List) continue;
      final points = <Offset>[];
      for (final value in rawPoints) {
        if (value is! List || value.length < 2 || value[0] is! num || value[1] is! num) continue;
        points.add(Offset(
          (value[0] as num).toDouble().clamp(0.0, 1.0).toDouble(),
          (value[1] as num).toDouble().clamp(0.0, 1.0).toDouble(),
        ));
      }
      if (points.isNotEmpty) {
        final strokeColor = Color(colorValue.toInt());
        _strokes.add(TelestratorStroke(strokeColor, points));
        _groups.add(1);
      }
    }
    if (_strokes.isNotEmpty) _color = _strokes.last.color;
    notifyListeners();
  }

  set color(Color c) {
    _color = c;
    notifyListeners();
  }

  void begin(Offset point) {
    _strokes.add(TelestratorStroke(_color, [point]));
    _groups.add(1);
    notifyListeners();
  }

  void extend(Offset point) {
    if (_strokes.isEmpty) return;
    // Stroke points are immutable snapshots. Never mutate a list that may have originated
    // from Riverpod/state restoration or a previously published drawing snapshot.
    _strokes[_strokes.length - 1] = _strokes.last.withPoint(point);
    notifyListeners();
  }

  void undo() {
    if (_strokes.isEmpty) return;
    final n = _groups.isEmpty ? 1 : _groups.removeLast();
    for (var i = 0; i < n && _strokes.isNotEmpty; i++) {
      _strokes.removeLast();
    }
    notifyListeners();
  }

  void clear() {
    if (_strokes.isEmpty) return;
    _strokes.clear();
    _groups.clear();
    notifyListeners();
  }
}

/// Draws [controller]'s strokes over the video and, when [enabled], adds new ones with a finger:
/// freehand with the pen, or a shape dragged from its start to its end with the other tools.
/// Sized to the video itself (inside its AspectRatio).
class TelestratorCanvas extends StatefulWidget {
  const TelestratorCanvas({super.key, required this.controller, required this.enabled});

  final TelestratorController controller;
  final bool enabled;

  @override
  State<TelestratorCanvas> createState() => _TelestratorCanvasState();
}

class _TelestratorCanvasState extends State<TelestratorCanvas> {
  Offset? _start;
  Offset? _current;

  TelestratorController get _c => widget.controller;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final aspect = size.height <= 0 ? 16 / 9 : size.width / size.height;
          Offset rel(Offset p) => Offset(
                size.width <= 0 ? 0 : (p.dx / size.width).clamp(0, 1).toDouble(),
                size.height <= 0 ? 0 : (p.dy / size.height).clamp(0, 1).toDouble(),
              );
          final enabled = widget.enabled;
          return GestureDetector(
            key: const ValueKey('review-canvas'),
            behavior: enabled ? HitTestBehavior.opaque : HitTestBehavior.translucent,
            onPanStart: enabled
                ? (d) {
                    final p = rel(d.localPosition);
                    if (_c.tool == TelestratorTool.pen) {
                      _c.begin(p);
                    } else {
                      setState(() {
                        _start = p;
                        _current = p;
                      });
                    }
                  }
                : null,
            onPanUpdate: enabled
                ? (d) {
                    final p = rel(d.localPosition);
                    if (_c.tool == TelestratorTool.pen) {
                      _c.extend(p);
                    } else if (_start != null) {
                      setState(() => _current = p);
                    }
                  }
                : null,
            onPanEnd: enabled ? (_) => _commit(aspect) : null,
            onPanCancel: enabled ? () => setState(() => _start = _current = null) : null,
            child: CustomPaint(
              painter: _StrokePainter(
                _c,
                preview: () {
                  final s = _start, e = _current;
                  if (s == null || e == null) return null;
                  return buildShape(_c.tool, s, e, aspect, _c.options);
                },
              ),
              size: size,
            ),
          );
        },
      );

  void _commit(double aspect) {
    final s = _start, e = _current;
    setState(() => _start = _current = null);
    if (s == null || e == null) return;
    _c.addShape(buildShape(_c.tool, s, e, aspect, _c.options));
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.controller, {required this.preview}) : super(repaint: controller);

  final TelestratorController controller;
  final ShapeResult? Function() preview;

  void _draw(Canvas canvas, Size size, Color color, List<Offset> points, double width, {double opacity = 1}) {
    final paint = Paint()
      ..color = opacity == 1 ? color : color.withValues(alpha: color.a * opacity)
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

  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.shortestSide * 0.012).clamp(3.0, 8.0);
    for (final s in controller.strokes) {
      _draw(canvas, size, s.color, s.points, width);
    }
    final shape = preview();
    if (shape != null) {
      final fill = controller.color.withValues(alpha: 0.5);
      for (final l in shape.fill) {
        _draw(canvas, size, fill, l, width);
      }
      for (final l in shape.outline) {
        _draw(canvas, size, controller.color, l, width, opacity: 0.8);
      }
    }
  }

  // The preview changes with the finger, not with the controller: always repaint.
  @override
  bool shouldRepaint(_StrokePainter old) => true;
}

/// Colour swatches, Undo, Clear and Done for draw mode.
class TelestratorToolbar extends StatelessWidget {
  const TelestratorToolbar({super.key, required this.controller, required this.onDone});

  final TelestratorController controller;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _ToolPicker(controller: controller),
          Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            for (final (i, c) in TelestratorController.colors.indexed)
              IconButton(
                key: ValueKey('draw-color-$i'),
                tooltip: l10n.viewerDrawColor,
                isSelected: controller.color == c,
                onPressed: () => controller.color = c,
                icon: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: controller.color == c ? Theme.of(context).colorScheme.primary : Colors.grey,
                      width: controller.color == c ? 3 : 1,
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: l10n.viewerDrawUndo,
              onPressed: controller.isEmpty ? null : controller.undo,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: l10n.viewerDrawClear,
              onPressed: controller.isEmpty ? null : controller.clear,
              icon: const Icon(Icons.layers_clear),
            ),
            FilledButton.tonalIcon(
              key: const ValueKey('draw-done'),
              onPressed: onDone,
              icon: const Icon(Icons.check),
              label: Text(l10n.viewerDrawDone),
            ),
          ],
        ),
        ]),
      ),
    );
  }
}

const _toolIcons = <TelestratorTool, IconData>{
  TelestratorTool.pen: Icons.edit,
  TelestratorTool.arrow: Icons.arrow_right_alt,
  TelestratorTool.curvedArrow: Icons.turn_slight_right,
  TelestratorTool.dashedArrow: Icons.more_horiz,
  TelestratorTool.zone: Icons.texture,
  TelestratorTool.area6: Icons.beenhere_outlined,
  TelestratorTool.line9: Icons.architecture,
  TelestratorTool.spotlight: Icons.adjust,
  TelestratorTool.court: Icons.grid_on,
  TelestratorTool.measure: Icons.straighten,
};

/// Tool chips plus the options of the selected tool (curve side, court kind, metres calibration).
class _ToolPicker extends StatelessWidget {
  const _ToolPicker({required this.controller});

  final TelestratorController controller;

  @override
  Widget build(BuildContext context) {
    final tool = controller.tool;
    final options = controller.options;
    final needsScale = tool == TelestratorTool.area6 || tool == TelestratorTool.line9 || tool == TelestratorTool.measure;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          children: [
            for (final t in TelestratorTool.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                child: ChoiceChip(
                  key: ValueKey('draw-tool-${t.name}'),
                  avatar: Icon(_toolIcons[t], size: 18),
                  label: Text(t.label),
                  selected: tool == t,
                  onSelected: (_) => controller.tool = t,
                ),
              ),
          ],
        ),
      ),
      if (tool == TelestratorTool.curvedArrow)
        TextButton.icon(
          key: const ValueKey('draw-curve-flip'),
          onPressed: () => controller.setOptions(curveSign: -options.curveSign),
          icon: const Icon(Icons.swap_horiz),
          label: const Text('Curvar al otro lado'),
        ),
      if (tool == TelestratorTool.court)
        Wrap(spacing: 8, children: [
          for (final k in CourtKind.values)
            ChoiceChip(
              key: ValueKey('draw-court-${k.name}'),
              label: Text(k.label),
              selected: options.court == k,
              onSelected: (_) => controller.setOptions(court: k),
            ),
        ]),
      if (needsScale)
        Row(children: [
          const SizedBox(width: 12),
          Text('Ancho del plano: ${options.metersAcross.round()} m'),
          Expanded(
            child: Slider(
              key: const ValueKey('draw-scale'),
              min: 8,
              max: 45,
              divisions: 37,
              value: options.metersAcross,
              onChanged: (v) => controller.setOptions(metersAcross: v),
            ),
          ),
        ]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          _hint(tool),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    ]);
  }

  static String _hint(TelestratorTool tool) => switch (tool) {
        TelestratorTool.pen => 'Dibuja a mano alzada.',
        TelestratorTool.arrow => 'Arrastra del origen al destino.',
        TelestratorTool.curvedArrow => 'Arrastra: la flecha se curva entre origen y destino.',
        TelestratorTool.dashedArrow => 'Arrastra: trayectoria sin balón (discontinua).',
        TelestratorTool.zone => 'Arrastra una esquina a la opuesta para sombrear.',
        TelestratorTool.area6 => 'Arrastra desde el centro de la portería hacia la pista.',
        TelestratorTool.line9 => 'Arrastra desde el centro de la portería hacia la pista.',
        TelestratorTool.spotlight => 'Arrastra desde el centro: el radio es la distancia.',
        TelestratorTool.court => 'Arrastra de una esquina a otra de la pista visible.',
        TelestratorTool.measure => 'Arrastra entre dos puntos: distancia y ángulo.',
      };
}
