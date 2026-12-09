import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/ui_kit.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('PickerField opens the picker and reports the chosen value', (tester) async {
    String? value = 'a';
    await tester.pumpWidget(StatefulBuilder(
      builder: (context, setState) => _host(PickerField<String>(
        key: const ValueKey('field'),
        label: 'Equipo',
        selected: value,
        noneLabel: 'Ninguno',
        items: const [
          PickerItem(value: 'a', label: 'Alfa'),
          PickerItem(value: 'b', label: 'Beta', subtitle: 'Juvenil'),
        ],
        onChanged: (v) => setState(() => value = v),
      )),
    ));
    expect(find.text('Alfa'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('field')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byType(TextField), findsNothing, reason: 'search hidden with <= 8 items');
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(value, 'b');

    await tester.tap(find.byKey(const ValueKey('field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ninguno'));
    await tester.pumpAndSettle();
    expect(value, isNull);
  });

  testWidgets('showAppPicker: null when dismissed, search when more than 8 items', (tester) async {
    PickerResult<int>? result = const PickerResult(-1);
    var done = false;
    await tester.pumpWidget(_host(Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          result = await showAppPicker<int>(
            context,
            title: 'Numero',
            items: [for (var i = 0; i < 12; i++) PickerItem(value: i, label: 'Item $i')],
          );
          done = true;
        },
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'item 11');
    await tester.pumpAndSettle();
    expect(find.text('Item 11'), findsOneWidget);
    expect(find.text('Item 3'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(result, isNull);
  });

  testWidgets('QuickActionChip is at least 44 dp tall and SectionHeader.editorial shows trailing', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(Column(mainAxisSize: MainAxisSize.min, children: [
      QuickActionChip(icon: Icons.add, label: 'Nuevo', onTap: () => taps++),
      const SectionHeader.editorial('Titulo', trailing: Text('Ver todo')),
      const SectionHeader('Clasico'),
      const AppListRow(title: 'Fila', subtitle: 'Sub', icon: Icons.home_outlined),
    ])));
    expect(tester.getSize(find.byType(QuickActionChip)).height, greaterThanOrEqualTo(44));
    await tester.tap(find.byType(QuickActionChip));
    expect(taps, 1);
    expect(find.text('Ver todo'), findsOneWidget);
    expect(find.text('Fila'), findsOneWidget);
  });
}
