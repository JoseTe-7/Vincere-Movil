import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/core/wakelock_service.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/live_tagging/live_match_controller.dart';
import 'package:vincere_handball/features/live_tagging/live_tag_page.dart';
import 'package:vincere_handball/features/teams/team_catalog.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

const _roster = TeamRoster(id: 't1', name: 'Juvenil', players: [
  TeamPlayerSummary(id: 'p1', name: 'Ana López', number: 7),
  TeamPlayerSummary(id: 'p2', name: 'Maximiliano Fernández', number: 23),
]);

class _Harness {
  _Harness(this.db);

  final LibraryDatabase db;
  int now = DateTime(2026, 3, 1, 18).millisecondsSinceEpoch;
  final wakelock = <bool>[];
}

Future<_Harness> _pump(
  WidgetTester tester, {
  ThemeData? theme,
  Size size = const Size(400, 900),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final harness = _Harness(LibraryDatabase(NativeDatabase.memory()));
  final router = GoRouter(initialLocation: '/live-tag', routes: [
    GoRoute(
      path: '/live-tag',
      builder: (_, _) => const LiveTagPage(),
      routes: [GoRoute(path: ':id', builder: (_, s) => LiveTagPage(projectId: s.pathParameters['id']))],
    ),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      libraryDatabaseProvider.overrideWithValue(harness.db),
      libraryEnabledProvider.overrideWithValue(true),
      capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
      teamRostersProvider.overrideWith((ref) async => const [_roster]),
      teamCatalogProvider.overrideWith((ref) async => const [TeamSummary(id: 't1', name: 'Juvenil')]),
      allTeamsProvider.overrideWith((ref) async => const [TeamSummary(id: 't1', name: 'Juvenil')]),
      liveNowProvider.overrideWithValue(() => harness.now),
      wakelockToggleProvider.overrideWithValue((on) async => harness.wakelock.add(on)),
    ],
    child: MaterialApp.router(
      theme: theme ?? AppTheme.light(),
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  ));
  await _settle(tester);
  return harness;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pump();
  await tester.tap(find.byKey(key));
  await _settle(tester);
}

/// The device clock moves by [ms] while the app is in the background.
Future<void> _away(WidgetTester tester, _Harness harness, int ms) async {
  for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await _settle(tester);
  harness.now += ms;
  for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await _settle(tester);
}

/// Unmounts so the database streams release their timers.
Future<void> _close(WidgetTester tester, _Harness harness) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  await harness.db.close();
}

