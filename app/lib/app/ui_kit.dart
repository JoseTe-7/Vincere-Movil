import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Shared Apple-HIG style building blocks: grouped lists, section headers and bottom sheets.
/// Colours always come from the active theme so Claro, Oscuro and Azul Vincere stay coherent.

const double kGroupRadius = 16;

/// Radius of inputs, picker fields and compact controls.
const double kControlRadius = 12;

/// Radius of quick-action chips.
const double kChipRadius = 10;

/// Small uppercase-free caption above a grouped section. [SectionHeader.editorial] is the larger
/// titleMedium variant with an optional [trailing] widget (e.g. a "see all" button).
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key})
      : editorial = false,
        trailing = null;

  const SectionHeader.editorial(this.title, {super.key, this.trailing}) : editorial = true;

  final String title;
  final bool editorial;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (editorial) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 12, 8),
        child: Row(children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
          ?trailing,
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          letterSpacing: .2,
        ),
      ),
    );
  }
}

/// Flat list row (no card): 40 dp icon well, title, optional subtitle/trailing and a 1 px divider.
class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.divider = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              if (icon != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(kControlRadius),
                  ),
                  child: Icon(icon, size: 22, color: scheme.primary),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ),
                ]),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), trailing!],
            ]),
          ),
        ),
      ),
      if (divider) Divider(height: 1, thickness: 1, indent: icon != null ? 70 : 16, color: theme.dividerColor),
    ]);
  }
}

/// Compact action chip: 20 dp icon + label, at least 44 dp tall, radius [kChipRadius].
class QuickActionChip extends StatelessWidget {
  const QuickActionChip({super.key, required this.icon, required this.label, required this.onTap, this.selected = false});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onSecondaryContainer : scheme.onSurface;
    final radius = BorderRadius.circular(kChipRadius);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? scheme.secondaryContainer : scheme.surfaceContainerHigh,
              borderRadius: radius,
              border: Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 20, color: selected ? fg : scheme.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Rounded container whose [children] are separated by inset hairlines (iOS inset-grouped list).
class GroupedSection extends StatelessWidget {
  const GroupedSection({super.key, required this.children, this.header, this.footer});

  final List<Widget> children;
  final String? header;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(height: 1, thickness: 1, indent: 16, color: theme.dividerColor));
      rows.add(children[i]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (header != null) SectionHeader(header!),
      Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kGroupRadius),
          side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: .6)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
      ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text(footer!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
    ]);
  }
}

/// Row of a [GroupedSection]: leading icon well, title/subtitle, optional trailing, 56 dp minimum.
class GroupedTile extends StatelessWidget {
  const GroupedTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.chevron = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            if (icon != null) ...[
              Icon(icon, size: 24, color: scheme.primary),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
            if (chevron) Icon(Icons.chevron_right_rounded, color: scheme.outline),
          ]),
        ),
      ),
    );
  }
}

/// Modal bottom sheet with a drag handle and rounded top corners; content is scrollable.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom + 8),
        child: builder(ctx),
      ),
    ),
  );
}

/// One option of [showAppPicker] / [PickerField].
class PickerItem<T> {
  const PickerItem({required this.value, required this.label, this.subtitle, this.icon});
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
}

/// Outcome of [showAppPicker]. The picker returns null when cancelled; a non-null result with a
/// null [value] means the user chose the "none" row.
class PickerResult<T> {
  const PickerResult(this.value);
  final T? value;
}

