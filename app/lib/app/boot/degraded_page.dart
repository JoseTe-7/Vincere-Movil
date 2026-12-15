import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigation_leading.dart';
import '../vincere_app_bar.dart';

/// A destination that needs the stored data, after a start without it.
class DegradedPage extends StatelessWidget {
  const DegradedPage({super.key, required this.title, required this.onRetry});

  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = navL10n(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: VincereAppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.warning_amber_rounded, size: 40, color: theme.colorScheme.outline),
                const SizedBox(height: 16),
                Text(l10n.splashDegraded, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('degraded-page-retry'),
                  onPressed: onRetry,
                  child: Text(l10n.splashRetry),
                ),
                const SizedBox(height: 8),
                TextButton(onPressed: () => context.go('/'), child: Text(l10n.webShellBackHome)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
