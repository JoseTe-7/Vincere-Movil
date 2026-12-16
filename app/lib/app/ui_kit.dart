import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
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

/// 1 px hairline between flat list rows (theme `outlineVariant`).
class FlatDivider extends StatelessWidget {
  const FlatDivider({super.key, this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) => Divider(
        height: 1,
        thickness: 1,
        indent: indent,
        color: Theme.of(context).colorScheme.outlineVariant,
      );
}

/// Flat list row without card, box or circle: bare [leading] (or [icon]), title, a meta line whose
/// [meta] parts are joined by a subtle " · ", optional [extra] content and [trailing]. At least
/// 56 dp tall (hit area >= 44 dp) and safe under large text scales.
class FlatListRow extends StatelessWidget {
  const FlatListRow({
    super.key,
    required this.title,
    this.meta = const [],
    this.icon,
    this.leading,
    this.extra,
    this.trailing,
    this.onTap,
    this.titleMaxLines = 2,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  final String title;
  final List<String> meta;
  final IconData? icon;

  /// Overrides [icon] (e.g. a small content thumbnail).
  final Widget? leading;
  final Widget? extra;
  final Widget? trailing;
  final VoidCallback? onTap;
  final int titleMaxLines;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final metaStyle = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final lead = leading ?? (icon == null ? null : Icon(icon, size: 24, color: scheme.onSurfaceVariant));
    final parts = [
      for (final m in meta)
        if (m.isNotEmpty) m,
    ];
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: padding,
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            if (lead != null) ...[lead, const SizedBox(width: 14)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(
                  title,
                  maxLines: titleMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (parts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(children: [
                        for (var i = 0; i < parts.length; i++) ...[
                          if (i > 0)
                            TextSpan(text: ' · ', style: TextStyle(color: scheme.outline)),
                          TextSpan(text: parts[i]),
                        ],
                      ]),
                      style: metaStyle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                if (extra != null) Padding(padding: const EdgeInsets.only(top: 4), child: extra),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ]),
        ),
      ),
    );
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

/// How a [ToolbarFilter] behaves: a toggle [chip] or a [menu] that opens a picker (shows a chevron).
enum ToolbarFilterKind { chip, menu }

/// One chip of [LibraryToolbar]'s filter row. [key] lands on the tappable chip.
class ToolbarFilter {
  const ToolbarFilter({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.count,
    this.key,
    this.kind = ToolbarFilterKind.chip,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? iconColor;
  final int? count;
  final Key? key;
  final ToolbarFilterKind kind;
}

/// One 44x44 icon action of [LibraryToolbar]. A null [onPressed] disables it; [busy] swaps the
/// icon for a spinner and disables it.
class ToolbarAction {
  const ToolbarAction({required this.icon, required this.tooltip, required this.onPressed, this.key, this.busy = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Key? key;
  final bool busy;

  bool get enabled => onPressed != null && !busy;
}

/// Search field of [LibraryToolbar]: hint only (no floating label), clear button while not empty.
class LibrarySearch {
  const LibrarySearch({
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.key,
    this.clearTooltip,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final Key? key;
  final String? clearTooltip;
}

/// Contextual state of [LibraryToolbar]: replaces the search/actions row with a counter and the
/// actions that apply to the selection.
class ToolbarSelection {
  const ToolbarSelection({required this.label, required this.actions, required this.onClear, this.clearTooltip});

  final String label;
  final List<ToolbarAction> actions;
  final VoidCallback onClear;
  final String? clearTooltip;
}

/// Single toolbar for the library tabs: optional search (44 dp), icon actions (44x44, the extra
/// ones go to a "more" sheet) and a horizontally scrollable row of filters (36 dp chips, 44 dp hit
/// area). 16/8 padding, radius [kControlRadius] / [kChipRadius], 160 ms easeOutCubic.
///
/// With [maxVisibleActions] = 3, up to three actions are shown; with more, only the first
/// `max - 1` stay visible and the rest move to the "more" button (key `toolbar-more`).
class LibraryToolbar extends StatelessWidget {
  const LibraryToolbar({
    super.key,
    this.search,
    this.filters = const [],
    this.actions = const [],
    this.maxVisibleActions = 3,
    this.selection,
    this.moreLabel,
  });

  final LibrarySearch? search;
  final List<ToolbarFilter> filters;
  final List<ToolbarAction> actions;
  final int maxVisibleActions;
  final ToolbarSelection? selection;
  /// Tooltip of the overflow button; defaults to the localized "more actions".
  final String? moreLabel;

  static const double kHeight = 44;
  static const Duration kDuration = Duration(milliseconds: 160);

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final rowHeight = scaler.scale(kHeight) < kHeight ? kHeight : scaler.scale(kHeight);
    final sel = selection;
    final Widget? top = sel != null
        ? _selectionRow(context, sel)
        : (search != null || actions.isNotEmpty ? _mainRow(context) : null);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (top != null)
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, filters.isEmpty ? 8 : 0),
          child: AnimatedSwitcher(
            duration: kDuration,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: KeyedSubtree(key: ValueKey(sel != null ? 'toolbar-selection' : 'toolbar-main'), child: top),
          ),
        ),
      if (filters.isNotEmpty)
        SizedBox(
          key: const ValueKey('toolbar-filters'),
          height: rowHeight + (top == null ? 16 : 8),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(16, top == null ? 8 : 0, 16, 8),
            itemCount: filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _ToolbarChip(key: filters[i].key, filter: filters[i], height: rowHeight),
          ),
        ),
    ]);
  }

