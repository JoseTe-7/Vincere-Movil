import 'package:flutter/material.dart';
import 'package:vincere_handball/app/ui_kit.dart';

/// Flat settings group: an editorial header, an optional hint and its controls, closed by a divider.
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionHeader.editorial(title, trailing: Icon(icon, size: 18, color: scheme.onSurfaceVariant)),
        if (subtitle case final subtitle?)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ),
        child,
        const SizedBox(height: 12),
        Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: .6)),
      ]),
    );
  }
}
