import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';
import 'package:vincere_handball/features/viewer/ui/telestrator_layer_timeline.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

/// In-memory [ClipLayerRepository]: records what the editor would write to the sidecar.
class _FakeRepo implements ClipLayerRepository {
  List<OverlayLayer> stored = [];
  int writes = 0;

  @override
  Future<List<OverlayLayer>> load(String clipPath) async => layersByZ(stored);

  @override
  Future<void> upsert(String clipPath, OverlayLayer layer) async => stored = upsertElement(stored, layer);

  @override
  Future<void> remove(String clipPath, String layerId) async => stored = removeElementById(stored, layerId);

  @override
  Future<void> replaceAll(String clipPath, List<OverlayLayer> layers) async {
    writes++;
    stored = layers;
  }
}

TelestratorElement _layer(
  String id,
  int start,
  int end, {
  OverlayLayerKind kind = OverlayLayerKind.arrow,
  int z = 0,
  int color = 0xFFFF0000,
}) =>
    TelestratorElement(
      id: id,
      atMs: start,
      strokes: [
        {
          'color': color,
          'points': [
            [0.1, 0.1]
          ],
        },
      ],
      timing: TelestratorTiming.window(startMs: start, endMs: end),
      kind: kind,
      z: z,
    );

/// Timeline wired like the editor page: edits land in [_Harness.layers] and the fake repository.
class _Harness extends StatefulWidget {
  const _Harness({required this.initial, required this.repo, this.durationMs = 10000, this.scale = 1.0});

  final List<TelestratorElement> initial;
  final _FakeRepo repo;
  final int durationMs;
  final double scale;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late List<TelestratorElement> layers = widget.initial;
  final position = ValueNotifier<int>(1500);
  String? selected;

