import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_bitmaps.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';
import 'package:vincere_handball/features/viewer/clips/text_overlay_paint.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_shapes.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_toolbar.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

TelestratorElement _textLayer(
  String id,
  String text, {
  int z = 0,
  TelestratorTiming? timing,
  double x = 0.5,
  double y = 0.5,
}) => TelestratorElement(
  id: id,
  atMs: 1000,
  strokes: [TextOverlay(text: text, x: x, y: y).toStroke()],
  timing: timing ?? const TelestratorTiming.window(startMs: 1000, endMs: 3500),
  kind: OverlayLayerKind.text,
  z: z,
);

Widget _host(Widget child) => MaterialApp(
  locale: const Locale('es'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('model', () {
    test('shape roundtrip keeps every field', () {
      const t = TextOverlay(
        text: 'Hola\nmundo',
        x: 0.25,
        y: 0.75,
        size: 0.1,
        color: 0xFFE53935,
        style: TextOverlayStyle.clean,
        bg: 0xFFFFFFFF,
        bgOpacity: 0.4,
        align: 'left',
      );
      expect(TextOverlay.fromShape(jsonDecode(jsonEncode(t.toShape()))), t);
    });

    test(
      'reader tolerates missing and unknown fields and rejects blank text',
      () {
        final t = TextOverlay.fromShape({
          'type': 'text',
          'text': 'A',
          'future': {'a': 1},
          'size': 9,
          'x': 3,
        });
        expect(t, isNotNull);
        expect(t!.size, textOverlayMaxSize);
        expect(t.x, 1.0);
        expect(t.style, TextOverlayStyle.pill);
        expect(t.align, 'center');
        expect(TextOverlay.fromShape({'type': 'text', 'text': '   '}), isNull);
        expect(TextOverlay.fromShape({'type': 'zone'}), isNull);
      },
    );

    test(
      'text layer survives the sidecar JSON roundtrip as an independent text layer',
      () {
        final layer = _textLayer('t1', 'Presión', z: 3);
        final json =
            jsonDecode(
                  jsonEncode({
                    'version': 1,
                    'drawings': [layer.toJson()],
                  }),
                )
                as Map;
        final back = readLayers(json['drawings'] as List).single;
        expect(back.id, 't1');
        expect(back.kind, OverlayLayerKind.text);
        expect(back.independent, isTrue);
        expect(back.z, 3);
        expect(back.timing, layer.timing);
        expect(textOverlaysOf(back.strokes).single.text, 'Presión');
      },
    );

    test('strokes export and overlay drawings never carry text polylines', () {
      final arrow = TelestratorElement(
        id: 'a',
        atMs: 1000,
        strokes: [
          {
            'color': 0xFFFF0000,
            'points': [
              [0.1, 0.1],
              [0.4, 0.4],
            ],
          },
        ],
        timing: const TelestratorTiming.window(startMs: 1000, endMs: 3000),
        kind: OverlayLayerKind.stroke,
      );
      final layers = [arrow, _textLayer('t', 'X', z: 1)];
      final strokes = telestratorExportStrokes(
        layers,
        trimStartMs: 0,
        trimEndMs: 10000,
      );
      expect(strokes, hasLength(1));
      expect(strokes.single['layerId'], 'a');
      final drawings = overlayDrawingsJson(layers);
      expect(drawings, hasLength(1));
      expect(drawings.single['id'], 'a');
    });

    test('controller json roundtrip restores the texts', () {
      final c = TelestratorController();
      addTearDown(c.dispose);
      c.tool = TelestratorTool.text;
      expect(c.addText('   ', const Offset(0.5, 0.5)), -1);
      expect(c.isEmpty, isTrue);
      c.addText('Salida', const Offset(0.3, 0.6));
      final json = c.toJson();
      expect(json.single['shape'], containsPair('type', 'text'));
      final c2 = TelestratorController()
        ..replaceFromJson([for (final s in json) Map<String, dynamic>.from(s)]);
      addTearDown(c2.dispose);
      expect(c2.texts.single.text, 'Salida');
      expect(c2.texts.single.x, closeTo(0.3, 1e-9));
      expect(c2.toLayers().single.kind, OverlayLayerKind.text);
    });
  });

  group('bitmaps', () {
    test('layout is resolution independent and kept inside the frame', () {
      const t = TextOverlay(
        text:
            'Un texto bastante largo que debe partirse en varias líneas dentro del vídeo',
        x: 0.0,
        y: 1.0,
      );
      final small = layoutTextOverlay(t, const Size(640, 360));
      final big = layoutTextOverlay(t, const Size(1920, 1080));
      expect(small.box.left, greaterThanOrEqualTo(0));
      expect(small.box.bottom, lessThanOrEqualTo(360));
      expect(small.painter.computeLineMetrics().length, greaterThan(1));
      expect(big.box.width / 1920, closeTo(small.box.width / 640, 0.02));
      expect(big.box.height / 1080, closeTo(small.box.height / 360, 0.03));
    });

    testWidgets(
      'payload: visibility on the trimmed axis, z order, normalised boxes, PNG files',
      (tester) async {
        await tester.runAsync(() async {
          final dir = await Directory.systemTemp.createTemp(
            'text_bitmaps_test',
          );
          addTearDown(() async {
            if (await dir.exists()) await dir.delete(recursive: true);
          });
          final layers = [
            _textLayer('top', 'Arriba', z: 5, y: 0.2),
            _textLayer(
              'freeze',
              'Pausa',
              z: 1,
              timing: const TelestratorTiming.freeze(
                startMs: 2000,
                freezeMs: 2000,
              ),
            ),
            _textLayer(
              'outside',
              'Fuera',
              z: 2,
              timing: const TelestratorTiming.window(
                startMs: 20000,
                endMs: 22000,
              ),
            ),
          ];
          final result = await telestratorExportBitmaps(
            layers,
            trimStartMs: 500,
            trimEndMs: 3000,
            outputSize: const ui.Size(1280, 720),
            dir: dir,
          );
          expect(result.items.map((b) => b['layerId']), ['freeze', 'top']);
          expect(result.items.map((b) => b['z']), [1, 5]);
          final freeze = result.items[0];
          expect(freeze['kind'], 'text');
          expect(freeze['visibility'], {'kind': 'freeze', 'atMs': 1500});
          final top = result.items[1];
          expect(top['visibility'], {
            'kind': 'window',
            'startMs': 500,
            'endMs': 2500,
          });
          for (final b in result.items) {
            for (final k in ['x', 'y', 'w', 'h']) {
              expect(b[k], isA<double>());
              expect(b[k] as double, inInclusiveRange(0.0, 1.0));
            }
            expect(
              (b['x'] as double) + (b['w'] as double),
              lessThanOrEqualTo(1.0 + 1e-9),
            );
            expect(
              (b['y'] as double) + (b['h'] as double),
              lessThanOrEqualTo(1.0 + 1e-9),
            );
            final file = File(b['path'] as String);
            expect(await file.exists(), isTrue);
            expect((await file.readAsBytes()).sublist(1, 4), 'PNG'.codeUnits);
          }
          // The PNG matches the normalised box at output resolution.
          final decoded = await decodeImageFromList(
            await File(top['path'] as String).readAsBytes(),
          );
          expect(decoded.width, closeTo((top['w'] as double) * 1280, 1));
          expect(decoded.height, closeTo((top['h'] as double) * 720, 1));
          decoded.dispose();
          final args = <String, Object?>{};
          result.addTo(args);
          expect(args['bitmaps'], same(result.items));
          await result.dispose();
          expect(await dir.exists(), isFalse);
        });
      },
    );

    test(
      'nothing to render yields the empty payload and no directory',
      () async {
        final result = await telestratorExportBitmaps(
          [
            _textLayer(
              't',
              'X',
              timing: const TelestratorTiming.window(
                startMs: 9000,
                endMs: 9500,
              ),
            ),
          ],
          trimStartMs: 0,
          trimEndMs: 1000,
          outputSize: const ui.Size(1280, 720),
        );
        expect(result.isEmpty, isTrue);
        final args = <String, Object?>{};
        result.addTo(args);
        expect(args.containsKey('bitmaps'), isFalse);
      },
    );
  });

  group('ui', () {
    testWidgets('text tool creates, edits, moves and ignores empty text', (
      tester,
    ) async {
      final c = TelestratorController()..tool = TelestratorTool.text;
      addTearDown(c.dispose);
      await tester.pumpWidget(
        _host(
          Center(
            child: SizedBox(
              width: 400,
              height: 225,
              child: TelestratorCanvas(controller: c, enabled: true),
            ),
          ),
        ),
      );

      // Empty text creates nothing.
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('review-canvas'))),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('draw-text-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('draw-text-accept')));
      await tester.pumpAndSettle();
      expect(c.texts, isEmpty);

      // New text.
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('review-canvas'))),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('draw-text-field')),
        'Bloqueo',
      );
      await tester.tap(find.byKey(const ValueKey('draw-text-accept')));
      await tester.pumpAndSettle();
      expect(c.texts.single.text, 'Bloqueo');
      expect(c.selectedText, 0);

      // Tapping the selected text edits it.
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('review-canvas'))),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Bloqueo'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('draw-text-field')),
        'Cierre',
      );
      await tester.tap(find.byKey(const ValueKey('draw-text-accept')));
      await tester.pumpAndSettle();
      expect(c.texts.single.text, 'Cierre');

      // Dragging moves it with one finger.
      final before = c.texts.single;
      await tester.dragFrom(
        tester.getCenter(find.byKey(const ValueKey('review-canvas'))),
        const Offset(80, 40),
      );
      await tester.pumpAndSettle();
      expect(c.texts.single.x, greaterThan(before.x));
      expect(c.texts.single.y, greaterThan(before.y));

      // Clearing the words removes it.
      c.editText(0, '  ');
      expect(c.texts, isEmpty);
    });

    testWidgets('toolbar offers the text tool with style and size controls', (
      tester,
    ) async {
      final c = TelestratorController();
      addTearDown(c.dispose);
      await tester.pumpWidget(
        _host(
          Align(
            alignment: Alignment.bottomCenter,
            child: TelestratorToolbar(controller: c),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('draw-tool-text')));
      await tester.pump();
      expect(c.tool, TelestratorTool.text);
      expect(find.byKey(const ValueKey('draw-text-size')), findsOneWidget);
      await tester.tap(find.text('Limpio'));
      await tester.pump();
      expect(c.textStyle, TextOverlayStyle.clean);
    });
  });
}
