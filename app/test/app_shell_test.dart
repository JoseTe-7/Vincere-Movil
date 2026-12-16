import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/app.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/camera/capture_layer.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'camera/fake_capture_layer.dart';

Future<SharedPreferences> _pumpApp(
  WidgetTester tester, {
  Capabilities caps = Capabilities.nativeAndroid,
  Map<String, Object> saved = const {},
  LibraryDatabase? libraryDatabase,
}) async {
  tester.view.physicalSize = const Size(1400, 3000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'app.locale': 'system', ...saved});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(caps),
      captureLayerProvider.overrideWithValue(FakeCaptureLayer()),
      if (libraryDatabase != null) libraryDatabaseProvider.overrideWithValue(libraryDatabase),
    ],
    child: const VincereHandballApp(),
  ));
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.localesTestValue = const [Locale('en')]);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearLocalesTestValue());

  testWidgets('role gate offers Camera and Viewer when the device can capture', (tester) async {
    await _pumpApp(tester);
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(find.text('Add camera'), findsOneWidget);
    expect(find.text('Connect to camera'), findsOneWidget);
    expect(find.text('Lab (Phase 0 harness)'), findsOneWidget);
  });

  testWidgets('web keeps the menu and offers only the supported Viewer role', (tester) async {
    await _pumpApp(tester, caps: Capabilities.lanViewer);
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(find.text('Add camera'), findsNothing);
    expect(find.text('Connect to camera'), findsOneWidget);
    expect(find.text('Clip library'), findsNothing);
    expect(find.text('Lab (Phase 0 harness)'), findsNothing);
  });

  testWidgets('renders Spanish strings under the es locale', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'ES')];
    await _pumpApp(tester);
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(find.text('Añadir cámara'), findsOneWidget);
    expect(find.text('Conectarse a cámara'), findsOneWidget);
    expect(find.text('Biblioteca de clips'), findsOneWidget);
  });

  testWidgets('falls back to English for unsupported locales', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    await _pumpApp(tester);
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
  });

  testWidgets('YouTube menu opens the section with the live and mark video options', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.text('YouTube Live'));
    await tester.tap(find.text('YouTube Live'));
    await tester.pumpAndSettle();
    expect(find.text('YouTube live'), findsOneWidget);
    expect(find.text('Mark / analyse video'), findsOneWidget);
    expect(find.text('Finished YouTube video'), findsNothing);
  });

  testWidgets('main menu opens the existing local clip library', (tester) async {
    final db = LibraryDatabase(NativeDatabase.memory());
    await _pumpApp(tester, libraryDatabase: db);
    await tester.tap(find.text('Clip library'));
    await tester.pumpAndSettle();
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('No sessions yet.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => db.close());
  });

  testWidgets('choosing a role saves it and opens its screen', (tester) async {
    final prefs = await _pumpApp(tester);
    await tester.tap(find.text('Connect to camera'));
    await tester.pumpAndSettle();
    expect(find.text('Connect to the camera'), findsOneWidget);
    expect(prefs.getString('role'), 'viewer');
  });

  testWidgets('connect-to-camera setup exposes a back arrow that returns to the menu', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Connect to camera'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connect-camera-back')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('connect-camera-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
  });

  testWidgets('a saved role no longer bypasses the menu on app launch', (tester) async {
    final prefs = await _pumpApp(tester, saved: {'role': 'camera'});
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(find.text('Add camera'), findsOneWidget);
    expect(find.text('Clip library'), findsOneWidget);
    expect(prefs.getString('role'), 'camera');
  });

  testWidgets('a saved Camera role is not shown where capture is unavailable', (tester) async {
    await _pumpApp(tester, caps: Capabilities.lanViewer, saved: {'role': 'camera'});
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(find.text('Add camera'), findsNothing);
    expect(find.text('Connect to camera'), findsOneWidget);
    expect(find.text('Clip library'), findsNothing);
  });
}