/// Searchable single-choice sheet on top of [showAppSheet]: handle, title, optional search field,
/// 56 dp rows with a trailing check on [selected], 1 px dividers and a 0.7 screen-height cap.
///
/// - [searchable]: forces the search field; otherwise it appears above 8 items.
/// - [noneLabel]: adds a first row that resolves to `PickerResult(null)`.
/// - [onCreate]: shows a "create" row (label [createLabel]) with the typed text; when it returns a
///   non-null value the picker closes with it, null keeps the sheet open.
Future<PickerResult<T>?> showAppPicker<T>(
  BuildContext context, {
  required String title,
  required List<PickerItem<T>> items,
  T? selected,
  bool searchable = false,
  Future<T?> Function(String query)? onCreate,
  String createLabel = 'Crear',
  String? noneLabel,
  String searchHint = 'Buscar',
  String emptyLabel = 'Sin resultados',
}) {
  return showAppSheet<PickerResult<T>>(
    context,
    builder: (ctx) => _PickerBody<T>(
      title: title,
      items: items,
      selected: selected,
      showSearch: searchable || items.length > 8,
      onCreate: onCreate,
      createLabel: createLabel,
      noneLabel: noneLabel,
      searchHint: searchHint,
      emptyLabel: emptyLabel,
    ),
  );
}

class _PickerBody<T> extends StatefulWidget {
  const _PickerBody({
    required this.title,
    required this.items,
    required this.selected,
    required this.showSearch,
    required this.onCreate,
    required this.createLabel,
    required this.noneLabel,
    required this.searchHint,
    required this.emptyLabel,
  });

  final String title;
  final List<PickerItem<T>> items;
  final T? selected;
  final bool showSearch;
  final Future<T?> Function(String query)? onCreate;
  final String createLabel;
  final String? noneLabel;
  final String searchHint;
  final String emptyLabel;

  @override
  State<_PickerBody<T>> createState() => _PickerBodyState<T>();
}

class _PickerBodyState<T> extends State<_PickerBody<T>> {
  String _query = '';

  void _pick(T? value) {
    HapticFeedback.selectionClick();
    Navigator.pop(context, PickerResult<T>(value));
  }

  Future<void> _create() async {
    final created = await widget.onCreate!(_query.trim());
    if (created != null && mounted) _pick(created);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.of(context);
    final maxHeight = (media.size.height - media.viewInsets.bottom) * 0.7;
    final q = _query.trim().toLowerCase();
    final filtered = [
      for (final i in widget.items)
        if (q.isEmpty || i.label.toLowerCase().contains(q) || (i.subtitle?.toLowerCase().contains(q) ?? false)) i,
    ];
    final rows = <Widget>[
      if (widget.noneLabel != null && q.isEmpty)
        _row(theme, label: widget.noneLabel!, selected: widget.selected == null, onTap: () => _pick(null)),
      for (final i in filtered)
        _row(theme,
            label: i.label,
            subtitle: i.subtitle,
            icon: i.icon,
            selected: widget.selected != null && i.value == widget.selected,
            onTap: () => _pick(i.value)),
      if (widget.onCreate != null)
        _row(theme,
            label: q.isEmpty ? widget.createLabel : '${widget.createLabel} "${_query.trim()}"',
            icon: Icons.add_rounded,
            accent: true,
            onTap: _create),
    ];
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Semantics(
            header: true,
            child: Text(widget.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ),
        if (widget.showSearch)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius)),
              ),
            ),
          ),
        Divider(height: 1, thickness: 1, color: theme.dividerColor),
        Flexible(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: rows.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(widget.emptyLabel, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => Divider(height: 1, thickness: 1, indent: 24, color: theme.dividerColor),
                    itemBuilder: (_, i) => rows[i],
                  ),
          ),
        ),
      ]),
    );
  }

  Widget _row(
    ThemeData theme, {
    required String label,
    String? subtitle,
    IconData? icon,
    bool selected = false,
    bool accent = false,
    required VoidCallback onTap,
  }) {
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          color: selected ? scheme.primary.withValues(alpha: .08) : Colors.transparent,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(children: [
            if (icon != null) ...[
              Icon(icon, size: 24, color: accent || selected ? scheme.primary : scheme.onSurfaceVariant),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: accent ? scheme.primary : null,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
              ]),
            ),
            if (selected) Icon(Icons.check_rounded, size: 24, color: scheme.primary),
          ]),
        ),
      ),
    );
  }
}

