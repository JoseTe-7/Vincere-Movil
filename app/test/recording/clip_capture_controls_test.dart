import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/recording/clip_capture_controls.dart';

void main() {
  testWidgets('strip: every button has the same height as the main save button', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: ClipCaptureControls(
            strip: true,
            enabled: true,
            defaultSeconds: 20,
            quickSeconds: const [10, 30, 60],
            onSave: (_) {},
            onManualSave: (_) {},
          ),
        ),
      ),
    ));

    final main = tester.getSize(find.byKey(const ValueKey('viewer-save'))).height;
    expect(main, kClipStripButtonHeight);
    for (final key in ['viewer-save-10', 'viewer-save-30', 'viewer-save-60', 'viewer-manual-clip']) {
      expect(tester.getSize(find.byKey(ValueKey(key))).height, main, reason: key);
    }
  });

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

    // The elapsed time is read from the wall clock, which fake async does not advance.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2100)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('Detener'));
    await tester.pump();

    expect(saved, [2]);
    expect(active, [true, false]);
    expect(find.text('Iniciar clip manual'), findsOneWidget);
  });
}
