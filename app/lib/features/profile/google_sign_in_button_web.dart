import 'package:flutter/material.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

import '../../core/build_flavor.dart';
import '../../core/google_config.dart';

/// Google's own button. Only build it once the SDK is initialized (`GoogleCloudAuth.ensureReady`).
Widget googleSignInButton() {
  // Constants first, so the LAN bundle drops the plugin's button.
  if (kIsLanViewer || kGoogleWebClientId == '') return const SizedBox.shrink();
  return const _GoogleButton();
}

class _GoogleButton extends StatefulWidget {
  const _GoogleButton();

  @override
  State<_GoogleButton> createState() => _GoogleButtonState();
}

class _GoogleButtonState extends State<_GoogleButton> {
  // The plugin rebuilds its platform view when the configuration object changes: keep it.
  web.GSIButtonConfiguration? _config;
  Brightness? _brightness;
  String? _locale;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final locale = Localizations.localeOf(context).languageCode;
    if (_config == null || brightness != _brightness || locale != _locale) {
      _brightness = brightness;
      _locale = locale;
      _config = web.GSIButtonConfiguration(
        theme: brightness == Brightness.dark ? web.GSIButtonTheme.filledBlack : web.GSIButtonTheme.outline,
        size: web.GSIButtonSize.large,
        shape: web.GSIButtonShape.pill,
        text: web.GSIButtonText.signinWith,
        locale: locale,
      );
    }
    return SizedBox(height: 44, child: Center(child: web.renderButton(configuration: _config)));
  }
}
