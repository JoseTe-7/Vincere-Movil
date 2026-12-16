import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/app/vincere_app_bar.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/library/presentation/library_page.dart';
import 'package:vincere_handball/features/role/role_gate_page.dart';
import 'package:vincere_handball/features/teams/teams_page.dart';
import 'package:vincere_handball/features/viewer/clips/clip_transfers.dart';
import 'package:vincere_handball/features/viewer/player/frame_timeline.dart';
import 'package:vincere_handball/features/viewer/ui/review_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import '../viewer/fakes.dart';
import '../viewer/review_page_test.dart' show FakePlatform, FakeVideo;

/// Real pages with the shared header: phones (also with huge text), tablets and landscape.
const _viewports = <(Size, double)>[
  (Size(360, 640), 2),
  (Size(320, 640), 1),
  (Size(600, 800), 1),
  (Size(1280, 800), 1),
  (Size(740, 360), 1),
];

Future<void> _withPage(
  WidgetTester tester,
  Size size,
  double textScale,
  Widget page,
  Future<void> Function() check,
) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = LibraryDatabase(NativeDatabase.memory());
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
      libraryDatabaseProvider.overrideWithValue(db),
    ],
    child: MaterialApp(
      theme: AppTheme.vincere(),
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: page,
    ),
  ));
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 200));
  }
  await check();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  await tester.runAsync(db.close);
}

Rect _bar(WidgetTester tester) => tester.getRect(find.byType(AppBar));

void _expectBrand(WidgetTester tester, Size size) {
  expect(tester.takeException(), isNull);
  final name = tester.getRect(find.text(VincereAppBar.brandName));
  expect(name.left, greaterThanOrEqualTo(0));
  expect(name.right, lessThanOrEqualTo(size.width));
}

void main() {
  for (final (size, textScale) in _viewports) {
    final label = '${size.width.toInt()}x${size.height.toInt()} x$textScale';

    testWidgets('home shows the brand once, $label', (tester) async {
      await _withPage(tester, size, textScale, const RoleGatePage(), () async {
        _expectBrand(tester, size);
        expect(_bar(tester).height, 56);
        expect(find.byIcon(Icons.arrow_back), findsNothing);
      });
    });

    testWidgets('library tabs sit between header and body, $label', (tester) async {
      await _withPage(tester, size, textScale, const LibraryPage(), () async {
        _expectBrand(tester, size);
        final tabs = tester.getRect(find.byType(TabBar));
        expect(_bar(tester).bottom, tabs.bottom);
        expect(tester.getRect(find.byType(TabBarView)).top, tabs.bottom);
      });
    });

    testWidgets('teams tabs sit between header and body, $label', (tester) async {
      await _withPage(tester, size, textScale, const TeamsPage(), () async {
        _expectBrand(tester, size);
        final tabs = tester.getRect(find.byType(TabBar));
        expect(_bar(tester).bottom, tabs.bottom);
        expect(tabs.top, size.width < VincereAppBar.wideWidth ? 56 + VincereAppBar.titleRowHeight : 56);
        final scaffold = tester.renderObject<RenderBox>(find.byType(Scaffold));
        final body = find.byWidgetPredicate((w) => w is Column && w.children.length == 3).first;
        expect(tester.getTopLeft(body).dy - scaffold.localToGlobal(Offset.zero).dy, tabs.bottom);
      });
    });

    testWidgets('clip review keeps a single row with only the mark, $label', (tester) async {
      final video = FakeVideo();
      final page = ReviewPage(
        clip: SessionClip(
          requestId: 'r1',
          seconds: 10,
          requestedAt: DateTime(2026, 10, 30, 12, 41),
          phase: SessionClipPhase.ready,
          stored: MemoryClip('c1', 1),
        ),
        playerFactory: () => video,
        platformFactory: (_) => FakePlatform(video, null, SeekRule.atOrAfter),
      );
      await _withPage(tester, size, textScale, page, () async {
        expect(tester.takeException(), isNull);
        expect(_bar(tester).height, kToolbarHeight);
        expect(find.byType(Image), findsOneWidget);
        expect(find.text(VincereAppBar.brandName), findsNothing);
        expect(tester.getRect(find.byKey(const ValueKey('review-tag'))).right, lessThanOrEqualTo(size.width));
      });
    });
  }
}
