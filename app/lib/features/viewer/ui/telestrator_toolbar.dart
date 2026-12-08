import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import 'telestrator.dart';
import 'telestrator_shapes.dart';

const _toolIcons = <TelestratorTool, IconData>{
  TelestratorTool.pen: Icons.edit,
  TelestratorTool.arrow: Icons.north_east,
  TelestratorTool.zone: Icons.pentagon_outlined,
  TelestratorTool.spotlight: Icons.flashlight_on_outlined,
  TelestratorTool.court: Icons.grid_on,
  TelestratorTool.eraser: Icons.auto_fix_normal_outlined,
};

String _toolLabel(AppLocalizations l10n, TelestratorTool tool) => switch (tool) {
      TelestratorTool.pen => l10n.viewerDrawToolPen,
      TelestratorTool.arrow => l10n.viewerDrawToolArrow,
      TelestratorTool.zone => l10n.viewerDrawToolZone,
      TelestratorTool.spotlight => l10n.viewerDrawToolSpotlight,
      TelestratorTool.court => l10n.viewerDrawToolCourt,
      TelestratorTool.eraser => l10n.viewerDrawToolEraser,
    };

String _hint(AppLocalizations l10n, TelestratorTool tool) => switch (tool) {
      TelestratorTool.pen => l10n.viewerDrawHintPen,
      TelestratorTool.arrow => l10n.viewerDrawHintArrow,
      TelestratorTool.zone => l10n.viewerDrawHintZone,
      TelestratorTool.spotlight => l10n.viewerDrawHintSpotlight,
      TelestratorTool.court => l10n.viewerDrawHintCourt,
      TelestratorTool.eraser => l10n.viewerDrawHintEraser,
    };

/// Floating capsule with every drawing control (tool, arrow style, colour, thickness, opacity,
/// undo/redo, clear). Folds into a 44pt round button so the picture stays unobstructed.
/// Place it with an [Align] inside the maximised player.
class TelestratorToolbar extends StatefulWidget {
  const TelestratorToolbar({super.key, required this.controller});

  final TelestratorController controller;

  @override
  State<TelestratorToolbar> createState() => _TelestratorToolbarState();
}

class _TelestratorToolbarState extends State<TelestratorToolbar> {
  bool _folded = false;

  void _setFolded(bool value) {
    HapticFeedback.selectionClick();
    setState(() => _folded = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 220);
    final l10n = AppLocalizations.of(context);
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(animation), child: child),
        ),
        child: _folded
            ? _Glass(
                key: const ValueKey('draw-folded'),
                radius: 22,
                child: SizedBox.square(
                  dimension: 44,
                  child: IconButton(
                    key: const ValueKey('draw-fold'),
                    tooltip: l10n.viewerDrawExpand,
                    padding: EdgeInsets.zero,
                    onPressed: () => _setFolded(false),
                    icon: const Icon(Icons.brush_outlined),
                  ),
                ),
              )
            : _Glass(
                key: const ValueKey('draw-expanded'),
                radius: 28,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight: MediaQuery.sizeOf(context).height * 0.62,
                  ),
                  child: SingleChildScrollView(
                    child: _Panel(controller: widget.controller, onFold: () => _setFolded(true)),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Blurred translucent surface following the active theme.
class _Glass extends StatelessWidget {
  const _Glass({super.key, required this.child, required this.radius});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6), width: 0.5),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.controller, required this.onFold});

  final TelestratorController controller;
  final VoidCallback onFold;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tool = controller.tool;
        final options = controller.options;
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final t in TelestratorTool.values)
                      _RoundButton(
                        key: ValueKey('draw-tool-${t.name}'),
                        icon: _toolIcons[t]!,
                        tooltip: _toolLabel(l10n, t),
                        selected: tool == t,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          controller.tool = t;
                        },
                      ),
                  ]),
                ),
              ),
              Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 4), color: scheme.outlineVariant),
              _RoundButton(
                key: const ValueKey('draw-undo'),
                icon: Icons.undo,
                tooltip: l10n.viewerDrawUndo,
                onPressed: controller.canUndo ? controller.undo : null,
              ),
              _RoundButton(
                key: const ValueKey('draw-redo'),
                icon: Icons.redo,
                tooltip: l10n.viewerDrawRedo,
                onPressed: controller.canRedo ? controller.redo : null,
              ),
              _RoundButton(
                key: const ValueKey('draw-clear'),
                icon: Icons.layers_clear_outlined,
                tooltip: l10n.viewerDrawClear,
                onPressed: controller.isEmpty ? null : controller.clear,
              ),
              _RoundButton(
                key: const ValueKey('draw-fold-button'),
                icon: Icons.expand_more,
                tooltip: l10n.viewerDrawFold,
                onPressed: onFold,
              ),
            ]),
            if (tool == TelestratorTool.arrow)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  SegmentedButton<ArrowStyle>(
                    key: const ValueKey('draw-arrow-style'),
                    showSelectedIcon: false,
                    style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    segments: [
                      ButtonSegment(value: ArrowStyle.straight, label: Text(l10n.viewerDrawArrowStraight)),
                      ButtonSegment(value: ArrowStyle.curved, label: Text(l10n.viewerDrawArrowCurved)),
                      ButtonSegment(value: ArrowStyle.dashed, label: Text(l10n.viewerDrawArrowDashed)),
                    ],
                    selected: {options.arrowStyle},
                    onSelectionChanged: (s) {
                      HapticFeedback.selectionClick();
                      controller.setOptions(arrowStyle: s.first);
                    },
                  ),
                  if (options.arrowStyle == ArrowStyle.curved)
                    IconButton(
                      key: const ValueKey('draw-curve-flip'),
                      tooltip: l10n.viewerDrawCurveFlip,
                      onPressed: () => controller.setOptions(curveSign: -options.curveSign),
                      icon: const Icon(Icons.swap_horiz),
                    ),
                ]),
              ),
            if (tool == TelestratorTool.court)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(spacing: 8, children: [
                  for (final k in CourtKind.values)
                    ChoiceChip(
                      key: ValueKey('draw-court-${k.name}'),
                      label: Text(k.label),
                      selected: options.court == k,
                      onSelected: (_) => controller.setOptions(court: k),
                    ),
                ]),
              ),
            if (controller.motionEnabled)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilterChip(
                  key: const ValueKey('draw-follow'),
                  avatar: Icon(Icons.route_outlined, size: 18, color: controller.following ? scheme.onSecondaryContainer : scheme.onSurfaceVariant),
                  label: Text(l10n.viewerDrawFollow),
                  selected: controller.following,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (value) {
                    HapticFeedback.selectionClick();
                    controller.following = value;
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                controller.following ? l10n.viewerDrawFollowHint : _hint(l10n, tool),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 4),
            _ColorRow(controller: controller),
            _Sliders(controller: controller),
          ]),
        );
      },
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      isSelected: selected,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        backgroundColor: selected ? scheme.primary : Colors.transparent,
        foregroundColor: selected ? scheme.onPrimary : scheme.onSurface,
        disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.3),
      ),
      icon: Icon(icon, size: 22),
    );
  }
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({required this.controller});

  final TelestratorController controller;

  Widget _swatch(BuildContext context, Color c, Key key) {
    final selected = controller.color.toARGB32() == c.withValues(alpha: 1).toARGB32();
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context).viewerDrawColor,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          controller.color = c;
        },
        child: SizedBox.square(
          dimension: 36,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: selected ? 30 : 26,
              height: selected ? 30 : 26,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                  width: selected ? 3 : 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _custom(BuildContext context) async {
    final picked = await showDialog<Color>(
      context: context,
      builder: (_) => _ColorPickerDialog(initial: controller.color),
    );
    if (picked == null) return;
    controller.rememberColor(picked);
    controller.color = picked;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final (i, c) in TelestratorController.colors.indexed) _swatch(context, c, ValueKey('draw-color-$i')),
          Tooltip(
            message: l10n.viewerDrawCustomColor,
            child: GestureDetector(
              key: const ValueKey('draw-color-custom'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _custom(context),
              child: SizedBox.square(
                dimension: 36,
                child: Center(
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const SweepGradient(colors: [
                        Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00),
                        Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF), Color(0xFFFF0000),
                      ]),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: const Icon(Icons.add, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          if (controller.recents.isNotEmpty) Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 9), color: scheme.outlineVariant),
          for (final (i, c) in controller.recents.indexed) _swatch(context, c, ValueKey('draw-recent-$i')),
        ],
      ),
    );
  }
}

