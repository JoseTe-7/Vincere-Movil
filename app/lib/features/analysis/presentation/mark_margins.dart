import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// "- 10 s +" row for one margin.
class MarginStepper extends StatelessWidget {
  const MarginStepper({super.key, required this.label, required this.ms, required this.onChanged, this.maxMs = 60000});

  final String label;
  final int ms;
  final ValueChanged<int> onChanged;
  final int maxMs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyLarge;
    return Row(children: [
      Expanded(child: Text(label, style: style)),
      IconButton(
        tooltip: '$label -',
        onPressed: ms <= 0 ? null : () => onChanged((ms - 1000).clamp(0, maxMs)),
        icon: const Icon(Icons.remove_circle_outline),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48),
        child: Text(l10n.livetagSeconds(ms ~/ 1000), textAlign: TextAlign.center, style: style),
      ),
      IconButton(
        tooltip: '$label +',
        onPressed: ms >= maxMs ? null : () => onChanged((ms + 1000).clamp(0, maxMs)),
        icon: const Icon(Icons.add_circle_outline),
      ),
    ]);
  }
}
