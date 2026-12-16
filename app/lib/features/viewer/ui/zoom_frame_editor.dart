import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../clips/zoom_region.dart';

/// Applies the tactical zoom to its [child] (video + drawings + texts, which are anchored to the
/// picture and zoom with it). Reads the source time from [sourceMs]; the zoom axis is the trimmed
/// clip (`sourceMs - trimStartMs`). With [enabled] false (editing a framing, painting) the full
/// frame is shown. The child is clipped to its own bounds.
class ZoomPreview extends StatelessWidget {
  const ZoomPreview({
    super.key,
    required this.zooms,
    required this.trimStartMs,
    required this.sourceMs,
    required this.child,
    this.enabled = true,
  });

  final List<ZoomRegion> zooms;
  final int trimStartMs;
  final ValueListenable<int> sourceMs;
  final bool enabled;
  final Widget child;

  /// Matrix that maps the crop [rect] of a [width]x[height] child onto the whole child.
  static Matrix4 matrixFor(ZoomRect rect, double width, double height) {
    final sx = 1 / rect.w;
    final sy = 1 / rect.h;
    return Matrix4.diagonal3Values(sx, sy, 1)..translateByDouble(-rect.x * width, -rect.y * height, 0, 1);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: ValueListenableBuilder<int>(
        valueListenable: sourceMs,
        child: child,
        builder: (context, ms, child) {
          final rect = enabled && zooms.isNotEmpty ? zoomRectAt(zooms, ms - trimStartMs) : ZoomRect.full;
          return LayoutBuilder(
            builder: (context, box) => Transform(
              key: const ValueKey('clip-zoom-preview'),
              alignment: Alignment.topLeft,
              transform: matrixFor(rect, box.maxWidth, box.maxHeight),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

/// Framing editor over the video: shows the crop rectangle (aspect locked) with the rest dimmed;
/// dragging moves it and pinching resizes it (pinch out = closer). Reports [ZoomRect]s already
/// clamped to the frame and to `zoomMinSize`.
class ZoomFrameEditor extends StatefulWidget {
  const ZoomFrameEditor({super.key, required this.rect, required this.onChanged, this.enabled = true});

  final ZoomRect rect;
  final ValueChanged<ZoomRect> onChanged;
  final bool enabled;

  @override
  State<ZoomFrameEditor> createState() => _ZoomFrameEditorState();
}

class _ZoomFrameEditorState extends State<ZoomFrameEditor> {
  ZoomRect _base = ZoomRect.full;
  Offset _startFocal = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      return Semantics(
        label: l10n.viewerZoomFrame,
        child: GestureDetector(
          key: const ValueKey('clip-zoom-frame'),
          behavior: HitTestBehavior.opaque,
          onScaleStart: widget.enabled
              ? (d) {
                  _base = widget.rect;
                  _startFocal = d.localFocalPoint;
                }
              : null,
          onScaleUpdate: widget.enabled
              ? (d) {
                  if (size.isEmpty) return;
                  final delta = d.localFocalPoint - _startFocal;
                  final next = adjustZoomRect(
                    _base,
                    dx: delta.dx / size.width,
                    dy: delta.dy / size.height,
                    scale: d.scale,
                  );
                  if (next != widget.rect) widget.onChanged(next);
                }
              : null,
          child: CustomPaint(
            size: Size.infinite,
            painter: _FramePainter(rect: widget.rect, color: scheme.primary),
          ),
        ),
      );
    });
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({required this.rect, required this.color});

  final ZoomRect rect;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Rect.fromLTWH(rect.x * size.width, rect.y * size.height, rect.w * size.width, rect.h * size.height);
    final dim = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(10))),
    );
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.5));
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = color,
    );
    // Thirds guide: helps to centre the action.
    final guide = Paint()
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.35);
    for (var i = 1; i < 3; i++) {
      final dx = frame.left + frame.width * i / 3;
      final dy = frame.top + frame.height * i / 3;
      canvas.drawLine(Offset(dx, frame.top), Offset(dx, frame.bottom), guide);
      canvas.drawLine(Offset(frame.left, dy), Offset(frame.right, dy), guide);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.rect != rect || old.color != color;
}
