import 'package:flutter/material.dart';

/// Single source of truth for responsive widths (docs/ARQUITECTURA_WEB_MULTIPLATAFORMA.md §6).
abstract final class Breakpoints {
  /// Tablets without sidebar below, permanent sidebar and side-by-side panels from here.
  static const double wide = 900;

  /// Reference width for desktop layouts with navigation + player + side panel.
  static const double extraWide = 1280;

  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wide;
}

/// Passthrough kept for API compatibility: navigation is always the sliding panel opened by the
/// hamburger ([VincereNavigationLeading]) at every width. No permanent sidebar is drawn.
class ResponsiveScaffold extends StatelessWidget {
  const ResponsiveScaffold({
    super.key,
    required this.child,
    this.currentPath,
    this.onNavigate,
  });

  final Widget child;

  /// Unused (kept so existing call sites compile).
  final String? currentPath;
  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) => child;
}

/// Keeps content readable on panoramic screens: centred with at most [maxWidth].
/// When the available width is already <= [maxWidth] it returns [child] as is (phones unchanged).
///
/// Example for the clip editor: `WideContentFrame(maxWidth: 1280, child: <body>)`.
class WideContentFrame extends StatelessWidget {
  const WideContentFrame({super.key, required this.child, this.maxWidth = 960});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth <= maxWidth) return child;
          return Center(
            child: SizedBox(width: maxWidth, height: constraints.hasBoundedHeight ? constraints.maxHeight : null, child: child),
          );
        },
      );
}
