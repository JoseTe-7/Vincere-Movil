import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'navigation_leading.dart';

/// How much of the brand a [VincereAppBar] shows.
enum BrandMode {
  /// Logo and name. Below [VincereAppBar.wideWidth] they take their own row and the page title and
  /// actions go in a second one.
  full,

  /// Only the logo, in a single row (for editors and players short of space).
  markOnly,

  /// No brand: a plain bar with the shared navigation.
  none,
}

/// The header of every page: the shared navigation ([VincereNavigationLeading]), the brand, the
/// page [title] and its [actions], then [bottom].
class VincereAppBar extends StatelessWidget implements PreferredSizeWidget {
  const VincereAppBar({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.backgroundColor,
    this.toolbarHeight,
    this.primary = true,
    this.showBack = true,
    this.onBack,
    this.brand = BrandMode.full,
  });

  /// A plain [Text] also gets a tooltip with its whole string.
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  /// Replaces the shared navigation ([showBack] and [onBack] are then ignored).
  final Widget? leading;
  final Color? backgroundColor;

  /// Height of the first row; [kToolbarHeight] by default.
  final double? toolbarHeight;
  final bool primary;
  final bool showBack;
  final VoidCallback? onBack;
  final BrandMode brand;

  /// From this width on, everything fits in one row.
  static const wideWidth = 600.0;

  /// Height of the title and actions row below the brand on narrow screens.
  static const titleRowHeight = 48.0;

  static const brandName = 'VincereHandball';
  static const _asset = 'assets/branding/vincere_mark.png';

  bool get _hasTitleRow => brand == BrandMode.full && (title != null || (actions?.isNotEmpty ?? false));

  double get _toolbar => toolbarHeight ?? kToolbarHeight;

  /// The tallest the bar can be; on wide screens it takes less (without the second row).
  @override
  Size get preferredSize =>
      Size.fromHeight(_toolbar + (_hasTitleRow ? titleRowHeight : 0) + (bottom?.preferredSize.height ?? 0));

  Widget? get _title {
    final t = title;
    if (t is! Text || t.data == null) return t;
    return Tooltip(message: t.data!, child: t);
  }

  Widget _logo(BuildContext context, double size, {String? label}) => Image.asset(
        _asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        semanticLabel: label,
        excludeFromSemantics: label == null,
      );

  Widget _brandRow(BuildContext context, double logo) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _logo(context, logo),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                brandName,
                maxLines: 1,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final narrow = MediaQuery.sizeOf(context).width < wideWidth;
    final twoRows = narrow && _hasTitleRow;
    final bottomHeight = bottom?.preferredSize.height ?? 0;
    final custom = leading;
    final title = _title;

    final Widget? barTitle = switch (brand) {
      BrandMode.none => title,
      BrandMode.markOnly => LayoutBuilder(
          // Wide actions on a small phone may leave less than the logo: it shrinks, the title goes.
          builder: (context, constraints) => title == null || constraints.maxWidth < 36
              ? FittedBox(fit: BoxFit.scaleDown, child: _logo(context, 28, label: brandName))
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  _logo(context, 28, label: brandName),
                  const SizedBox(width: 8),
                  Flexible(child: title),
                ]),
        ),
      BrandMode.full when narrow => _brandRow(context, 40),
      BrandMode.full when title == null => _brandRow(context, 36),
      BrandMode.full => LayoutBuilder(
          builder: (context, constraints) => Row(children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: math.min(220, constraints.maxWidth / 2)),
              child: _brandRow(context, 36),
            ),
            SizedBox(width: math.min(24, constraints.maxWidth / 20)),
            Expanded(child: title!),
          ]),
        ),
    };

    PreferredSizeWidget? barBottom = bottom;
    if (twoRows) {
      final foreground = theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface;
      final titleRow = SizedBox(
        height: titleRowHeight,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.34,
          child: IconTheme.merge(
            data: IconThemeData(color: foreground),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(children: [
                const SizedBox(width: 16),
                Expanded(
                  child: title == null
                      ? const SizedBox.shrink()
                      : DefaultTextStyle(
                          style: theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge!,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          child: Semantics(header: true, namesRoute: true, child: title),
                        ),
                ),
                // Never overflows: too many actions scroll sideways.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: math.max(0, constraints.maxWidth - 64)),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(mainAxisSize: MainAxisSize.min, children: actions ?? const []),
                  ),
                ),
                const SizedBox(width: 4),
              ]),
            ),
          ),
        ),
      );
      barBottom = PreferredSize(
        preferredSize: Size.fromHeight(titleRowHeight + bottomHeight),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          titleRow,
          if (bottom != null) SizedBox(height: bottomHeight, child: bottom),
        ]),
      );
    }

    // The real height: a Scaffold gives its body what the bar does not take.
    final height = _toolbar + (barBottom?.preferredSize.height ?? 0);
    return SizedBox(
      height: height + (primary ? MediaQuery.paddingOf(context).top : 0),
      child: AppBar(
        automaticallyImplyLeading: false,
        leading: custom ?? VincereNavigationLeading(showBack: showBack, onBack: onBack),
        leadingWidth: custom == null || custom is VincereNavigationLeading ? 104 : kToolbarHeight,
        titleSpacing: 8,
        title: barTitle,
        actions: twoRows ? null : actions,
        bottom: barBottom,
        backgroundColor: backgroundColor,
        toolbarHeight: _toolbar,
        primary: primary,
      ),
    );
  }
}