  void _persist() => widget.repo.replaceAll('clip.mp4', layers);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(widget.scale)),
        child: child!,
      ),
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: TelestratorLayerTimeline(
              layers: layers,
              selectedId: selected,
              durationMs: widget.durationMs,
              trimStartMs: 0,
              trimEndMs: widget.durationMs,
              positionMs: position,
              onSelect: (id) => setState(() => selected = id),
              onTimingChanged: (id, t) {
                setState(() => layers = [
                      for (final l in layers) l.id == id ? l.copyWith(timing: t) : l,
                    ]);
                _persist();
              },
              onDelete: (id) {
                setState(() {
                  layers = removeElementById(layers, id);
                  selected = null;
                });
                _persist();
              },
              onMoveZ: (id, d) {
                setState(() => layers = moveLayerZ(layers, id, d));
                _persist();
              },
              onEdit: (_) {},
              onDuplicate: (id) {
                final l = layers.firstWhere((l) => l.id == id);
                setState(() => layers = [...layers, l.copyWith(id: '$id-copy', z: nextLayerZ(layers))]);
                _persist();
              },
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _pump(
  WidgetTester tester,
  List<TelestratorElement> layers,
  _FakeRepo repo, {
  Size size = const Size(390, 844),
  int durationMs = 10000,
  double scale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_Harness(initial: layers, repo: repo, durationMs: durationMs, scale: scale));
  await tester.pumpAndSettle();
}

Finder _bar(String id) => find.byKey(ValueKey('telestrator-layer-$id'));

void main() {
  testWidgets('pinta una barra por capa con icono de tipo y rango', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [
      _layer('a', 2000, 5000, kind: OverlayLayerKind.arrow),
      _layer('z', 6000, 9000, kind: OverlayLayerKind.zone, z: 1),
      _layer('s', 1000, 3000, kind: OverlayLayerKind.spot, z: 2),
    ], repo, size: const Size(844, 390));
    expect(_bar('a'), findsOneWidget);
    expect(_bar('z'), findsOneWidget);
    expect(_bar('s'), findsOneWidget);
    expect(find.descendant(of: _bar('a'), matching: find.byIcon(Icons.north_east)), findsOneWidget);
    expect(find.descendant(of: _bar('z'), matching: find.byIcon(Icons.pentagon_outlined)), findsOneWidget);
    expect(find.descendant(of: _bar('s'), matching: find.byIcon(Icons.flashlight_on_outlined)), findsOneWidget);
    expect(find.descendant(of: _bar('a'), matching: find.text('0:02–0:05')), findsOneWidget);
    expect(find.text('Capas · 3'), findsOneWidget);
  });

  testWidgets('las capas solapadas se apilan en carriles distintos', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [
      _layer('a', 1000, 6000),
      _layer('b', 2000, 7000, z: 1),
      _layer('c', 8000, 9500, z: 2),
    ], repo);
    final ya = tester.getTopLeft(_bar('a')).dy;
    final yb = tester.getTopLeft(_bar('b')).dy;
    final yc = tester.getTopLeft(_bar('c')).dy;
    expect(yb, isNot(ya));
    expect(yc, ya); // no overlap with `a`: reuses its lane
  });

  testWidgets('tap selecciona y muestra las acciones; borrar la quita y persiste', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [_layer('a', 2000, 5000), _layer('b', 6000, 8000, z: 1)], repo);
    expect(find.byKey(const ValueKey('telestrator-layer-delete')), findsNothing);

    await tester.tap(_bar('a'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Flecha · 0:02.0'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('telestrator-layer-delete'))).onPressed, isNotNull);
    expect(find.byKey(const ValueKey('telestrator-layer-edit')), findsOneWidget);
    expect(find.byKey(const ValueKey('telestrator-layer-duplicate')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('telestrator-layer-delete')));
    await tester.pumpAndSettle();
    expect(_bar('a'), findsNothing);
    expect(_bar('b'), findsOneWidget);
    expect(repo.stored.map((l) => l.id), ['b']);
  });

  testWidgets('los tiradores cambian inicio y fin (minimo 500 ms) y el cuerpo mueve', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [_layer('w1', 2000, 6000)], repo);
    await tester.tap(_bar('w1'));
    await tester.pumpAndSettle();

    // 390 px - 32 padding = 358 px for 10 s -> ~35.8 px/s.
    await tester.drag(find.byKey(const ValueKey('telestrator-handle-end-w1')), const Offset(36, 0));
    await tester.pumpAndSettle();
    expect(repo.stored.single.timing.endMs!, closeTo(7000, 450));
    expect(repo.stored.single.timing.startMs, 2000);

    await tester.drag(find.byKey(const ValueKey('telestrator-handle-start-w1')), const Offset(36, 0));
    await tester.pumpAndSettle();
    expect(repo.stored.single.timing.startMs, closeTo(3000, 450));

    await tester.drag(find.byKey(const ValueKey('telestrator-handle-end-w1')), const Offset(-390, 0));
    await tester.pumpAndSettle();
    final t = repo.stored.single.timing;
    expect(t.endMs! - t.startMs, greaterThanOrEqualTo(telestratorWindowMinMs));

    final before = repo.stored.single.timing;
    await tester.drag(_bar('w1'), const Offset(36, 0));
    await tester.pumpAndSettle();
    final moved = repo.stored.single.timing;
    expect(moved.startMs, greaterThan(before.startMs));
    expect(moved.windowMs, before.windowMs);
  });

  testWidgets('los tiradores tienen un area tactil de al menos 44 dp', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [_layer('w1', 1000, 9000)], repo);
    await tester.tap(_bar('w1'));
    await tester.pumpAndSettle();
    for (final side in ['start', 'end']) {
      final size = tester.getSize(find.byKey(ValueKey('telestrator-handle-$side-w1')));
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
    }
  });

  testWidgets('la barra de capa tiene un area tactil de al menos 44 dp de alto', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [_layer('w1', 1000, 9000)], repo);
    expect(tester.getSize(_bar('w1')).height, greaterThanOrEqualTo(44));
  });

  testWidgets('subir y bajar cambia el orden z', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [_layer('a', 1000, 3000), _layer('b', 4000, 6000, z: 1)], repo);
    await tester.tap(_bar('a'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('telestrator-layer-backward'))).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('telestrator-layer-forward')));
    await tester.pumpAndSettle();
    final byId = {for (final l in repo.stored) l.id: l.z};
    expect(byId['a']! > byId['b']!, isTrue);
  });

  testWidgets('duplicar anade una capa', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, [_layer('a', 1000, 3000)], repo);
    await tester.tap(_bar('a'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('telestrator-layer-duplicate')));
    await tester.pumpAndSettle();
    expect(repo.stored.length, 2);
    expect(_bar('a-copy'), findsOneWidget);
  });

  for (final size in const [Size(390, 844), Size(844, 390)]) {
    testWidgets('sin overflow en ${size.width.toInt()}x${size.height.toInt()} con textScale 2 y clip largo', (tester) async {
      final repo = _FakeRepo();
      final layers = [
        for (var i = 0; i < 8; i++)
          _layer('l$i', 2000 + i * 3000, 6000 + i * 3000,
              kind: OverlayLayerKind.values[i % 5], z: i, color: 0xFF000000 + i * 0x20304),
      ];
      await _pump(tester, layers, repo, size: size, durationMs: 60000, scale: 2.0);
      expect(tester.takeException(), isNull);
      await tester.tap(_bar('l1'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Zoom in and out stays valid.
      await tester.tap(find.byKey(const ValueKey('telestrator-zoom-in')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('telestrator-zoom-out')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sin capas muestra la ayuda y no desborda', (tester) async {
    final repo = _FakeRepo();
    await _pump(tester, const [], repo, size: const Size(390, 844), scale: 2.0);
    expect(find.textContaining('Confirmar capa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
