import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/ui_kit.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

Widget _host(Widget child, {Size size = const Size(360, 640), double textScale = 1}) => MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SafeArea(child: child))),
    );

List<ToolbarAction> _actions(int n, List<String> log) => [
      for (var i = 0; i < n; i++)
        ToolbarAction(key: ValueKey('a$i'), icon: Icons.add_rounded, tooltip: 'Accion $i', onPressed: () => log.add('a$i')),
    ];

void main() {
  testWidgets('three actions stay visible, no overflow button', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(_host(LibraryToolbar(actions: _actions(3, log))));
    expect(find.byKey(const ValueKey('toolbar-more')), findsNothing);
    for (var i = 0; i < 3; i++) {
      final size = tester.getSize(find.byKey(ValueKey('a$i')));
      expect(size, const Size(44, 44));
    }
    await tester.tap(find.byKey(const ValueKey('a1')));
    expect(log, ['a1']);
  });

  testWidgets('more than maxVisibleActions moves the tail to the more sheet', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(_host(LibraryToolbar(actions: _actions(5, log), moreLabel: 'Mas')));
    expect(find.byKey(const ValueKey('a0')), findsOneWidget);
    expect(find.byKey(const ValueKey('a1')), findsOneWidget);
    expect(find.byKey(const ValueKey('a2')), findsNothing);
    expect(find.byKey(const ValueKey('toolbar-more')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('toolbar-more')));
    await tester.pumpAndSettle();
    expect(find.text('Accion 2'), findsOneWidget);
    expect(find.text('Accion 4'), findsOneWidget);
    await tester.tap(find.text('Accion 3'));
    await tester.pumpAndSettle();
    expect(log, ['a3']);
  });

  testWidgets('search is 44 dp tall, has a hint (no label) and reports changes and clear', (tester) async {
    final controller = TextEditingController();
    final changes = <String>[];
    await tester.pumpWidget(_host(LibraryToolbar(
      search: LibrarySearch(
        key: const ValueKey('s'),
        controller: controller,
        hint: 'Buscar',
        clearTooltip: 'Borrar',
        onChanged: changes.add,
      ),
    )));
    final field = tester.widget<TextField>(find.byKey(const ValueKey('s')));
    expect(field.decoration?.hintText, 'Buscar');
    expect(field.decoration?.labelText, isNull);
    expect(tester.getSize(find.byKey(const ValueKey('s'))).height, closeTo(44, 1));
    await tester.enterText(find.byKey(const ValueKey('s')), 'abc');
    await tester.pump();
    expect(changes, ['abc']);
    await tester.tap(find.byTooltip('Borrar'));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(changes.last, '');
  });

  testWidgets('filters: 44 dp row, keys, selection and menu kind', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_host(LibraryToolbar(filters: [
      ToolbarFilter(key: const ValueKey('f1'), label: 'Todos', selected: true, onTap: () => taps.add('f1')),
      ToolbarFilter(
          key: const ValueKey('f2'), label: 'Equipo', icon: Icons.filter_alt_outlined, selected: false, count: 3, kind: ToolbarFilterKind.menu, onTap: () => taps.add('f2')),
    ])));
    expect(tester.getSize(find.byKey(const ValueKey('f1'))).height, closeTo(44, .5));
    expect(find.text('Equipo (3)'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('f2')));
    expect(taps, ['f2']);
  });

  testWidgets('selection replaces the search/actions row with counter and its own actions', (tester) async {
    var cleared = 0;
    final log = <String>[];
    await tester.pumpWidget(_host(LibraryToolbar(
      search: LibrarySearch(controller: TextEditingController(), hint: 'Buscar', onChanged: (_) {}),
      actions: _actions(2, log),
      selection: ToolbarSelection(
        label: '2 seleccionados',
        onClear: () => cleared++,
        actions: [ToolbarAction(key: const ValueKey('del'), icon: Icons.delete_outline_rounded, tooltip: 'Borrar', onPressed: () => log.add('del'))],
      ),
    )));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2 seleccionados'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(const ValueKey('a0')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('del')));
    await tester.tap(find.byKey(const ValueKey('toolbar-selection-clear')));
    expect(log, ['del']);
    expect(cleared, 1);
  });

  testWidgets('busy action shows a spinner and is not tappable', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(LibraryToolbar(actions: [
      ToolbarAction(key: const ValueKey('b'), icon: Icons.cloud_upload_outlined, tooltip: 'Subir', busy: true, onPressed: () => taps++),
    ])));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('b')), warnIfMissed: false);
    expect(taps, 0);
  });

  for (final (name, size) in const [('360x640', Size(360, 640)), ('1280x800', Size(1280, 800))]) {
    testWidgets('full toolbar has no overflow at $name with textScale 2.0', (tester) async {
      await tester.pumpWidget(_host(
        Column(children: [
          LibraryToolbar(
            search: LibrarySearch(controller: TextEditingController(), hint: 'Titulo, notas o etiqueta', onChanged: (_) {}),
            actions: _actions(5, []),
            filters: [
              for (var i = 0; i < 6; i++) ToolbarFilter(label: 'Filtro largo numero $i', selected: i == 0, count: i, onTap: () {}),
            ],
          ),
        ]),
        size: size,
        textScale: 2,
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  }
}
