import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/ui_kit.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/playlists/clip_filter.dart';
import 'package:vincere_handball/features/playlists/dossier.dart';
import 'package:vincere_handball/features/playlists/library_clips_provider.dart';
import 'package:vincere_handball/features/playlists/playlists_view.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

Future<String> _pump(WidgetTester tester, Size size, {required bool dossierPage}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    libraryClipsProvider.overrideWith((ref) async => const <LibraryClip>[]),
  ]);
  addTearDown(container.dispose);
  final d = container.read(dossiersProvider.notifier).create('Rival con un nombre bastante largo');
  container.read(dossiersProvider.notifier).addClips(d.id, ['x']);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: dossierPage ? DossierPage(dossierId: d.id) : const Scaffold(body: PlaylistsView()),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
  return d.id;
}

void main() {
  for (final size in const [Size(360, 640), Size(1280, 800)]) {
    testWidgets('PlaylistsView uses LibraryToolbar, no overflow at $size textScale 2', (tester) async {
      final id = await _pump(tester, size, dossierPage: false);
      expect(find.byType(LibraryToolbar), findsOneWidget);
      expect(find.byKey(const ValueKey('dossier-search')), findsOneWidget);
      expect(find.byKey(ValueKey('dossier-present-$id')), findsOneWidget);
      expect(find.byType(Card), findsNothing, reason: 'flat list, no cards');
      expect(find.byType(FlatListRow), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DossierPage uses LibraryToolbar, no overflow at $size textScale 2', (tester) async {
      await _pump(tester, size, dossierPage: true);
      expect(find.byType(LibraryToolbar), findsOneWidget);
      expect(find.byKey(const ValueKey('data-export-menu')), findsOneWidget);
      expect(find.byType(Card), findsNothing, reason: 'flat list, no cards');
      expect(find.byType(FlatDivider), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
