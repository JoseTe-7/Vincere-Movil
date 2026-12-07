import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vincere_handball/app/theme.dart';

import '../../l10n/app_localizations.dart';
import '../viewer/clips/clip_visual_options.dart' show showClipColorPickerDialog;
import 'settings_providers.dart';

String _tr(BuildContext context, String es, String en) =>
    Localizations.localeOf(context).languageCode == 'en' ? en : es;

/// Appearance selector: four live-preview cards (System, Light, Dark, Vincere blue) and an
/// accent-colour row. Both apply at once and are persisted by [appearanceProvider].
class AppearancePicker extends ConsumerWidget {
  const AppearancePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final labels = {
      AppearanceStyle.system: l10n.settingsSystem,
      AppearanceStyle.light: l10n.settingsThemeLight,
      AppearanceStyle.dark: l10n.settingsThemeDark,
      AppearanceStyle.vincere: _tr(context, 'Azul Vincere', 'Vincere blue'),
    };
    final accent = settings.accentColor;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(
        key: const ValueKey('settings-theme'),
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final style in AppearanceStyle.values)
            _ThemeCard(
              key: ValueKey('settings-theme-${style.name}'),
              style: style,
              label: labels[style]!,
              accent: accent,
              selected: settings.style == style,
              onTap: () => notifier.setStyle(style),
            ),
        ],
      ),
      const SizedBox(height: 18),
      Text(_tr(context, 'Color de acento', 'Accent colour'), style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 2),
      Text(
        _tr(
          context,
          'Botones, selecciones y resaltados. Se ajusta solo para mantener el contraste en cada tema.',
          'Buttons, selections and highlights. It adjusts itself to keep contrast in every theme.',
        ),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 10),
      _AccentRow(
        accent: accent,
        onSelected: notifier.setAccent,
      ),
    ]);
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    super.key,
    required this.style,
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AppearanceStyle style;
  final String label;
  final Color? accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 132,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? scheme.secondaryContainer : scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: style == AppearanceStyle.system
                        ? LayoutBuilder(
                            builder: (context, box) => Row(children: [
                              _half(box.maxWidth, box.maxHeight, AppTheme.light(accent: accent), left: true),
                              _half(box.maxWidth, box.maxHeight, AppTheme.dark(accent: accent), left: false),
                            ]),
                          )
                        : _MiniScreen(theme: AppTheme.forStyle(style, Brightness.dark, accent: accent)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (selected) ...[
                    Icon(Icons.check_circle, size: 16, color: scheme.primary),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// One half of the System preview: the full mini screen cropped to its left or right side.
  Widget _half(double width, double height, ThemeData theme, {required bool left}) => SizedBox(
        width: width / 2,
        height: height,
        child: ClipRect(
          child: OverflowBox(
            alignment: left ? Alignment.centerLeft : Alignment.centerRight,
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            child: _MiniScreen(theme: theme),
          ),
        ),
      );
}

/// A miniature screen (background, app bar, card with text lines and an accent button) painted
/// with a theme's real colours, so the preview is exactly what the app will look like.
class _MiniScreen extends StatelessWidget {
  const _MiniScreen({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final palette = theme.extension<VincerePalette>()!;
    final scheme = theme.colorScheme;
    Widget line(double factor, Color color, {double height = 4}) => FractionallySizedBox(
          widthFactor: factor,
          alignment: Alignment.centerLeft,
          child: Container(height: height, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.backgroundColors,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          line(.42, scheme.onSurface, height: 5),
          const SizedBox(height: 6),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  line(.8, scheme.onSurface),
                  const SizedBox(height: 4),
                  line(.55, scheme.onSurfaceVariant),
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: 26,
                      height: 9,
                      decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _AccentRow extends StatelessWidget {
  const _AccentRow({required this.accent, required this.onSelected});

  final Color? accent;
  final ValueChanged<Color?> onSelected;

  static bool _same(Color? a, Color b) => a != null && (a.toARGB32() & 0xFFFFFF) == (b.toARGB32() & 0xFFFFFF);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isPreset = accent != null && AppTheme.accentPresets.any((c) => _same(accent, c));
    final custom = accent != null && !isPreset;

    Widget dot({
      required Key key,
      required String tooltip,
      required Color fill,
      required bool selected,
      required VoidCallback onTap,
      IconData? icon,
    }) {
      final onFill = ThemeData.estimateBrightnessForColor(fill) == Brightness.dark ? Colors.white : Colors.black87;
      return Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          selected: selected,
          label: tooltip,
          child: InkResponse(
            key: key,
            onTap: onTap,
            radius: 26,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.onSurface : scheme.outlineVariant,
                  width: selected ? 3 : 1,
                ),
              ),
              child: selected
                  ? Icon(Icons.check, size: 20, color: onFill)
                  : (icon == null ? null : Icon(icon, size: 18, color: onFill)),
            ),
          ),
        ),
      );
    }

    return Wrap(spacing: 10, runSpacing: 10, children: [
      dot(
        key: const ValueKey('settings-accent-default'),
        tooltip: _tr(context, 'Predeterminado', 'Default'),
        fill: scheme.surfaceContainerHighest,
        selected: accent == null,
        icon: Icons.restart_alt_rounded,
        onTap: () => onSelected(null),
      ),
      for (final color in AppTheme.accentPresets)
        dot(
          key: ValueKey('settings-accent-${(color.toARGB32() & 0xFFFFFF).toRadixString(16)}'),
          tooltip: '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
          fill: color,
          selected: _same(accent, color),
          onTap: () => onSelected(color),
        ),
      dot(
        key: const ValueKey('settings-accent-custom'),
        tooltip: _tr(context, 'Color personalizado', 'Custom colour'),
        fill: custom ? accent! : scheme.surfaceContainerHighest,
        selected: custom,
        icon: Icons.palette_outlined,
        onTap: () async {
          final picked = await showClipColorPickerDialog(
            context,
            initialColor: accent?.toARGB32() ?? AppTheme.accentPresets.first.toARGB32(),
            title: _tr(context, 'Color de acento', 'Accent colour'),
          );
          if (picked != null) onSelected(picked);
        },
      ),
    ]);
  }
}
