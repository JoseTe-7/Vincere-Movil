import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/app/ui_kit.dart';

void main() {
  final themes = {'light': AppTheme.light(), 'dark': AppTheme.dark(), 'blue': AppTheme.vincere()};
  for (final e in themes.entries) {
    testWidgets('FlatListRow/FlatDivider (${e.key}) at textScale 2: no card, no overflow, hit >= 44', (tester) async {
      tester.view.physicalSize = const Size(360, 640) * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        theme: e.value,
        home: Scaffold(
          body: ListView.separated(
            itemCount: 3,
            separatorBuilder: (_, _) => const FlatDivider(),
            itemBuilder: (_, i) => FlatListRow(
              key: ValueKey('row-$i'),
              icon: Icons.event_note_outlined,
              title: 'Un titulo bastante largo para forzar el salto de linea',
              meta: const ['3 clips', 'Jan 1, 2026', 'Equipo'],
              trailing: const Icon(Icons.chevron_right),
              onTap: () => taps++,
            ),
          ),
        ),
      ));
      expect(find.byType(Card), findsNothing);
      expect(find.byType(FlatDivider), findsWidgets);
      expect(tester.getSize(find.byKey(const ValueKey('row-0'))).height, greaterThanOrEqualTo(44));
      await tester.tap(find.byKey(const ValueKey('row-0')));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
