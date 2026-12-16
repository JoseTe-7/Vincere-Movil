import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/settings_providers.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Permanent notice under the app after a degraded start. It sits outside the MaterialApp, so it
/// brings its own theme (the current appearance) and texts.
class DegradedBanner extends ConsumerWidget {
  const DegradedBanner({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final theme = AppTheme.forStyle(
      appearance.style,
      MediaQuery.platformBrightnessOf(context),
      accent: appearance.accentColor,
    );
    final locale = ref.watch(localeProvider) ?? View.of(context).platformDispatcher.locale;
    final l10n = lookupAppLocalizations(Locale(locale.languageCode == 'en' ? 'en' : 'es'));
    final warn = theme.extension<VincerePalette>()?.warn ?? theme.colorScheme.error;

    return Theme(
      data: theme,
      child: Material(
        key: const Key('boot-degraded-banner'),
        color: theme.colorScheme.surfaceContainerHigh,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            // Large system text scrolls instead of pushing the app off the screen.
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .4),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.warning_amber_rounded, color: warn),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.splashDegraded,
                            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                  TextButton(
                    key: const Key('boot-retry'),
                    onPressed: onRetry,
                    child: Text(l10n.splashRetry),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