/// Input-like field that opens [showAppPicker]: small [label], current value, unfold icon,
/// at least 48 dp tall, radius [kControlRadius]. [onChanged] gets the chosen value (null = none).
class PickerField<T> extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.selected,
    this.title,
    this.placeholder = 'Seleccionar',
    this.searchable = false,
    this.onCreate,
    this.createLabel = 'Crear',
    this.noneLabel,
    this.enabled = true,
  });

  final String label;
  final List<PickerItem<T>> items;
  final T? selected;
  final ValueChanged<T?> onChanged;

  /// Sheet title; defaults to [label].
  final String? title;
  final String placeholder;
  final bool searchable;
  final Future<T?> Function(String query)? onCreate;
  final String createLabel;
  final String? noneLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String? current;
    if (selected != null) {
      for (final i in items) {
        if (i.value == selected) current = i.label;
      }
    }
    final hasValue = current != null;
    final shown = current ?? (selected == null ? (noneLabel ?? placeholder) : placeholder);
    final radius = BorderRadius.circular(kControlRadius);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      value: shown,
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () async {
                  final result = await showAppPicker<T>(
                    context,
                    title: title ?? label,
                    items: items,
                    selected: selected,
                    searchable: searchable,
                    onCreate: onCreate,
                    createLabel: createLabel,
                    noneLabel: noneLabel,
                  );
                  if (result != null) onChanged(result.value);
                }
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(label, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: hasValue ? null : scheme.onSurfaceVariant,
                      ),
                    ),
                  ]),
                ),
                Icon(Icons.unfold_more_rounded, color: scheme.onSurfaceVariant),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of [showActionSheet].
class ActionSheetItem<T> {
  const ActionSheetItem({required this.label, required this.icon, required this.value, this.destructive = false});
  final String label;
  final IconData icon;

  /// Returned by [showActionSheet] once the sheet has closed.
  final T value;
  final bool destructive;
}

/// Bottom action sheet: w600 title, rows of at least 56 dp, theme drag handle, safe area and a
/// trailing cancel row. Resolves to the chosen item's value, or null when cancelled/dismissed.
Future<T?> showActionSheet<T>(
  BuildContext context, {
  String? title,
  required List<ActionSheetItem<T>> items,
  String? cancelLabel,
}) {
  return showAppSheet<T>(
    context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;
      final palette = VincerePalette.of(ctx);
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
        for (final item in items)
          InkWell(
            onTap: () => Navigator.pop(ctx, item.value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(children: [
                  Icon(item.icon, size: 24, color: item.destructive ? palette.danger : scheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      item.label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: item.destructive ? palette.danger : null,
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        InkWell(
          onTap: () => Navigator.pop(ctx),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Center(
              child: Text(cancelLabel ?? MaterialLocalizations.of(ctx).cancelButtonLabel,
                  style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ]);
    },
  );
}

/// Unified dialog: Cancelar TextButton + primary FilledButton. Returns true when confirmed.
/// [danger] paints the confirm button with the semantic destructive colour.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  Widget? content,
  required String confirmLabel,
  String? cancelLabel,
  bool danger = false,
  Key? confirmKey,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      content: content ?? (message == null ? null : Text(message)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel ?? MaterialLocalizations.of(ctx).cancelButtonLabel)),
        FilledButton(
          key: confirmKey,
          style: danger
              ? FilledButton.styleFrom(backgroundColor: VincerePalette.of(ctx).danger, foregroundColor: VincerePalette.of(ctx).onDanger)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Body of a long form shown with [showAppSheet]: w600 title, [child] fields on the 8/12/16/24
/// spacing scale and one full-width primary action (null [onSubmit] disables it).
class FormSheetBody extends StatelessWidget {
  const FormSheetBody({
    super.key,
    required this.title,
    required this.child,
    required this.actionLabel,
    required this.onSubmit,
    this.actionKey,
  });

  final String title;
  final Widget child;
  final String actionLabel;
  final VoidCallback? onSubmit;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        child,
        const SizedBox(height: 24),
        FilledButton(key: actionKey, onPressed: onSubmit, child: Text(actionLabel)),
      ]),
    );
  }
}
