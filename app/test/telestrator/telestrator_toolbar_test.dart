import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_shapes.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_toolbar.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

Widget _host(TelestratorController c) => MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: TelestratorToolbar(controller: c))),
    );

void main() {
  testWidgets('opacity slider is labelled with its percentage and follows the value', (tester) async {
    final c = TelestratorController();
    addTearDown(c.dispose);
    await tester.pumpWidget(_host(c));
    expect(find.text('Opacidad 100%'), findsOneWidget);
    c.opacity = 0.8;
    await tester.pump();
    expect(find.text('Opacidad 80%'), findsOneWidget);
  });

  testWidgets('eraser tool is offered and selectable; follow chip only when the host enables motion', (tester) async {
    final c = TelestratorController();
    addTearDown(c.dispose);
    await tester.pumpWidget(_host(c));
    expect(find.byKey(const ValueKey('draw-follow')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('draw-tool-eraser')));
    await tester.pump();
    expect(c.tool, TelestratorTool.eraser);
    c.motionEnabled = true;
    c.tool = TelestratorTool.arrow;
    await tester.pump();
    expect(find.byKey(const ValueKey('draw-follow')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('draw-follow')));
    await tester.pump();
    expect(c.following, isTrue);
    expect(find.text('Seguir en movimiento (0.5x)'), findsOneWidget);
  });
}
