import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../viewer/tags/tags.dart';
import 'quick_tag.dart';

/// Saves a clip of [seconds] and returns the id of its request, or null when nothing was saved.
typedef QuickTagSave = FutureOr<String?> Function(int seconds);

/// Configurable pad of one-touch buttons ("Gol 10s", "Pérdida 15s"…) for the live screens.
/// Each button saves a clip of its own length and tags it; the same actions run from the
/// keyboard (digits, letters, Space for the normal Save), so a laptop or tablet with a keyboard
/// works like a tagging console.
class QuickTagPad extends ConsumerStatefulWidget {
  const QuickTagPad({super.key, required this.enabled, required this.onSave, this.onDefaultSave, this.grid = false});

  final bool enabled;
  final QuickTagSave onSave;

  /// The normal Save button's action, bound to the configured default key (Space).
  final VoidCallback? onDefaultSave;

  final bool grid;

  @override
  ConsumerState<QuickTagPad> createState() => _QuickTagPadState();
}

class _QuickTagPadState extends ConsumerState<QuickTagPad> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted || !widget.enabled) return false;
    final config = ref.read(quickTagProvider);
    if (!config.keyboardEnabled) return false;
    // Another screen on top (a dialog, the editor) or a text field in use keeps its keys.
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final focus = FocusManager.instance.primaryFocus;
    if (focus?.context?.widget is EditableText) return false;
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return false;
    }
    final shortcut = shortcutOfKey(character: event.character, keyLabel: event.logicalKey.keyLabel);
    if (shortcut == null) return false;
    if (shortcut == config.defaultKey && widget.onDefaultSave != null) {
      widget.onDefaultSave!();
      return true;
    }
    final button = buttonForShortcut(config.buttons, shortcut);
    if (button == null) return false;
    _trigger(button);
    return true;
  }

  Future<void> _trigger(QuickTagButton button) async {
    if (!widget.enabled) return;
    final requestId = await widget.onSave(button.seconds);
    if (requestId == null || !mounted) return;
    final tags = ref.read(tagsProvider);
    if (button.tagId != null && tags.any((t) => t.id == button.tagId)) {
      ref.read(clipTagsProvider.notifier).setMany(requestId, [button.tagId!]);
      // The button already tagged the clip: the post-save bar is not needed.
      ref.read(postSaveTagBarProvider.notifier).dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(quickTagProvider);
    final theme = Theme.of(context);
    return Padding(
      key: const Key('quicktag-pad'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.bolt, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Expanded(child: Text('Etiquetado rápido', style: theme.textTheme.labelLarge)),
          IconButton(
            key: const Key('quicktag-edit'),
            tooltip: 'Configurar botonera',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.tune),
            onPressed: () => showQuickTagEditor(context),
          ),
        ]),
        if (config.buttons.isEmpty)
          Text('Sin botones. Pulsa el icono de ajustes para añadir.', style: theme.textTheme.bodySmall)
        else if (widget.grid)
          Expanded(child: _PadGrid(buttons: config.buttons, showKey: config.keyboardEnabled, enabled: widget.enabled, onTrigger: _trigger))
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final b in config.buttons)
              _PadButton(
                key: Key('quicktag-${b.id}'),
                button: b,
                showKey: config.keyboardEnabled,
                onPressed: widget.enabled ? () => _trigger(b) : null,
              ),
          ]),
      ]),
    );
  }
}

/// Even grid that picks its column count from the width and its row height from the room left, so
/// every button stays on screen. It only scrolls when even the smallest buttons do not fit.
class _PadGrid extends StatelessWidget {
  const _PadGrid({required this.buttons, required this.showKey, required this.enabled, required this.onTrigger});

