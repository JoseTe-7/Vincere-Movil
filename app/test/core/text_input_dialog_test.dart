import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/core/widgets/text_input_dialog.dart';

void main() {
  testWidgets('text dialog can be opened, submitted and reopened without a disposed controller', (tester) async {
    final results = <String?>[];
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: const ValueKey('open-dialog'),
              onPressed: () async {
                results.add(await showTextInputDialog(
                  context: context,
                  title: 'Nombre del archivo',
                  label: 'Nombre',
                  initialValue: 'clip',
                  confirmLabel: 'Continuar',
                ));
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('open-dialog')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'primer clip');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('open-dialog')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('open-dialog')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'tercer clip');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(results, ['primer clip', null, 'tercer clip']);
  });
}
