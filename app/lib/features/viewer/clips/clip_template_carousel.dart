import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'clip_visual_options.dart';

/// Which exported slide a preview imitates. Both are rendered by the native export pipeline with
/// the same colours, but with different layouts.
enum ClipSlideKind {
  /// Five-second slide with the clip's title, its notes and the club branding.
  notes,

  /// Intro built from an image: the image plus a centred title.
  intro,
}

/// Realistic handball copy used by the previews, so every template is judged with real text.
const kSampleSlideTitle = 'Análisis 1vs1 Lateral';
const kSampleSlideNotes = 'Corrección de orientación defensiva y cierre de trayectoria al punto débil';

/// Virtual size of the exported slide. Every coordinate below is the one used by the native
/// renderers (Android `ClipOverlayExporter` at 1280 px wide), scaled down to fit the preview.
const double _w = 1280;
const double _h = 720;

File? _fileOrNull(String? path) {
  if (kIsWeb || path == null || path.trim().isEmpty) return null;
  final file = File(path);
  return file.existsSync() ? file : null;
}

/// A faithful 16:9 miniature of the slide the exporter will generate: same layout, proportions,
/// fonts and colours (background, accent, text), with the user's own logo and background image.
class ClipSlidePreview extends StatelessWidget {
  const ClipSlidePreview({
    super.key,
    required this.template,
    required this.kind,
    required this.backgroundColor,
    required this.accentColor,
    required this.textColor,
    this.backgroundImagePath,
    this.logoPath,
    this.title,
    this.notes,
    this.showWatermark = true,
  });

  final String template;
  final ClipSlideKind kind;
  final int backgroundColor;
  final int accentColor;
  final int textColor;

  /// Custom background (notes) or the intro image. Optional: without it the template's own
  /// background is drawn.
  final String? backgroundImagePath;
  final String? logoPath;
  final String? title;
  final String? notes;

  /// The official Vincere mark that every export carries.
  final bool showWatermark;

  Color get _bg => Color(backgroundColor);
  Color get _accent => Color(accentColor);
  Color get _text => Color(textColor);

  String get _title {
    final value = title?.trim() ?? '';
    return value.isEmpty ? kSampleSlideTitle : value;
  }

