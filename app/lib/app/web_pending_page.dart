import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'navigation_leading.dart';

/// A destination the Web App offers but whose screen is not functional in the browser yet.
class WebPendingPage extends StatelessWidget {
  const WebPendingPage({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = navL10n(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(leading: const VincereNavigationLeading(), leadingWidth: 104, title: Text(title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.hourglass_empty_rounded, size: 40, color: scheme.outline),
                const SizedBox(height: 16),
                Text(l10n.webShellPendingTitle, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                OutlinedButton(onPressed: () => context.go('/'), child: Text(l10n.webShellBackHome)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
