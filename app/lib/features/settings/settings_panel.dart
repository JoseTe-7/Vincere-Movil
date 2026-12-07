import 'package:flutter/material.dart';

/// Card with a tinted icon badge, a title and its controls.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.icon, required this.title, this.subtitle, required this.child});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(padding: const EdgeInsets.all(8), child: Icon(icon, size: 22, color: scheme.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
          ]),
          if (subtitle case final subtitle?)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(subtitle, style: theme.textTheme.bodySmall)),
          const SizedBox(height: 14),
          child,
        ]),
      ),
    );
  }
}
