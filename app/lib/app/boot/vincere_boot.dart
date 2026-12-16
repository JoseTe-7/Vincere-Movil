import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/gallery_permissions.dart';
import '../../core/preferences.dart';
import '../../features/library/library_providers.dart' show libraryStorageAvailableProvider;
import '../../features/settings/settings_providers.dart' show LocaleNotifier;
import '../app.dart';
import 'boot_splash.dart';
import 'bootstrap.dart';
import 'degraded_banner.dart';

/// Root of the app: draws the splash from the first frame, loads the stored data behind it and then
/// mounts the app. It never waits more than [kBootDeadline]; past it the app starts degraded
/// (no library, no sync, nothing written to the device) with a notice to retry.
class VincereBoot extends StatefulWidget {
  const VincereBoot({
    super.key,
    this.overrides = const [],
    this.load,
    this.afterSplash = requestGalleryPermissionsAtStartup,
    this.app = const VincereHandballApp(),
  });

  /// Wiring of the app's own providers, on top of the boot ones.
  final List<Override> overrides;

  /// Null: the device preferences ([loadStoredPreferences]).
  final Future<SharedPreferences> Function()? load;

  /// Run once, when the first splash has gone (system permission dialogs).
  final Future<void> Function() afterSplash;

  final Widget app;

  @override
  State<VincereBoot> createState() => _VincereBootState();
}

class _VincereBootState extends State<VincereBoot> {
  int _attempt = 0;
  BootResult? _result;
  bool _splash = true;
  bool _afterSplashDone = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final attempt = _attempt;
    final result = await bootstrap(load: widget.load);
    if (!mounted || attempt != _attempt) return;
    useMemoryPreferences(result.degraded ? result.prefs : null);
    setState(() => _result = result);
  }

  @override
  void dispose() {
    useMemoryPreferences(null);
    super.dispose();
  }

  void _retry() {
    setState(() {
      _attempt++;
      _result = null;
      _splash = true;
    });
    _start();
  }

  void _splashDone() {
    setState(() => _splash = false);
    if (_afterSplashDone) return;
    _afterSplashDone = true;
    widget.afterSplash();
  }

  /// Spanish until the stored choice is known, like the app itself.
  Locale _splashLocale() {
    final code = _result?.prefs.getString(LocaleNotifier.storageKey);
    final language = code == LocaleNotifier.systemValue
        ? WidgetsBinding.instance.platformDispatcher.locale.languageCode
        : code;
    return Locale(language == 'en' ? 'en' : 'es');
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (result != null)
            ProviderScope(
              key: ValueKey('boot-app-$_attempt'),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(result.prefs),
                if (result.degraded) libraryStorageAvailableProvider.overrideWithValue(false),
                if (result.degraded) degradedRetryProvider.overrideWithValue(_retry),
                ...widget.overrides,
              ],
              child: result.degraded ? _DegradedShell(onRetry: _retry, child: widget.app) : widget.app,
            ),
          if (_splash)
            BootSplash(
              key: ValueKey('boot-splash-$_attempt'),
              ready: result != null,
              locale: _splashLocale(),
              onDone: _splashDone,
            ),
        ],
      ),
    );
  }
}

class _DegradedShell extends StatelessWidget {
  const _DegradedShell({required this.child, required this.onRetry});

  final Widget child;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // The keyboard takes the banner's place; the app keeps its slot, and with it its state.
    final banner = MediaQuery.viewInsetsOf(context).bottom == 0;
    return Column(
      children: [
        Expanded(child: MediaQuery.removePadding(context: context, removeBottom: banner, child: child)),
        if (banner) DegradedBanner(onRetry: onRetry),
      ],
    );
  }
}
