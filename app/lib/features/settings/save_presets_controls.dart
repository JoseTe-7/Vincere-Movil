import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../viewer/clips/save_presets.dart';
import 'settings_providers.dart';

/// The three save settings of the tagging console, drawn as one "clip anatomy" instead of plain
/// chips and a slider:
///
/// * a digital readout with a stepped slider for the default length (how much is saved *before* the
///   tap),
/// * numbered pad tiles to pick the quick buttons (up to [SavePresets.maxQuick]),
/// * a segmented seconds dial for the tail kept *after* the tap (the post-roll),
/// * and a timeline strip that shows all of it together.
class SavePresetsControls extends ConsumerWidget {
  const SavePresetsControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presets = ref.watch(savePresetsProvider);
    final notifier = ref.read(savePresetsProvider.notifier);
    final theme = Theme.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _ClipTimeline(before: presets.defaultSeconds, after: presets.postSeconds),
      const SizedBox(height: 20),
      const _Caption(icon: Icons.history_rounded, title: 'Duración por defecto', hint: 'Lo que se guarda al pulsar el botón grande.'),
      const SizedBox(height: 8),
      _DurationDial(
        key: const ValueKey('settings-default'),
        value: presets.defaultSeconds,
        onChanged: notifier.setDefault,
      ),
      const SizedBox(height: 22),
      _Caption(
        icon: Icons.touch_app_rounded,
        title: 'Botones rápidos',
        hint: 'Hasta ${SavePresets.maxQuick}. Guardan al instante con su propia duración.',
        trailing: '${presets.quickSeconds.length}/${SavePresets.maxQuick}',
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final s in SavePresets.durationOptions)
          _PadTile(
            key: ValueKey('settings-quick-$s'),
            seconds: s,
            order: presets.quickSeconds.indexOf(s) + 1,
            // Keep 1 to maxQuick: the last one can't be removed, a 4th can't be added.
            enabled: presets.quickSeconds.contains(s)
                ? presets.quickSeconds.length > 1
                : presets.quickSeconds.length < SavePresets.maxQuick,
            onTap: () => notifier.toggleQuick(s),
          ),
      ]),
      const SizedBox(height: 22),
      const _Caption(
        icon: Icons.fast_forward_rounded,
        title: 'Imagen posterior',
        hint: 'Segundos que se siguen grabando después de pulsar.',
      ),
      const SizedBox(height: 10),
      _SecondsDial(
        key: const ValueKey('settings-post'),
        value: presets.postSeconds,
        max: SavePresets.maxPostSeconds,
        onChanged: notifier.setPost,
      ),
      const SizedBox(height: 8),
      Text(
        presets.postSeconds == 0
            ? 'Sin cola: el clip termina justo en el instante de la pulsación.'
            : 'El clip incluye ${presets.postSeconds} s después de pulsar.',
        style: theme.textTheme.bodySmall,
      ),
    ]);
  }
}

class _Caption extends StatelessWidget {
  const _Caption({required this.icon, required this.title, required this.hint, this.trailing});

  final IconData icon;
  final String title;
  final String hint;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 20, color: theme.colorScheme.primary),
      const SizedBox(width: 8),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          Text(hint, style: theme.textTheme.bodySmall),
        ]),
      ),
      if (trailing != null)
        Text(trailing!, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
    ]);
  }
}

/// A bar shaped like the saved clip: the long part before the tap, a marker, the short tail after.
class _ClipTimeline extends StatelessWidget {
  const _ClipTimeline({required this.before, required this.after});

  final int before;
  final int after;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      key: const ValueKey('settings-clip-timeline'),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(
              '${before + after}',
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
                height: 1,
              ),
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('s por clip', style: theme.textTheme.titleSmall),
            ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 26,
            child: Row(children: [
              Expanded(
                flex: before,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.horizontal(left: const Radius.circular(8), right: Radius.circular(after == 0 ? 8 : 0)),
                  ),
                  child: Center(
                    child: Text('−$before s', style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
              ),
              Container(width: 3, color: scheme.onSurface),
              if (after > 0)
                Expanded(
                  flex: after,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.tertiary,
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('+$after', style: TextStyle(color: scheme.onTertiary, fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('antes', style: theme.textTheme.labelSmall),
            Text('pulsación', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text('después', style: theme.textTheme.labelSmall),
          ]),
        ]),
      ),
    );
  }
}

/// Stepped slider over [SavePresets.durationOptions] with a big digital readout.
class _DurationDial extends StatelessWidget {
  const _DurationDial({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = SavePresets.durationOptions;
    final index = options.indexOf(value).clamp(0, options.length - 1);
    return Row(children: [
      SizedBox(
        width: 84,
        child: Semantics(
          label: 'Duración por defecto: $value segundos',
          excludeSemantics: true,
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '$value',
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              TextSpan(text: ' s', style: theme.textTheme.titleMedium),
            ]),
          ),
        ),
      ),
      Expanded(
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(trackHeight: 10, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13)),
          child: Slider(
            min: 0,
            max: (options.length - 1).toDouble(),
            divisions: options.length - 1,
            value: index.toDouble(),
            label: '${options[index]} s',
            semanticFormatterCallback: (v) => '${options[v.round()]} segundos',
            onChanged: (v) {
              final next = options[v.round()];
              if (next != value) {
                HapticFeedback.selectionClick();
                onChanged(next);
              }
            },
          ),
        ),
      ),
    ]);
  }
}

/// Square pad tile for one quick duration; shows its order (1–3) when it is on the console.
class _PadTile extends StatelessWidget {
  const _PadTile({super.key, required this.seconds, required this.order, required this.enabled, required this.onTap});

  final int seconds;
  final int order;
  final bool enabled;
  final VoidCallback onTap;

  bool get selected => order > 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: '$seconds segundos${selected ? ', botón rápido $order' : ''}',
      child: Opacity(
        opacity: enabled || selected ? 1 : .4,
        child: Material(
          color: selected ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: SizedBox(
              width: 72,
              height: 72,
              child: Stack(children: [
                Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.bolt_rounded, size: 18, color: fg.withValues(alpha: .8)),
                    Text('$seconds s', style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 17)),
                  ]),
                ),
                if (selected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: scheme.onPrimary,
                      child: Text('$order', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w900, fontSize: 11)),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented dial 0…[max] seconds: one shared track, a highlighted cell.
class _SecondsDial extends StatelessWidget {
  const _SecondsDial({super.key, required this.value, required this.max, required this.onChanged});

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(children: [
          for (var s = 0; s <= max; s++)
            Expanded(
              child: Semantics(
                button: true,
                selected: s == value,
                label: s == 0 ? 'Sin imagen posterior' : '$s segundos de imagen posterior',
                child: GestureDetector(
                  key: ValueKey('settings-post-$s'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (s != value) HapticFeedback.selectionClick();
                    onChanged(s);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s == value ? scheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      s == 0 ? 'OFF' : '+$s s',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: s == value ? scheme.onPrimary : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
