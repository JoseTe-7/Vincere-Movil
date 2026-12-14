import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/cloud_sync/sync_providers.dart';
import '../features/settings/settings_providers.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme.dart';

class VincereHandballApp extends ConsumerWidget {
  const VincereHandballApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the sync engine alive from startup, whatever screen is shown; never rebuilds the app.
    ref.listen(syncStatusProvider, (_, _) {});
    final appearance = ref.watch(appearanceProvider);
    final accent = appearance.accentColor;
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      builder: (context, child) => Stack(
        children: [
          const Positioned.fill(child: _AppGradientBackground()),
          ?child,
        ],
      ),
      theme: AppTheme.light(accent: accent),
      // `ThemeMode.dark` covers both the neutral dark theme and the classic Vincere blue one.
      darkTheme: appearance.style == AppearanceStyle.vincere
          ? AppTheme.vincere(accent: accent)
          : AppTheme.dark(accent: accent),
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}


class _AppGradientBackground extends StatelessWidget {
  const _AppGradientBackground();
  @override
  Widget build(BuildContext context) {
    final palette = VincerePalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.backgroundColors,
        ),
      ),
    );
  }
}
