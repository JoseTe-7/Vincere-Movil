import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_layer_timeline.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

void main() {
  testWidgets('la pista base muestra tiradores de recorte solo al recortar y respeta el minimo', (tester) async {
    var start = 0;
    var end = 10000;
    var trimEditing = false;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: Column(children: [
            TextButton(key: const ValueKey('toggle'), onPressed: () => setState(() => trimEditing = !trimEditing), child: const Text('t')),
            TelestratorLayerTimeline(
              layers: const [],
              selectedId: null,
              durationMs: 10000,
              trimStartMs: start,
              trimEndMs: end,
              positionMs: ValueNotifier<int>(0),
              onSelect: (_) {},
              onTimingChanged: (_, _) {},
              onDelete: (_) {},
              showBaseTrack: true,
              trimEditing: trimEditing,
              minTrimMs: 500,
              onTrimChanged: (s, e) => setState(() {
                start = s;
                end = e;
              }),
            ),
          ]),
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('clip-trim-handle-start')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pump();
    final startHandle = find.byKey(const ValueKey('clip-trim-handle-start'));
    expect(startHandle, findsOneWidget);
    final size = tester.getSize(startHandle);
    expect(size.width >= 48 && size.height >= 48, isTrue);
    await tester.drag(startHandle, const Offset(60, 0));
    await tester.pump();
    expect(start, greaterThan(0));
    await tester.drag(find.byKey(const ValueKey('clip-trim-handle-end')), const Offset(-2000, 0));
    await tester.pump();
    expect(end - start, 500);
  });
}
