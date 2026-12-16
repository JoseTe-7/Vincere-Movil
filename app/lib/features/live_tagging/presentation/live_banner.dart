import 'package:flutter/material.dart';

import '../../../app/theme.dart';

/// Flat notice strip (no card, no outline) with optional actions below the text.
class LiveBanner extends StatelessWidget {
  const LiveBanner({super.key, required this.text, this.title, this.warning = false, this.actions = const []});

  final String? title;
  final String text;
  final bool warning;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = warning ? VincerePalette.of(context).warn : theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Color.alphaBlend(color.withValues(alpha: .12), theme.colorScheme.surfaceContainerHigh),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(warning ? Icons.warning_amber_rounded : Icons.info_outline_rounded, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (title != null)
                    Text(title!, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                  Text(text, style: theme.textTheme.bodyMedium),
                ]),
              ),
            ]),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(alignment: WrapAlignment.end, spacing: 8, children: actions),
              ),
          ]),
        ),
      ),
    );
  }
}
