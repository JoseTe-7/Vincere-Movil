import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/app.dart';
import 'package:vincere_handball/app/router.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/camera/capture_layer.dart';

import '../camera/fake_capture_layer.dart';

/// Pumps the whole app at [logical] size with system text scale 2.0 and navigates to [path].
Future<void> _openAt(WidgetTester tester, String path, Size logical) async {
  tester.view.physicalSize = logical * 2;
  tester.view.devicePixelRatio = 2.0;
  tester.platformDispatcher.textScaleFactorTestValue = 2.0;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  SharedPreferences.setMockInitialValues({'app.locale': 'system'});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
      captureLayerProvider.overrideWithValue(FakeCaptureLayer()),
    ],
    child: const VincereHandballApp(),
  ));
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(tester.element(find.byType(VincereHandballApp)));
  container.read(routerProvider).go(path);
  // Bounded pumps: library pages stream from Drift and never fully settle under fake async.
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.localesTestValue = const [Locale('en')]);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearLocalesTestValue());

  const screens = <(String, String)>[
    ('Biblioteca', '/library'),
    ('Equipos', '/teams'),
    ('Ajustes', '/settings'),
    ('Conectarse a Cámara', '/viewer'),
    ('Inicio', '/'),
    ('Plantillas', '/library/templates'),
    ('Recopilaciones', '/library/collections'),
  ];
  const orientations = <(String, Size)>[
    ('vertical 390x844', Size(390, 844)),
    ('horizontal 844x390', Size(844, 390)),
    ('escritorio 1200x800', Size(1200, 800)),
    ('movil pequeno 360x640', Size(360, 640)),
    ('escritorio 1280x800', Size(1280, 800)),
  ];

  for (final (screen, path) in screens) {
    for (final (orientation, size) in orientations) {
      testWidgets('$screen sin overflow en $orientation con textScale 2.0', (tester) async {
        await _openAt(tester, path, size);
        expect(tester.takeException(), isNull);
        // There is no permanent sidebar at any width: the page always exposes its hamburger.
        if (path != '/library/templates') expect(find.byTooltip('Open navigation'), findsOneWidget);      });
    }
  }
}
