import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:vincere_handball/features/viewer/clips/clip_drawings.dart';
import 'package:vincere_handball/features/viewer/clips/clip_transfers.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';
import 'package:vincere_handball/features/viewer/ui/clip_edit_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'fakes.dart';

/// Minimal video backend: a 10 s, 16:9 video that never plays.
class _FakeVideoPlatform extends VideoPlayerPlatform with MockPlatformInterfaceMixin {
  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) async {}

  @override
  Future<int?> create(DataSource dataSource) async => 1;

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => Stream.value(VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 10),
        size: const Size(1920, 1080),
      ));

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> play(int playerId) async {}

  @override
  Future<void> pause(int playerId) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Widget buildView(int playerId) => const SizedBox.expand();

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
}

class _FakeStoredClip extends MemoryClip {
  _FakeStoredClip(String path) : super('clip', 1, path: path);

  @override
  VideoPlayerController createPlayer() => VideoPlayerController.networkUrl(Uri.parse('https://example.invalid/clip.mp4'));
}

TelestratorElement _layer(int i) => TelestratorElement(
      id: 'l$i',
      atMs: 1000,
      strokes: const [
        {
          'color': 0xFFFF0000,
          'points': [
            [0.1, 0.1]
          ],
        },
      ],
      // All layers overlap so each one needs its own lane.
      timing: TelestratorTiming.window(startMs: 1000, endMs: 6000),
      kind: OverlayLayerKind.arrow,
      z: i,
    );


/// Opens the editor at [size] with [layers] drawn layers and waits for the player and the sidecar.
Future<void> _open(WidgetTester tester, Size size, int layers) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('clip_edit_layout');
  addTearDown(() => dir.existsSync() ? dir.deleteSync(recursive: true) : null);
  final path = '${dir.path}${Platform.pathSeparator}clip.mp4';
  File(path).writeAsBytesSync([0]);
  if (layers > 0) {
    await tester.runAsync(() => ClipDrawingsStore.saveLayers(path, [for (var i = 0; i < layers; i++) _layer(i)]));
  }
  await tester.pumpWidget(ProviderScope(
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: ClipEditPage(
        clip: SessionClip(
          requestId: 'r',
          seconds: 10,
          requestedAt: DateTime(2026),
          phase: SessionClipPhase.ready,
          stored: _FakeStoredClip(path),
        ),
        tags: const [],
      ),
    ),
  ));
  // Let the sidecar I/O (real async) complete, then settle the UI.
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
  }
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Size _playerSize(WidgetTester tester) => tester.getSize(find.byType(VideoPlayer));

void main() {
  setUp(() { VideoPlayerPlatform.instance = _FakeVideoPlatform(); });

  testWidgets('el reproductor mantiene su altura con 1, 5 y 12 capas', (tester) async {
    final heights = <double>[];
    for (final n in [1, 5, 12]) {
      await _open(tester, const Size(360, 640), n);
      expect(tester.takeException(), isNull, reason: '$n capas');
      heights.add(_playerSize(tester).height);
      await tester.pumpWidget(const SizedBox());
    }
    expect(heights[1], heights[0]);
    expect(heights[2], heights[0]);
    // 58% of the usable height guarantees a tall enough area (the 16:9 picture fits inside it).
    expect(heights[0], greaterThan(150));
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(768, 1024), Size(1280, 800)]) {
    testWidgets('sin overflow en ${size.width.toInt()}x${size.height.toInt()} con 12 capas y paneles', (tester) async {
      await _open(tester, size, 12);
      expect(tester.takeException(), isNull);
      for (final tool in ['clip-tool-speed', 'clip-tool-zoom', 'clip-tool-trim']) {
        await tester.tap(find.byKey(ValueKey(tool)));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: tool);
      }
      expect(find.byKey(const ValueKey('clip-edit-save')), findsOneWidget);
      expect(find.byKey(const ValueKey('clip-edit-play-pause')), findsOneWidget);
    });
  }

  testWidgets('abrir el panel de velocidad o zoom no cambia el alto del reproductor', (tester) async {
    await _open(tester, const Size(360, 640), 5);
    final before = _playerSize(tester);
    await tester.tap(find.byKey(const ValueKey('clip-tool-speed')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('clip-speed-add')), findsOneWidget);
    expect(_playerSize(tester), before);
    await tester.tap(find.byKey(const ValueKey('clip-tool-zoom')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('clip-zoom-add')), findsOneWidget);
    expect(_playerSize(tester), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('con muchas capas el timeline hace scroll interno y no crece', (tester) async {
    await _open(tester, const Size(360, 640), 12);
    final timeline = find.byKey(const ValueKey('telestrator-timeline-scroll'));
    expect(tester.getSize(timeline).height, lessThanOrEqualTo(220));
    final lanes = find.byKey(const ValueKey('telestrator-lanes-scroll'));
    final scrollable = tester.state<ScrollableState>(find.descendant(of: lanes, matching: find.byType(Scrollable)));
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    await tester.drag(lanes, const Offset(0, -80));
    await tester.pump();
    expect(scrollable.position.pixels, greaterThan(0));
  });
}
