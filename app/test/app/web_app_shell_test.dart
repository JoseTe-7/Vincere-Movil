import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/app.dart';
import 'package:vincere_handball/app/router.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/viewer/viewer_providers.dart';

/// The Web App on the VM: its capabilities and no library storage, as in the browser.
void main() {
  Future<ProviderContainer> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'app.locale': 'es'});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(Capabilities.web),
      libraryStorageAvailableProvider.overrideWithValue(false),
      pageUriProvider.overrideWithValue(null),
    ]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const VincereHandballApp()));
    await tester.pumpAndSettle();
    return c;
  }

  testWidgets('home offers connect, YouTube, library and collections, not the camera', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('home-tool-camera')), findsNothing);
    for (final key in ['viewer', 'youtube', 'library', 'collections']) {
      expect(find.byKey(Key('home-tool-$key')), findsOneWidget);
    }
  });

  testWidgets('screens not ready on web say so instead of failing', (tester) async {
    final c = await pump(tester);
    for (final path in ['/library', '/library/collections', '/library/templates', '/youtube', '/youtube/live', '/profile']) {
      c.read(routerProvider).go(path);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: path);
    }
    c.read(routerProvider).go('/library');
    await tester.pumpAndSettle();
    expect(find.text('Aún no disponible en la web'), findsOneWidget);
  });

  testWidgets('connecting without a relay explains why and offers the link', (tester) async {
    final c = await pump(tester);
    c.read(routerProvider).go('/viewer');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('web-connect-no-relay')), findsOneWidget);
    expect(find.byKey(const ValueKey('web-connect-code')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('web-connect-link')), 'http://192.168.1.2:8080/?k=abc');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.textContaining('no tiene acceso remoto'), findsOneWidget);
  });

  testWidgets('the retired finished-video link lands on the YouTube section', (tester) async {
    final c = await pump(tester);
    c.read(routerProvider).go('/youtube/finished');
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).routerDelegate.currentConfiguration.uri.path, '/youtube');
    expect(find.byKey(const ValueKey('web-yt-link')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
