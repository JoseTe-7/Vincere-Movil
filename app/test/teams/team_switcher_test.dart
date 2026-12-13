import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club/team_directory_list.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/teams/active_team_provider.dart';
import 'package:vincere_handball/features/teams/team_catalog.dart';
import 'package:vincere_handball/features/teams/team_switcher.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

List<TeamSummary> thirty() {
  const cats = ['Benjamín', 'Alevín', 'Infantil', 'Cadete', 'Juvenil', 'Sénior'];
  return [
    for (var i = 0; i < 30; i++)
      TeamSummary(
        id: 't$i',
        name: 'Alcobendas ${i.toString().padLeft(2, '0')}',
        category: cats[i % cats.length],
        gender: ['male', 'female', 'mixed'][i % 3],
      ),
  ];
}

Widget app(ThemeData theme, Widget child, {double textScale = 1, List<Override> overrides = const []}) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: c!,
        ),
        home: Scaffold(appBar: AppBar(title: const Text('x'), actions: [child])),
      ),
    );

void main() {
  final themes = {
    'light': AppTheme.light(),
    'dark': AppTheme.dark(),
    'vincere': AppTheme.vincere(),
  };

  for (final e in themes.entries) {
    testWidgets('TeamSwitcher switches team in one tap (${e.key}, textScale 2)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final teams = thirty();
      await tester.pumpWidget(app(
        e.value,
        const TeamSwitcher(),
        textScale: 2,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          myTeamsProvider.overrideWithValue(teams),
          libraryEnabledProvider.overrideWithValue(false),
        ],
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('team-switcher')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('team-switcher')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Lazy: far fewer rows built than the 30 teams.
      expect(find.byKey(const ValueKey('team-row-t29')), findsNothing);

      await tester.enterText(find.byKey(const ValueKey('team-directory-search')), 'alcobendas 07');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('team-row-t7')));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      expect(container.read(activeTeamIdProvider), 't7');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('TeamDirectoryList with 30 teams groups, filters without accents and is lazy', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final tapped = <String>[];
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Scaffold(
        body: TeamDirectoryList(teams: thirty(), multiSelect: true, selectedIds: const {'t0'}, onTap: (t) => tapped.add(t.id)),
      ),
    ));
    expect(find.textContaining('Alevín'), findsWidgets);
    expect(find.byKey(const ValueKey('team-row-t29')), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('team-directory-search')), 'ALEVIN');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('team-row-t1')), findsOneWidget);
    expect(find.byKey(const ValueKey('team-row-t0')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('team-row-t1')));
    expect(tapped, ['t1']);

    await tester.enterText(find.byKey(const ValueKey('team-directory-search')), 'no existe');
    await tester.pumpAndSettle();
    expect(find.text('Ningún equipo coincide con la búsqueda.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
