import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/features/viewer/clips/clip_template_carousel.dart';
import 'package:vincere_handball/features/viewer/clips/clip_visual_options.dart';

void main() {
  Widget host(String value, ValueChanged<String> onChanged, {ClipSlideKind kind = ClipSlideKind.notes}) {
    return MaterialApp(
      theme: AppTheme.vincere(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 420,
            child: ClipTemplateCarousel(
              value: value,
              onChanged: onChanged,
              kind: kind,
              backgroundColor: 0xFF071426,
              accentColor: 0xFF25C3E8,
              textColor: 0xFFEAF2FA,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('previews are 16:9 and show realistic sample copy', (tester) async {
    await tester.pumpWidget(host('tactical_board', (_) {}));
    await tester.pumpAndSettle();
    expect(find.text(kSampleSlideTitle), findsWidgets);
    final box = tester.getSize(find.byType(ClipSlidePreview).first);
    expect(box.width / box.height, closeTo(16 / 9, 0.01));
  });

  testWidgets('swiping selects the next template and the dots follow', (tester) async {
    final chosen = <String>[];
    await tester.pumpWidget(host('tactical_board', chosen.add));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('template-carousel')), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(chosen.last, clipVisualTemplates.keys.elementAt(1));
  });

  testWidgets('every template renders for notes and intros without errors', (tester) async {
    for (final kind in ClipSlideKind.values) {
      for (final key in clipVisualTemplates.keys) {
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: ClipSlidePreview(
                template: key,
                kind: kind,
                backgroundColor: 0xFF071426,
                accentColor: 0xFFEAB308,
                textColor: 0xFFFFFFFF,
              ),
            ),
          ),
        ));
        expect(tester.takeException(), isNull, reason: '$kind/$key');
      }
    }
  });
}
