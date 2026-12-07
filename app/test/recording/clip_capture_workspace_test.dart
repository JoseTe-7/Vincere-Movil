import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/recording/clip_capture_workspace.dart';

void main() {
  testWidgets('compact portrait layout scrolls controls without RenderFlex overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 520);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox.expand(
          child: ClipCaptureWorkspace(
            livePanel: const ColoredBox(color: Colors.black),
            controlsBuilder: (compact, tight) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [for (var i = 0; i < 12; i++) SizedBox(height: 44, child: Text('Control $i'))],
            ),
            clipList: ListView(children: const [ListTile(title: Text('Clip'))]),
            recordingBar: const SizedBox(height: 48, child: Text('Recording')),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Control 11'), findsOneWidget);
  });
}