  final List<QuickTagButton> buttons;
  final bool showKey;
  final bool enabled;
  final void Function(QuickTagButton) onTrigger;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        const gap = 8.0;
        final columns = (c.maxWidth / 120).floor().clamp(2, 5);
        final rows = (buttons.length / columns).ceil();
        final fitted = (c.maxHeight - gap * (rows - 1)) / rows;
        final rowHeight = fitted.clamp(40.0, 96.0).toDouble();
        return GridView.builder(
          key: const Key('quicktag-grid'),
          padding: EdgeInsets.zero,
          itemCount: buttons.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: rowHeight,
          ),
          itemBuilder: (context, i) => _PadButton(
            key: Key('quicktag-${buttons[i].id}'),
            button: buttons[i],
            showKey: showKey,
            fill: true,
            onPressed: enabled ? () => onTrigger(buttons[i]) : null,
          ),
        );
      });
}

class _PadButton extends StatelessWidget {
  const _PadButton({super.key, required this.button, required this.showKey, required this.onPressed, this.fill = false});

  final QuickTagButton button;
  final bool showKey;
  final VoidCallback? onPressed;

  /// Stretch to the cell it is given (grid) instead of using the fixed minimum size.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final color = Color(button.color);
    final fg = ThemeData.estimateBrightnessForColor(color) == Brightness.dark ? Colors.white : Colors.black87;
    final shortcut = button.shortcut;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: fg,
        disabledBackgroundColor: color.withValues(alpha: .25),
        minimumSize: fill ? Size.zero : const Size(96, 52),
        padding: EdgeInsets.symmetric(horizontal: fill ? 8 : 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onPressed,
      child: _label(fg, shortcut),
    );
  }

  Widget _label(Color fg, String? shortcut) {
    final row = Row(mainAxisSize: MainAxisSize.min, children: [
        Text('${button.label} ${button.seconds}s', style: const TextStyle(fontWeight: FontWeight.w800)),
        if (showKey && shortcut != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              border: Border.all(color: fg.withValues(alpha: .7)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(shortcut == spaceShortcut ? '␣' : shortcut.toUpperCase(), style: const TextStyle(fontSize: 11)),
          ),
        ],
      ]);
    return fill ? FittedBox(fit: BoxFit.scaleDown, child: row) : row;
  }
}

/// Editor of the pad: buttons (name, colour, length, tag, key), templates and keyboard options.
Future<void> showQuickTagEditor(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (_) => const _QuickTagEditor(),
    );

class _QuickTagEditor extends ConsumerWidget {
  const _QuickTagEditor();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(quickTagProvider);
    final notifier = ref.read(quickTagProvider.notifier);
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      minChildSize: .4,
      maxChildSize: 1,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text('Botonera de etiquetado rápido',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Cada botón guarda un clip con su duración y le pone su etiqueta.',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          const _TemplatesSection(),
          const Divider(height: 28),
          for (final b in config.buttons) _ButtonEditor(key: ValueKey('quicktag-edit-${b.id}'), button: b),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const Key('quicktag-add'),
              onPressed: notifier.create,
              icon: const Icon(Icons.add),
              label: const Text('Añadir botón'),
            ),
          ),
          const Divider(height: 28),
          SwitchListTile(
            key: const Key('quicktag-keyboard'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Atajos de teclado'),
            subtitle: const Text('Teclas físicas en tablet u ordenador'),
            value: config.keyboardEnabled,
            onChanged: notifier.setKeyboardEnabled,
          ),
          Row(children: [
            const Expanded(child: Text('Tecla de «Guardar» normal')),
            DropdownButton<String?>(
              key: const Key('quicktag-default-key'),
              value: config.defaultKey,
              items: [
                const DropdownMenuItem(value: null, child: Text('Ninguna')),
                const DropdownMenuItem(value: spaceShortcut, child: Text('Espacio')),
                for (final k in quickTagShortcutKeys) DropdownMenuItem(value: k, child: Text(k.toUpperCase())),
              ],
              onChanged: notifier.setDefaultKey,
            ),
          ]),
        ],
      ),
    );
  }
}

class _ButtonEditor extends ConsumerStatefulWidget {
  const _ButtonEditor({super.key, required this.button});