  Widget _mainRow(BuildContext context) {
    return Row(children: [
      if (search != null)
        Expanded(child: _SearchField(search: search!))
      else
        const Spacer(),
      if (actions.isNotEmpty) ...[
        if (search != null) const SizedBox(width: 4),
        ..._actionButtons(context, actions),
      ],
    ]);
  }

  Widget _selectionRow(BuildContext context, ToolbarSelection sel) {
    final theme = Theme.of(context);
    return Row(children: [
      ToolbarIconButton(
        action: ToolbarAction(
          key: const ValueKey('toolbar-selection-clear'),
          icon: Icons.close_rounded,
          tooltip: sel.clearTooltip ?? MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: sel.onClear,
        ),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Semantics(
          liveRegion: true,
          child: Text(sel.label,
              key: const ValueKey('toolbar-selection-count'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        ),
      ),
      ..._actionButtons(context, sel.actions),
    ]);
  }

  List<Widget> _actionButtons(BuildContext context, List<ToolbarAction> list) {
    final max = maxVisibleActions < 1 ? 1 : maxVisibleActions;
    final overflow = list.length > max;
    final visible = overflow ? list.take(max - 1).toList() : list;
    final hidden = overflow ? list.skip(max - 1).toList() : const <ToolbarAction>[];
    return [
      for (final a in visible) ToolbarIconButton(action: a),
      if (hidden.isNotEmpty)
        ToolbarIconButton(
          action: ToolbarAction(
            key: const ValueKey('toolbar-more'),
            icon: Icons.more_horiz_rounded,
            tooltip: moreLabel ?? AppLocalizations.of(context).toolbarMore,
            onPressed: hidden.any((a) => a.enabled)
                ? () async {
                    final index = await showActionSheet<int>(
                      context,
                      items: [
                        for (var i = 0; i < hidden.length; i++)
                          if (hidden[i].enabled) ActionSheetItem(label: hidden[i].tooltip, icon: hidden[i].icon, value: i),
                      ],
                    );
                    if (index != null) hidden[index].onPressed?.call();
                  }
                : null,
          ),
        ),
    ];
  }
}

/// 44x44 icon button with the toolbar action style (24 dp icon, [kControlRadius], haptic, busy spinner).
class ToolbarIconButton extends StatelessWidget {
  const ToolbarIconButton({super.key, required this.action});

  final ToolbarAction action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      key: action.key,
      tooltip: action.tooltip,
      iconSize: 24,
      color: scheme.onSurface,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(LibraryToolbar.kHeight),
        minimumSize: const Size.square(LibraryToolbar.kHeight),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kControlRadius)),
      ),
      onPressed: action.enabled
          ? () {
              HapticFeedback.selectionClick();
              action.onPressed!();
            }
          : null,
      icon: AnimatedSwitcher(
        duration: LibraryToolbar.kDuration,
        switchInCurve: Curves.easeOutCubic,
        child: action.busy
            ? SizedBox.square(
                key: const ValueKey('busy'),
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
              )
            : Icon(action.icon, key: const ValueKey('icon')),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.search});

