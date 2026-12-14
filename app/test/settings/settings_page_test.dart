import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/app.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/settings/settings_providers.dart';
import 'package:vincere_handball/features/settings/storage_usage.dart';
import 'package:vincere_handball/features/viewer/viewer_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _pumpViewer(WidgetTester tester, {Capabilities caps = Capabilities.nativeAndroid}) async {
  SharedPreferences.setMockInitialValues({'role': 'viewer', LocaleNotifier.storageKey: 'en'});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(2400, 3000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(caps),
      storageUsageProvider.overrideWith((_) async => const StorageUsage(bytes: 12345678, clips: 2)),
    ],
    child: const VincereHandballApp(),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Open navigation'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Settings'));
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.localesTestValue = const [Locale('en')]);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearLocalesTestValue());

  testWidgets('opens from the main menu and applies changes at once', (tester) async {
    final prefs = await _pumpViewer(tester);
    expect(find.text('Settings'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('settings-section-export')));
    await tester.tap(find.byKey(const ValueKey('settings-section-export')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-post-3')));
    await tester.pumpAndSettle();
    expect(prefs.getInt(SavePresetsNotifier.postKey), 3);
    // Every export control lives in this same section: no second menu to open.
    expect(find.text('Configurar exportaciones'), findsNothing);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('settings-export-overlays')), 300, scrollable: find.byType(Scrollable).last);
    expect(find.byKey(const ValueKey('settings-export-overlays')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-savebar')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('settings-section-appearance')));
    await tester.tap(find.byKey(const ValueKey('settings-section-appearance')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('settings-theme')), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('Settings'))).brightness, Brightness.light);

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Tema'), findsOneWidget);
    expect(prefs.getString(LocaleNotifier.storageKey), 'es');
    await tester.ensureVisible(find.byKey(const ValueKey('settings-section-recording')));
    await tester.tap(find.byKey(const ValueKey('settings-section-recording')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('settings-storage')), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('12,3 MB en 2 clips'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsNothing);
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
  });

  testWidgets('the permissions section lists the critical permissions', (tester) async {
    await _pumpViewer(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('settings-section-permissions')));
    await tester.tap(find.byKey(const ValueKey('settings-section-permissions')));
    await tester.pumpAndSettle();
    for (final id in ['camera', 'microphone', 'gallery', 'local-network']) {
      expect(find.byKey(ValueKey('permission-$id')), findsOneWidget, reason: id);
    }
    expect(find.byKey(const ValueKey('permissions-open-settings')), findsOneWidget);
  });

  testWidgets('web hides storage usage', (tester) async {
    await _pumpViewer(tester, caps: Capabilities.lanViewer);
    expect(find.text('Settings'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('settings-section-recording')));
    await tester.tap(find.byKey(const ValueKey('settings-section-recording')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-storage')), findsNothing);
  });

  test('changing presets keeps the session clips (the clips notifier is not rebuilt)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    final sub = c.listen(viewerClipsProvider, (_, _) {});
    addTearDown(sub.close);
    final before = c.read(viewerClipsProvider.notifier);
    c.read(savePresetsProvider.notifier).setDefault(45);
    await pumpEventQueue();
    expect(identical(c.read(viewerClipsProvider.notifier), before), isTrue);
  });
}
