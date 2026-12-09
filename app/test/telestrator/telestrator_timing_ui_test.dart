import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_layer_timeline.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_toolbar.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: child)),
    );

TelestratorElement _window(String id, int start, int end) => TelestratorElement(
      id: id,
      atMs: start,
      strokes: const [
        {'color': 0xFFFF0000, 'points': [[0.1, 0.1]]},
      ],
      timing: TelestratorTiming.window(startMs: start, endMs: end),
    );

void main() {
  testWidgets('el selector fija freezeMs y el stepper cambia la ventana en pasos de 0,5 s', (tester) async {
    final c = TelestratorController();
    addTearDown(c.dispose);
    var selection = const TelestratorTimingSelection();
    await tester.pumpWidget(_host(StatefulBuilder(
      builder: (context, setState) => TelestratorToolbar(
        controller: c,
        timing: selection,
        onTimingChanged: (s) => setState(() => selection = s),
      ),
    )));
    expect(find.text('Congelar imagen'), findsOneWidget);
    await tester.tap(find.text('3 s'));
    await tester.pumpAndSettle();
    expect(selection.freezeMs, 3000);

    await tester.tap(find.text('En movimiento'));
    await tester.pumpAndSettle();
    expect(selection.mode, TelestratorTimingMode.window);
    expect(find.text('2,5 s'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('draw-timing-window-plus')));
    await tester.pumpAndSettle();
    expect(selection.windowMs, 3000);
    await tester.tap(find.byKey(const ValueKey('draw-timing-window-minus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('draw-timing-window-minus')));
    await tester.pumpAndSettle();
    expect(selection.windowMs, 2000);
  });

  testWidgets('la linea de tiempo selecciona y las asas cambian endMs (minimo 500 ms)', (tester) async {
    final position = ValueNotifier<int>(0);
    addTearDown(position.dispose);
    String? selected;
    final changes = <(String, TelestratorTiming)>[];
    var layers = [_window('w1', 2000, 4000)];
    await tester.pumpWidget(_host(SizedBox(
      width: 400,
      child: StatefulBuilder(
        builder: (context, setState) => TelestratorLayerTimeline(
          layers: layers,
          selectedId: selected,
          durationMs: 10000,
          trimStartMs: 0,
          trimEndMs: 10000,
          positionMs: position,
          onSelect: (id) => setState(() => selected = id),
          onTimingChanged: (id, t) => changes.add((id, t)),
          onDelete: (_) {},
        ),
      ),
    )));
    await tester.tap(find.byKey(const ValueKey('telestrator-layer-w1')));
    await tester.pumpAndSettle();
    expect(selected, 'w1');

    // 400 px = 10 s -> 40 px per second. Dragging the end handle 40 px lengthens by 1 s.
    await tester.drag(find.byKey(const ValueKey('telestrator-handle-end-w1')), const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(changes.last.$2.endMs!, closeTo(5000, 400)); // drag slop

    // Dragging far to the left never goes below the 500 ms minimum.
    await tester.drag(find.byKey(const ValueKey('telestrator-handle-end-w1')), const Offset(-390, 0));
    await tester.pumpAndSettle();
    expect(changes.last.$2.endMs! - changes.last.$2.startMs, greaterThanOrEqualTo(telestratorWindowMinMs));
    expect(changes.last.$2.startMs, 2000);
  });
}
