import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/app.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/camera/capture_layer.dart';

import '../camera/fake_capture_layer.dart';

Future<void> _pumpHome(WidgetTester tester, Size logical, {double textScale = 1.0}) async {
  tester.view.physicalSize = logical * 2;
  tester.view.devicePixelRatio = 2.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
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
}

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.localesTestValue = const [Locale('en')]);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearLocalesTestValue());

  testWidgets('Home shows greeting, quick actions and active team picker', (tester) async {
    await _pumpHome(tester, const Size(390, 844));
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(find.text('Add camera'), findsOneWidget);
    expect(find.text('Connect to camera'), findsOneWidget);
    expect(find.text('YouTube Live', skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('home-active-team')), findsOneWidget);
    expect(find.text('No teams'), findsOneWidget);
  });

  for (final (name, size, scale) in [
    ('portrait 390x844', const Size(390, 844), 1.0),
    ('landscape 844x390', const Size(844, 390), 1.0),
    ('portrait textScale 2.0', const Size(390, 844), 2.0),
    ('landscape textScale 2.0', const Size(844, 390), 2.0),
  ]) {
    testWidgets('Home has no overflow: $name', (tester) async {
      await _pumpHome(tester, size, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    });
  }
}