class _Sliders extends StatelessWidget {
  const _Sliders({required this.controller});

  final TelestratorController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final label = Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant);
    final percent = (controller.opacity * 100).round();
    return Row(children: [
      Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l10n.viewerDrawWidth, style: label),
          SizedBox(
            height: 32,
            child: Slider(
              key: const ValueKey('draw-width'),
              min: TelestratorController.minWidth,
              max: TelestratorController.maxWidth,
              value: controller.width,
              label: l10n.viewerDrawWidth,
              onChanged: (v) => controller.width = v,
            ),
          ),
        ]),
      ),
      Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l10n.viewerDrawOpacityValue(percent), key: const ValueKey('draw-opacity-label'), style: label),
          SizedBox(
            height: 32,
            child: Slider(
              key: const ValueKey('draw-opacity'),
              min: 0.1,
              max: 1,
              divisions: 18,
              value: controller.opacity,
              label: l10n.viewerDrawOpacityValue(percent),
              onChanged: (v) => controller.opacity = v,
            ),
          ),
        ]),
      ),
    ]);
  }
}

/// HSV sliders plus hex entry for a custom colour.
class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog({required this.initial});

  final Color initial;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial);
  late final TextEditingController _hex = TextEditingController(text: _hexOf(widget.initial));

  static String _hexOf(Color c) => (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _setHsv(HSVColor value) {
    setState(() => _hsv = value);
    _hex.text = _hexOf(value.toColor());
  }

  void _onHex(String text) {
    final clean = text.replaceAll('#', '').trim();
    if (clean.length != 6) return;
    final parsed = int.tryParse(clean, radix: 16);
    if (parsed == null) return;
    setState(() => _hsv = HSVColor.fromColor(Color(0xFF000000 | parsed)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = _hsv.toColor();
    return AlertDialog(
      title: Text(l10n.viewerDrawCustomColor),
      content: SizedBox(
        width: 320,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 44,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
          ),
          Slider(
            key: const ValueKey('draw-hue'),
            min: 0,
            max: 359.9,
            value: _hsv.hue,
            activeColor: HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(),
            onChanged: (v) => _setHsv(_hsv.withHue(v)),
          ),
          Slider(
            key: const ValueKey('draw-saturation'),
            value: _hsv.saturation,
            onChanged: (v) => _setHsv(_hsv.withSaturation(v)),
          ),
          Slider(
            key: const ValueKey('draw-value'),
            value: _hsv.value,
            onChanged: (v) => _setHsv(_hsv.withValue(v)),
          ),
          TextField(
            key: const ValueKey('draw-hex'),
            controller: _hex,
            maxLength: 7,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(prefixText: '#', labelText: l10n.viewerDrawHex, counterText: ''),
            onChanged: _onHex,
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        FilledButton(onPressed: () => Navigator.pop(context, color), child: Text(l10n.viewerDrawApply)),
      ],
    );
  }
}
