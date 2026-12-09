import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'telestrator_timing.dart';

/// Font of the overlay texts: the app theme font (see `AppTheme`), bundled with the app.
const TextStyle textOverlayBaseStyle = TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w600, height: 1.15);

/// Widest box of a text, as a fraction of the frame width (longer lines wrap).
const double _maxBoxWidthFraction = 0.88;

/// Measured text: the painter, the box it occupies in the frame (px) and its corner radius.
/// Preview (canvas size) and export (output size) build the very same layout, so wrapping and plate
/// are identical at any resolution.
class TextOverlayLayout {
  const TextOverlayLayout({required this.painter, required this.box, required this.textOffset, required this.radius});

  final TextPainter painter;

  /// Whole box (plate included) in frame pixels, kept inside the frame.
  final Rect box;

  /// Where the text starts, relative to [box].
  final Offset textOffset;
  final double radius;
}

TextOverlayLayout layoutTextOverlay(TextOverlay t, Size frame, {TextStyle base = textOverlayBaseStyle}) {
  final fontSize = math.max(1.0, t.size * frame.height);
  final pill = t.style == TextOverlayStyle.pill;
  final padH = pill ? fontSize * 0.6 : fontSize * 0.3;
  final padV = pill ? fontSize * 0.32 : fontSize * 0.2;
  final align = switch (t.align) {
    'left' => TextAlign.left,
    'right' => TextAlign.right,
    _ => TextAlign.center,
  };
  final color = Color(t.color);
  final painter = TextPainter(
    text: TextSpan(
      text: t.text,
      style: base.copyWith(
        fontSize: fontSize,
        color: color,
        shadows: pill
            ? null
            : [
                Shadow(color: const Color(0xAA000000), blurRadius: fontSize * 0.12, offset: Offset(0, fontSize * 0.04)),
                Shadow(color: const Color(0x66000000), blurRadius: fontSize * 0.35),
              ],
      ),
    ),
    textAlign: align,
    textDirection: TextDirection.ltr,
    textWidthBasis: TextWidthBasis.longestLine,
  )..layout(maxWidth: math.max(1.0, frame.width * _maxBoxWidthFraction - 2 * padH));
  final w = painter.width + 2 * padH;
  final h = painter.height + 2 * padV;
  final left = (t.x * frame.width - w / 2).clamp(0.0, math.max(0.0, frame.width - w)).toDouble();
  final top = (t.y * frame.height - h / 2).clamp(0.0, math.max(0.0, frame.height - h)).toDouble();
  final lines = painter.computeLineMetrics().length;
  return TextOverlayLayout(
    painter: painter,
    box: Rect.fromLTWH(left, top, w, h),
    textOffset: Offset(padH, padV),
    radius: lines > 1 ? fontSize * 0.55 : h / 2,
  );
}

/// Paints [t] on [canvas] for a frame of [frame] px (the box is placed by the layout).
void paintTextOverlay(Canvas canvas, Size frame, TextOverlay t, {TextStyle base = textOverlayBaseStyle}) {
  final layout = layoutTextOverlay(t, frame, base: base);
  paintTextLayout(canvas, t, layout);
}

void paintTextLayout(Canvas canvas, TextOverlay t, TextOverlayLayout layout) {
  if (t.style == TextOverlayStyle.pill) {
    final plate = Color(t.bg).withValues(alpha: t.bgOpacity);
    canvas.drawRRect(RRect.fromRectAndRadius(layout.box, Radius.circular(layout.radius)), Paint()..color = plate);
  }
  layout.painter.paint(canvas, layout.box.topLeft + layout.textOffset);
}

/// One rasterised text: PNG bytes and its box as fractions of the output frame.
class TextBitmap {
  const TextBitmap({required this.png, required this.x, required this.y, required this.w, required this.h});

  final Uint8List png;
  final double x;
  final double y;
  final double w;
  final double h;
}

/// Renders [t] as a transparent PNG for an output frame of [output] px. The box is snapped to whole
/// pixels so the normalised rect maps exactly onto the bitmap.
Future<TextBitmap> renderTextOverlayBitmap(TextOverlay t, Size output, {TextStyle base = textOverlayBaseStyle}) async {
  final layout = layoutTextOverlay(t, output, base: base);
  final left = layout.box.left.floorToDouble();
  final top = layout.box.top.floorToDouble();
  final right = math.min(output.width, layout.box.right.ceilToDouble());
  final bottom = math.min(output.height, layout.box.bottom.ceilToDouble());
  final width = math.max(1, (right - left).round());
  final height = math.max(1, (bottom - top).round());
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  canvas.translate(-left, -top);
  paintTextLayout(canvas, t, layout);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(width, height);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG encoding returned no data');
      return TextBitmap(
        png: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        x: left / output.width,
        y: top / output.height,
        w: width / output.width,
        h: height / output.height,
      );
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}