String _clock(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('live-clock'))).data!;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('create, whistle, mark, undo, background, finish and reopen', (tester) async {
    final h = await _pump(tester);
    await _tap(tester, const Key('live-create'));
    expect(find.byKey(const Key('live-kickoff')), findsOneWidget);
    await _tap(tester, const Key('markpad-mark'));
    expect(find.byKey(const Key('live-undo')), findsNothing, reason: 'disabled before the whistle');

    await _tap(tester, const Key('live-kickoff'));
    expect(h.wakelock, [true]);
    h.now += 65000;
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    h.now += 60000;
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await _settle(tester);
    expect(_clock(tester), '2:05');
    expect(find.byKey(const Key('live-clock-jump')), findsNothing);

    await _tap(tester, const Key('markpad-mark'));
    expect(find.text('Marca guardada en 2:05'), findsOneWidget);
    await _tap(tester, const Key('live-undo'));
    expect(await h.db.select(h.db.linkedMoments).get(), isEmpty);
    await _tap(tester, const Key('markpad-mark'));
    expect(await h.db.select(h.db.linkedMoments).get(), hasLength(1));

    await _tap(tester, const Key('live-finish'));
    expect(find.text('Se ha guardado 1 marca.'), findsOneWidget);
    await _tap(tester, const Key('live-finish-confirm'));
    expect(find.byKey(const Key('live-summary')), findsOneWidget);
    expect(find.byKey(const Key('live-sync')), findsOneWidget);
    expect(h.wakelock.last, isFalse);

    await _tap(tester, const Key('live-reopen'));
    await _tap(tester, const Key('live-reopen-confirm'));
    expect(find.byKey(const Key('live-period-end')), findsOneWidget);
    await _close(tester, h);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
    ('vincere', AppTheme.vincere()),
  ]) {
    testWidgets('no overflow at 360x640 with text scale 2 ($name)', (tester) async {
      final h = await _pump(tester, theme: theme, size: const Size(360, 640), textScale: 2);
      expect(tester.takeException(), isNull);
      // Pick the team, so the dorsals show.
      await _tap(tester, const Key('live-team'));
      await tester.tap(find.text('Juvenil').last);
      await _settle(tester);
      await _tap(tester, const Key('live-create'));
      await _tap(tester, const Key('live-kickoff'));
      expect(tester.takeException(), isNull);
      await _tap(tester, const Key('markpad-player-p2'));
      await _tap(tester, const Key('markpad-rating-favorite'));
      await _tap(tester, const Key('markpad-mark'));
      final row = (await h.db.select(h.db.linkedMoments).get()).single;
      expect((row.playerIdsJson, row.rating), ('["p2"]', 'favorite'));
      await tester.drag(find.byKey(const Key('live-scroll')), const Offset(0, -3000));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await _tap(tester, Key('mark-edit-${row.id}'));
      expect(find.byKey(const Key('mark-editor-note')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byKey(const Key('mark-editor-note')), 'repasar');
      await _settle(tester);
      await _tap(tester, const Key('mark-editor-save'));
      expect((await h.db.select(h.db.linkedMoments).get()).single.note, 'repasar');
      await tester.drag(find.byKey(const Key('live-scroll')), const Offset(0, 3000));
      await _settle(tester);
      await _tap(tester, const Key('live-finish'));
      await _tap(tester, const Key('live-finish-confirm'));
      expect(tester.takeException(), isNull);
      await tester.drag(find.byKey(const Key('live-summary')), const Offset(0, -3000));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await _close(tester, h);
    });
  }

  testWidgets('a match of another device can be taken over, and a clock set back is offered to fix', (tester) async {
    final h = await _pump(tester);
    await _tap(tester, const Key('live-create'));
    await _tap(tester, const Key('live-kickoff'));
    await _away(tester, h, 10 * 60000);
    await _tap(tester, const Key('markpad-mark'));
    final row = (await h.db.select(h.db.analysisProjects).get()).single;
    await h.db.update(h.db.analysisProjects).write(const AnalysisProjectsCompanion(ownerDeviceId: Value('other')));
    await _settle(tester);
    expect(find.byKey(const Key('live-take-control')), findsOneWidget);

    await _tap(tester, const Key('live-take-control'));
    await _tap(tester, const Key('live-take-control-confirm'));
    expect(find.byKey(const Key('live-finish')), findsOneWidget);
    expect((await h.db.select(h.db.analysisProjects).get()).single.ownerDeviceId, row.ownerDeviceId);

    await _away(tester, h, -5 * 60000);
    expect(find.byKey(const Key('live-clock-away')), findsOneWidget);
    expect(_clock(tester), '5:00');
    await _tap(tester, const Key('live-clock-away-fix'));
    expect(_clock(tester), '10:00');
    expect(find.byKey(const Key('live-clock-away')), findsNothing);
    await _close(tester, h);
  });

  String periodClock(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('live-period-clock'))).data!;

  testWidgets('4x10: period buttons, break, overtime and an extra period', (tester) async {
    final h = await _pump(tester);
    await _tap(tester, const Key('live-format-4x10'));
    await _tap(tester, const Key('live-create'));
    expect(find.text('Inicio Parte 1'), findsOneWidget);
    expect(find.byKey(const Key('live-period-clock')), findsNothing);
    await _tap(tester, const Key('live-kickoff'));

    h.now += 11 * 60000;
    await _settle(tester);
    expect(periodClock(tester), 'P1 · 11:00 / 10:00');
    expect(find.bySemanticsLabel(RegExp('Tiempo de la parte superado')), findsOneWidget);
    await _tap(tester, const Key('live-period-end'));
    h.now += 190000;
    await _settle(tester);
    expect(periodClock(tester), 'Descanso · 3:10');
    expect(_clock(tester), '14:10', reason: 'the total keeps running');

    for (var n = 2; n <= 4; n++) {
      expect(find.text('Inicio Parte $n'), findsOneWidget);
      await _tap(tester, const Key('live-period-start'));
      await _tap(tester, const Key('markpad-mark'));
      await _tap(tester, const Key('live-period-end'));
    }
    expect(find.text('Inicio Parte 5 (extra)'), findsOneWidget);
    expect(find.textContaining('Parte 4'), findsOneWidget, reason: 'history');
    expect(tester.takeException(), isNull);
    await _close(tester, h);
  });

  testWidgets('custom and free formats; long matches are only pointed out', (tester) async {
    final h = await _pump(tester, size: const Size(360, 800));
    await _tap(tester, const Key('live-format-custom'));
    await tester.enterText(find.byKey(const Key('live-format-count')), '13');
    await _settle(tester);
    expect(find.text('Escribe un número entre 1 y 12.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('live-create'))).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('live-format-count')), '3');
    await tester.enterText(find.byKey(const Key('live-format-minutes')), '15');
    await _settle(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('live-create'))).onPressed, isNotNull);
    await _tap(tester, const Key('live-format-free'));
    expect(find.byKey(const Key('live-format-count')), findsNothing);
    await _tap(tester, const Key('live-create'));
    await _tap(tester, const Key('live-kickoff'));

    await _away(tester, h, 5 * 60 * 60000);
    expect(periodClock(tester), 'P1 · 5:00:00');
    expect(_clock(tester), '5:00:00');
    expect(find.byKey(const Key('live-clock-away')), findsNothing);
    expect(find.text('Ajustar pitido'), findsNothing);
    await _tap(tester, const Key('live-period-end'));
    expect(find.text('Inicio Parte 2'), findsOneWidget, reason: 'a free match has no extra periods');
    expect(tester.takeException(), isNull);
    await _close(tester, h);
  });

  testWidgets('wide screen puts the history beside the console without overflow', (tester) async {
    final h = await _pump(tester, size: const Size(1280, 800));
    await _tap(tester, const Key('live-create'));
    await _tap(tester, const Key('live-kickoff'));
    await _tap(tester, const Key('markpad-mark'));
    expect(tester.takeException(), isNull);
    await _close(tester, h);
  });
}
