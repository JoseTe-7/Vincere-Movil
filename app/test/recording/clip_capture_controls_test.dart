import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/recording/clip_capture_controls.dart';

void main() {
  testWidgets('manual capture reports elapsed seconds and toggles active state', (tester) async {
    final saved = <int>[];
    final active = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ClipCaptureControls(
          enabled: true,
          defaultSeconds: 20,
          quickSeconds: const [10, 30, 60],
          onSave: (_) {},
          onManualSave: saved.add,
          onManualStateChanged: active.add,
        ),
      ),
    ));

    await tester.tap(find.text('Iniciar clip manual'));
    await tester.pump();
    expect(active, [true]);

    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.textContaining('Detener'));
    await tester.pump();

    expect(saved, [4]);
    expect(active, [true, false]);
    expect(find.text('Iniciar clip manual'), findsOneWidget);
  });
}