  String get _notes {
    final value = notes?.trim() ?? '';
    return value.isEmpty ? kSampleSlideNotes : value;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    Widget slide = DefaultTextStyle(
      style: const TextStyle(fontFamily: 'Roboto', decoration: TextDecoration.none, color: Colors.white),
      child: SizedBox(
        width: _w,
        height: _h,
        child: Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned.fill(child: _background()),
          ..._decorations(),
          if (showWatermark) _watermark(),
        ]),
      ),
    );
    // Previews are images of a video frame: they must not grow with the system text size.
    if (media != null) slide = MediaQuery(data: media.copyWith(textScaler: TextScaler.noScaling), child: slide);
    return AspectRatio(
      aspectRatio: _w / _h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: FittedBox(fit: BoxFit.contain, child: slide),
      ),
    );
  }

  // ---------------------------------------------------------------- background

  Widget _background() {
    final image = _fileOrNull(backgroundImagePath);
    if (image != null) {
      return Stack(fit: StackFit.expand, children: [
        Image.file(
          image,
          fit: BoxFit.cover,
          cacheWidth: 960,
          errorBuilder: (_, _, _) => ColoredBox(color: _bg),
        ),
        ColoredBox(color: Color(kind == ClipSlideKind.intro ? 0x99071426 : 0x99000000)),
      ]);
    }
    LinearGradient? gradient;
    switch (template) {
      case 'minimal_dark':
      case 'scoreboard_tv':
        break;
      case 'sports_card':
        gradient = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_bg, _accent, _bg],
        );
      default:
        // The notes slide shades the base colour towards navy; intros keep it flat.
        if (kind == ClipSlideKind.notes) {
          gradient = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bg, const Color(0xFF10253D), const Color(0xFF07111E)],
          );
        }
    }
    return DecoratedBox(decoration: BoxDecoration(color: _bg, gradient: gradient));
  }

  // ---------------------------------------------------------------- layouts

  List<Widget> _decorations() => kind == ClipSlideKind.notes ? _notesLayout() : _introLayout();

  Widget _court(Color color) => Positioned.fill(
        child: CustomPaint(painter: _CourtPainter(color)),
      );

  List<Widget> _notesLayout() {
    final compact = template == 'minimal_dark' || template == 'scoreboard_tv';
    final margin = compact ? 42.0 : 68.0;
    final card = Rect.fromLTRB(margin, margin, _w - margin, _h - margin);
    final scoreboard = template == 'scoreboard_tv';
    const header = 'VINCERE HANDBALL  /  NOTAS DEL ENTRENAMIENTO';
    const headerColor = Color(0xFF8EDCFF);
    final logo = _fileOrNull(logoPath);

    const contentGap = 28.0;
    final contentTop = card.top + 250 + contentGap;
    final contentBottom = card.bottom - 74;

    return [
      if (template == 'tactical_board') _court(const Color(0x557CE5B4)),
      if (!compact) ...[
        Positioned.fromRect(
          rect: card,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xD9071426),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _accent.withAlpha(0x88), width: 2),
            ),
          ),
        ),
        Positioned(
          left: card.left,
          top: card.top,
          width: 8,
          height: card.height,
          child: DecoratedBox(decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(4))),
        ),
        Positioned(
          left: card.left + 48,
          top: card.top + 46,
          child: const Text(header, style: TextStyle(color: headerColor, fontSize: 22, fontWeight: FontWeight.bold)),
        ),
      ],
      if (scoreboard) _scoreboardBar(card, header, headerColor),
      Positioned(
        left: card.left + 56,
        top: card.top + 118,
        width: card.width - 112,
        child: Text(
          _title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: _text, fontSize: 44, fontWeight: FontWeight.bold, height: 1.1),
        ),
      ),
      Positioned(
        left: card.left + 88,
        top: card.top + 250,
        width: card.width - 176,
        height: 2,
        child: ColoredBox(color: _accent),
      ),
      Positioned(
        left: card.left + 75,
        top: contentTop,
        width: card.width - 150,
        height: contentBottom - contentTop,
        child: Center(
          child: Text(
            _notes,
            textAlign: TextAlign.center,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: _text, fontSize: 28, height: 34 / 28),
          ),
        ),
      ),
      Positioned(
        left: card.left,
        width: card.width,
        top: card.bottom - 58,
        child: const Text(
          'VINCEREHANDBALL',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF8BA4BE), fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
      if (logo != null)
        Positioned(
          left: card.right - 76 - 24,
          top: card.top + 18,
          width: 76,
          height: 76,
          child: Image.file(logo, fit: BoxFit.contain, cacheWidth: 256, errorBuilder: (_, _, _) => const SizedBox()),
        ),
    ];
  }

  /// Broadcast scoreboard strip: accent block + league-style header.
  Widget _scoreboardBar(Rect card, String header, Color headerColor) {
    final accentInk = ThemeData.estimateBrightnessForColor(_accent) == Brightness.dark ? Colors.white : Colors.black;
    return Positioned(
      left: card.left,
      top: card.top,
      width: card.width,
      height: 76,
      child: Stack(children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xF0071426), borderRadius: BorderRadius.circular(14)),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 230,
          child: DecoratedBox(
            decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(14)),
            child: Center(
              child: Text('ANÁLISIS', style: TextStyle(color: accentInk, fontSize: 24, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        Positioned(
          left: 254,
          top: 0,
          bottom: 0,
          right: 16,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              header,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: headerColor, fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ]),
    );
  }

  List<Widget> _introLayout() {
    final logo = _fileOrNull(logoPath);
    return [
      if (template == 'tactical_board') _court(const Color(0x66FFFFFF)),
      Positioned.fill(
        child: Center(
          child: Stack(children: [
            Container(
              width: _w * .76,
              padding: const EdgeInsets.symmetric(vertical: 48),
              decoration: BoxDecoration(color: const Color(0xB8071426), borderRadius: BorderRadius.circular(24)),
              child: Center(
                child: SizedBox(
                  width: _w * .72,
                  child: Text(
                    _title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _text, fontSize: 58, fontWeight: FontWeight.bold, height: 1.05),
                  ),
                ),
              ),
            ),
            if (template == 'scoreboard_tv')
              Positioned(
                left: 14,
                top: 14,
                bottom: 14,
                width: 10,
                child: DecoratedBox(decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(5))),
              ),
          ]),
        ),
      ),
      if (logo != null)
        Positioned(
          left: 42,
          top: _h - 92 - 42,
          width: 92,
          height: 92,
          child: Image.file(logo, fit: BoxFit.contain, cacheWidth: 256, errorBuilder: (_, _, _) => const SizedBox()),
        ),
    ];
  }

  // ---------------------------------------------------------------- brand mark

  /// Top-right: the clip title chip (intros) and the official Vincere mark.
  Widget _watermark() {
    const logoSize = 54.0;
    const margin = 28.0;
    const top = 24.0;
    const boxHeight = 50.0;
    final left = _w - margin - logoSize;
    final chip = kind == ClipSlideKind.intro ? _title : '';
    return Positioned.fill(
      child: Stack(children: [
        if (chip.isNotEmpty)
          Positioned(
            right: _w - left + 10,
            top: top,
            height: boxHeight,
            width: (_w * .38 - margin - 36).clamp(0, 420).toDouble(),
            child: Align(
              alignment: Alignment.centerRight,
              child: DecoratedBox(
                decoration: BoxDecoration(color: const Color(0xE6071426), borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    chip,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: left,
          top: top - (logoSize - boxHeight) / 2,
          width: logoSize,
          height: logoSize,
          child: Image.asset(
            'assets/branding/vincere_mark.png',
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        ),
      ]),
    );
  }
}

/// Handball court marks of the "Pizarra táctica" template.
class _CourtPainter extends CustomPainter {
  const _CourtPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final court = Rect.fromLTRB(size.width * .12, size.height * .12, size.width * .88, size.height * .88);
    canvas.drawRRect(RRect.fromRectAndRadius(court, const Radius.circular(8)), paint);
    canvas.drawLine(Offset(size.width / 2, court.top), Offset(size.width / 2, court.bottom), paint);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.height * .18, paint);
  }

  @override
  bool shouldRepaint(covariant _CourtPainter oldDelegate) => oldDelegate.color != color;
}

/// Horizontal carousel of slide templates. Every page is a live 16:9 preview rendered with the
/// colours, logo and background the user is configuring; swiping selects the template.
class ClipTemplateCarousel extends StatefulWidget {
  const ClipTemplateCarousel({
    super.key,
    required this.value,
    required this.onChanged,
    required this.kind,
    required this.backgroundColor,
    required this.accentColor,
    required this.textColor,
    this.backgroundImagePath,
    this.logoPath,
    this.title,
    this.notes,
    this.onPickBackground,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final ClipSlideKind kind;
  final int backgroundColor;
  final int accentColor;
  final int textColor;
  final String? backgroundImagePath;
  final String? logoPath;
  final String? title;
  final String? notes;

  /// Opens the image picker of the "Imagen personalizada" page (notes only).
  final VoidCallback? onPickBackground;

  @override
  State<ClipTemplateCarousel> createState() => _ClipTemplateCarouselState();
}

class _ClipTemplateCarouselState extends State<ClipTemplateCarousel> {
  static const _viewport = 0.86;
  static const _customImage = 'custom_image';

  late final List<String> _keys = clipVisualTemplates.keys.toList(growable: false);
  late final PageController _controller = PageController(
    viewportFraction: _viewport,
    initialPage: _indexOf(widget.value),
  );
  late int _page = _indexOf(widget.value);

  int _indexOf(String value) {
    final index = clipVisualTemplates.keys.toList().indexOf(value);
    return index < 0 ? 0 : index;
  }

  @override
  void didUpdateWidget(covariant ClipTemplateCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = _indexOf(widget.value);
    if (target != _page && _controller.hasClients) {
      _page = target;
      _controller.animateToPage(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= _keys.length) return;
    _controller.animateToPage(index, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth.isFinite ? box.maxWidth : 420.0;
      final pageWidth = width * _viewport;
      // Preview (16:9) + padding + caption row.
      final height = (pageWidth - 12) * 9 / 16 + 10 + 70;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          height: height,
          child: Stack(children: [
            PageView.builder(
              key: const ValueKey('template-carousel'),
              controller: _controller,
              itemCount: _keys.length,
              onPageChanged: (index) {
                _page = index;
                widget.onChanged(_keys[index]);
              },
              itemBuilder: (context, index) => _buildPage(context, index, selected: index == _page),
            ),
            if (_keys.length > 1) ...[
              PositionedDirectional(
                start: 0,
                top: 0,
                height: (pageWidth - 12) * 9 / 16 + 10,
                child: _Arrow(
                  key: const ValueKey('template-previous'),
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Plantilla anterior',
                  onPressed: _page > 0 ? () => _goTo(_page - 1) : null,
                ),
              ),
              PositionedDirectional(
                end: 0,
                top: 0,
                height: (pageWidth - 12) * 9 / 16 + 10,
                child: _Arrow(
                  key: const ValueKey('template-next'),
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Plantilla siguiente',
                  onPressed: _page < _keys.length - 1 ? () => _goTo(_page + 1) : null,
                ),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < _keys.length; i++)
            GestureDetector(
              onTap: () => _goTo(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: AnimatedContainer(
                  key: ValueKey('template-dot-${_keys[i]}'),
                  duration: const Duration(milliseconds: 200),
                  width: i == _page ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _page ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
        ]),
      ]);
    });
  }

  Widget _buildPage(BuildContext context, int index, {required bool selected}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final key = _keys[index];
    final isCustom = key == _customImage;
    final noImage = isCustom && widget.kind == ClipSlideKind.notes && _fileOrNull(widget.backgroundImagePath) == null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: Semantics(
        button: true,
        selected: selected,
        label: clipVisualTemplates[key],
        child: GestureDetector(
          onTap: () => _controller.animateToPage(index, duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
          child: AnimatedScale(
            scale: selected ? 1 : 0.94,
            duration: const Duration(milliseconds: 200),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 3 : 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Stack(children: [
                    ClipSlidePreview(
                      template: key,
                      kind: widget.kind,
                      backgroundColor: widget.backgroundColor,
                      accentColor: widget.accentColor,
                      textColor: widget.textColor,
                      backgroundImagePath: widget.backgroundImagePath,
                      logoPath: widget.logoPath,
                      title: widget.title,
                      notes: widget.notes,
                    ),
                    if (noImage)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: ColoredBox(
                            color: Colors.black54,
                            child: Center(
                              child: widget.onPickBackground == null
                                  ? const Text('Elige una imagen de fondo', style: TextStyle(color: Colors.white))
                                  : FilledButton.tonalIcon(
                                      key: const ValueKey('template-pick-background'),
                                      onPressed: widget.onPickBackground,
                                      icon: const Icon(Icons.add_photo_alternate_outlined),
                                      label: const Text('Elegir imagen de fondo'),
                                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                                    ),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (selected) ...[
                  Icon(Icons.check_circle, size: 16, color: scheme.primary),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    clipVisualTemplates[key] ?? key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ]),
              Text(
                clipTemplateDescriptions[key] ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The Stack gives loose constraints: a fixed width keeps the swipe area free around the arrow.
    return SizedBox(
      width: 48,
      child: Center(
        child: IconButton.filledTonal(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: .85),
            foregroundColor: scheme.onSurface,
            disabledBackgroundColor: Colors.transparent,
            disabledForegroundColor: Colors.transparent,
          ),
        ),
      ),
    );
  }
}