  final QuickTagButton button;

  @override
  ConsumerState<_ButtonEditor> createState() => _ButtonEditorState();
}

class _ButtonEditorState extends ConsumerState<_ButtonEditor> {
  late final _name = TextEditingController(text: widget.button.label);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.button;
    final notifier = ref.read(quickTagProvider.notifier);
    final tags = ref.watch(tagsProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final taken = {
      for (final other in ref.watch(quickTagProvider).buttons)
        if (other.id != b.id && other.shortcut != null) other.shortcut!,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nombre', isDense: true, border: OutlineInputBorder()),
                onChanged: (v) => notifier.update(b.copyWith(label: v.trim().isEmpty ? b.label : v.trim())),
              ),
            ),
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => notifier.remove(b.id),
            ),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in tagPalette)
              GestureDetector(
                onTap: () => notifier.update(b.copyWith(color: c)),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: b.color == c ? theme.colorScheme.onSurface : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
              ),
          ]),
          Row(children: [
            Text('Duración: ${b.seconds} s'),
            Expanded(
              child: Slider(
                min: quickTagMinSeconds.toDouble(),
                max: quickTagMaxSeconds.toDouble(),
                divisions: quickTagMaxSeconds - quickTagMinSeconds,
                value: b.seconds.toDouble(),
                onChanged: (v) => notifier.update(b.copyWith(seconds: v.round())),
              ),
            ),
          ]),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String?>(
                initialValue: tags.any((t) => t.id == b.tagId) ? b.tagId : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Etiqueta', isDense: true, border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Sin etiqueta')),
                  for (final t in tags)
                    DropdownMenuItem(value: t.id, child: Text(t.label(l10n), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => notifier.update(v == null ? b.copyWith(clearTag: true) : b.copyWith(tagId: v)),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 120,
              child: DropdownButtonFormField<String?>(
                initialValue: b.shortcut,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tecla', isDense: true, border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem(value: null, child: Text('—')),
                  for (final k in quickTagShortcutKeys)
                    if (!taken.contains(k)) DropdownMenuItem(value: k, child: Text(k.toUpperCase())),
                ],
                onChanged: (v) => notifier.update(v == null ? b.copyWith(clearShortcut: true) : b.copyWith(shortcut: v)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _TemplatesSection extends ConsumerWidget {
  const _TemplatesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(quickTagProvider);
    final notifier = ref.read(quickTagProvider.notifier);
    final theme = Theme.of(context);
    Widget chip(QuickTagTemplate t, {bool custom = false}) => InputChip(
          key: Key('quicktag-template-${t.id}'),
          avatar: const Icon(Icons.dashboard_customize_outlined, size: 18),
          label: Text(t.name),
          onPressed: () => notifier.load(t),
          onDeleted: custom ? () => notifier.deleteTemplate(t.id) : null,
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Plantillas por categoría', style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      for (final category in QuickTagCategory.values) ...[
        Text(category.label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final t in builtInQuickTagTemplates.where((t) => t.category == category)) chip(t),
          for (final t in config.templates.where((t) => t.category == category)) chip(t, custom: true),
        ]),
        const SizedBox(height: 6),
      ],
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const Key('quicktag-save-template'),
          icon: const Icon(Icons.save_outlined),
          label: const Text('Guardar botonera como plantilla'),
          onPressed: () => _askTemplate(context, notifier),
        ),
      ),
    ]);
  }

  Future<void> _askTemplate(BuildContext context, QuickTagNotifier notifier) async {
    final name = TextEditingController();
    var category = QuickTagCategory.attack;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Guardar plantilla'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              key: const Key('quicktag-template-name'),
              controller: name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final c in QuickTagCategory.values)
                ChoiceChip(label: Text(c.label), selected: c == category, onSelected: (_) => setState(() => category = c)),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );
    if (ok == true) notifier.saveTemplate(name.text, category);
    name.dispose();
  }
}
