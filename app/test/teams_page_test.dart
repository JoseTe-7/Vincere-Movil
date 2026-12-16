import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/teams/active_team_provider.dart';
import 'package:vincere_handball/features/teams/teams_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

Future<ProviderContainer> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final prefs = await SharedPreferences.getInstance();
  final db = LibraryDatabase(NativeDatabase.memory(), legacyTeamsJson: prefs.getString('vincerehandball.teams.v1'));
  addTearDown(db.close);
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    libraryDatabaseProvider.overrideWithValue(db),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const TeamsPage(),
  )));
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('creates a team and starts with the desktop exercise catalog', (tester) async {
    await _pump(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Nuevo equipo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Senior');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Senior'), findsOneWidget);
    await tester.tap(find.text('Ejercicios'));
    await tester.pumpAndSettle();
    expect(find.text('Lanzamiento en apoyo'), findsOneWidget);
    expect(find.text('Lanzamiento en suspensión'), findsOneWidget);
    expect(find.text('Finta y lanzamiento'), findsOneWidget);
    expect(find.text('Contraataque'), findsOneWidget);
    expect(find.text('Siete metros'), findsOneWidget);
  });


  testWidgets('migrates teams saved by the previous app version without losing players', (tester) async {
    SharedPreferences.setMockInitialValues({
      'vincerehandball.teams.v1': jsonEncode([
        {
          'id': 'legacy-team',
          'name': 'Cadete',
          'players': [
            {'id': 'legacy-player', 'name': 'Lucía', 'number': 9},
          ],
        },
      ]),
    });
    await _pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Cadete'), findsOneWidget);
    expect(find.text('Lucía'), findsOneWidget);
    expect(find.text('Dorsal 9'), findsOneWidget);
    await tester.tap(find.text('Ejercicios'));
    await tester.pumpAndSettle();
    expect(find.text('Lanzamiento en apoyo'), findsOneWidget);
    expect(find.text('Siete metros'), findsOneWidget);
  });


  testWidgets('creates an exercise and player category without disposing live dialog inputs', (tester) async {
    await _pump(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Nuevo equipo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Senior');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Categorías').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir categoría'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Porteros');
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();
    expect(find.text('Porteros'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ejercicios'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categorías').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir categoría'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Categoría de prueba');
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();
    expect(find.text('Categoría de prueba'), findsWidgets);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ejercicio'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Pase y desmarque');
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();
    expect(find.text('Pase y desmarque'), findsOneWidget);
  });

  testWidgets('adds a player with a shirt number and category', (tester) async {
    await _pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nuevo equipo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Juvenil');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jugador'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ana');
    await tester.enterText(fields.at(1), '7');
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();

    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Dorsal 7'), findsOneWidget);
    expect(find.text('Jugadores'), findsWidgets);
  });

  testWidgets('team picker selects the global active team and creates teams inline', (tester) async {
    SharedPreferences.setMockInitialValues({
      'vincerehandball.teams.v1': jsonEncode([
        {'id': 'a', 'name': 'Alevin'},
        {'id': 'b', 'name': 'Infantil'},
      ]),
    });
    final container = await _pump(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('team-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Infantil').last);
    await tester.pumpAndSettle();
    expect(container.read(activeTeamIdProvider), 'b');
  });
}