  final LibrarySearch search;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(kControlRadius);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: color, width: width));
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: search.controller,
      builder: (context, value, _) => TextField(
        key: search.key,
        controller: search.controller,
        textInputAction: TextInputAction.search,
        onChanged: search.onChanged,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: scheme.surfaceContainer,
          hintText: search.hint,
          constraints: const BoxConstraints(minHeight: LibraryToolbar.kHeight),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: scheme.onSurfaceVariant),
          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: LibraryToolbar.kHeight),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: search.clearTooltip,
                  iconSize: 20,
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(LibraryToolbar.kHeight),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    search.controller.clear();
                    search.onChanged('');
                  },
                ),
          suffixIconConstraints: const BoxConstraints(minWidth: LibraryToolbar.kHeight, minHeight: LibraryToolbar.kHeight),
          border: border(Colors.transparent),
          enabledBorder: border(Colors.transparent),
          focusedBorder: border(scheme.primary, 1.5),
        ),
      ),
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  const _ToolbarChip({super.key, required this.filter, required this.height});

  final ToolbarFilter filter;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = filter.selected;
    final fg = selected ? scheme.onSecondaryContainer : scheme.onSurface;
    final radius = BorderRadius.circular(kChipRadius);
    final label = filter.count == null ? filter.label : '${filter.label} (${filter.count})';
    void tap() {
      HapticFeedback.selectionClick();
      filter.onTap!();
    }

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      enabled: filter.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: filter.onTap == null ? null : tap,
        child: SizedBox(
          height: height,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240, minHeight: 36),
              child: Material(
                animationDuration: LibraryToolbar.kDuration,
                color: selected ? scheme.secondaryContainer : scheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(borderRadius: radius),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: filter.onTap == null ? null : tap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (filter.icon != null) ...[
                        Icon(filter.icon, size: 18, color: filter.iconColor ?? (selected ? fg : scheme.primary)),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w600)),
                      ),
                      if (filter.kind == ToolbarFilterKind.menu) ...[
                        const SizedBox(width: 2),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: scheme.onSurfaceVariant),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One entry of [LibraryScopeBar]. [key] lands on the tappable area.
class ScopeBarItem {
  const ScopeBarItem({required this.label, required this.onTap, this.selected = false, this.icon, this.key});

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final IconData? icon;
  final Key? key;
}

/// Flat segmented control without boxes: text entries with a 2 px indicator under the selected
/// one, 48 dp tall, scrolling sideways when they do not fit (large text, narrow phones).
class LibraryScopeBar extends StatelessWidget {
  const LibraryScopeBar({super.key, required this.items});

  final List<ScopeBarItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(children: [
        for (final item in items)
          Semantics(
            button: true,
            selected: item.selected,
            label: item.label,
            excludeSemantics: true,
            child: InkWell(
              key: item.key,
              borderRadius: BorderRadius.circular(kChipRadius),
              onTap: () {
                HapticFeedback.selectionClick();
                item.onTap();
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: IntrinsicWidth(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (item.icon != null) ...[
                            Icon(item.icon, size: 18, color: scheme.onSurfaceVariant),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            item.label,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: item.selected ? FontWeight.w700 : FontWeight.w500,
                              color: item.selected ? scheme.primary : scheme.onSurfaceVariant,
                            ),
                          ),
                        ]),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        curve: Curves.easeOutCubic,
                        height: 2,
                        color: item.selected ? scheme.primary : scheme.primary.withValues(alpha: 0),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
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
