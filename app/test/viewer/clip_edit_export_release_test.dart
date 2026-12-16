import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/viewer/clips/clip_transfers.dart';
import 'package:vincere_handball/features/viewer/ui/clip_edit_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'fakes.dart';

/// Video backend that records creations, disposals and seeks, so the controller lifecycle is observable.
class _RecordingPlatform extends VideoPlayerPlatform with MockPlatformInterfaceMixin {
  int _next = 0;
  final created = <int>[];
  final disposed = <int>[];
  final seeks = <int, List<Duration>>{};
  bool failCreate = false;

  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) async => disposed.add(playerId);

  @override
  Future<int?> create(DataSource dataSource) async {
    if (failCreate && created.isNotEmpty) throw PlatformException(code: 'codec', message: 'no codec capacity');
    final id = ++_next;
    created.add(id);
    return id;
  }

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
  Future<void> seekTo(int playerId, Duration position) async => (seeks[playerId] ??= []).add(position);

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

Future<void> _settle(WidgetTester tester, [int rounds = 12]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
  }
}

void main() {
  late _RecordingPlatform platform;
  late LibraryDatabase db;
  late Completer<String?> export;
  late bool exportStarted;

  setUp(() {
    platform = _RecordingPlatform();
    VideoPlayerPlatform.instance = platform;
    db = LibraryDatabase(NativeDatabase.memory());
    export = Completer<String?>();
    exportStarted = false;
    TestDefaultBinaryMessenger? messenger;
    messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('instant_replay/export'), (call) {
      if (call.method == 'trimAnnotate') {
        exportStarted = true;
        return export.future;
      }
      return Future<Object?>.value();
    });
    addTearDown(() {
      messenger!.setMockMethodCallHandler(const MethodChannel('instant_replay/export'), null);
    });
  });

  tearDown(() async {
    await db.close();
  });

  /// Opens the editor on top of a base route (so it can be popped) and waits until it is ready.
  Future<void> openEditor(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('clip_edit_release');
    addTearDown(() => dir.existsSync() ? dir.deleteSync(recursive: true) : null);
    final path = '${dir.path}${Platform.pathSeparator}clip.mp4';
    File(path).writeAsBytesSync([0]);
    await tester.runAsync(() async {
      final session = await db.createSession(name: 's', type: SessionType.values.first);
      final now = DateTime(2026);
      await db.addClip(ClipsCompanion.insert(
        id: 'src',
        sessionId: session.id,
        requestedAt: now,
        filePath: path,
        sizeBytes: 1,
        createdAt: now,
        updatedAt: now,
      ));
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [libraryDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              key: const ValueKey('open-editor'),
              onPressed: () => Navigator.of(context).push<bool>(MaterialPageRoute(
                builder: (_) => ClipEditPage(
                  clip: SessionClip(
                    requestId: 'r',
                    clipId: 'src',
                    seconds: 10,
                    requestedAt: DateTime(2026),
                    phase: SessionClipPhase.ready,
                    stored: _FakeStoredClip(path),
                  ),
                  tags: const [],
                ),
              )),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('open-editor')));
    await _settle(tester);
  }

  Future<void> startExport(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('clip-edit-save')));
    await _settle(tester);
    expect(exportStarted, isTrue);
  }

  testWidgets('durante la exportacion se libera el controller y al terminar se reinicializa en la misma posicion', (tester) async {
    await openEditor(tester);
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(platform.created, [1]);

    // Move the preview to a non-zero frame.
    await tester.tap(find.byIcon(Icons.skip_next));
    await _settle(tester, 4);
    final before = platform.seeks[1]!.last;
    expect(before, greaterThan(Duration.zero));

    await startExport(tester);
    expect(platform.disposed, [1], reason: 'the decoder is freed during the export');
    expect(find.byType(VideoPlayer), findsNothing);
    expect(find.byKey(const ValueKey('clip-edit-player-released')), findsOneWidget);

    // The export fails: the preview comes back where it was.
    export.complete(null); // no output file: the save fails
    await _settle(tester);
    expect(platform.created, [1, 2]);
    expect(platform.seeks[2]!.last, before);
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(find.byKey(const ValueKey('clip-edit-player-released')), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await _settle(tester, 2);
    expect(platform.disposed, containsAll([1, 2]));
    expect(tester.takeException(), isNull);
  });

  testWidgets('si no se puede reinicializar muestra el error y reintentar recupera el reproductor', (tester) async {
    await openEditor(tester);
    await startExport(tester);
    platform.failCreate = true;
    export.complete(null);
    await _settle(tester);
    expect(find.byKey(const ValueKey('clip-edit-restore-retry')), findsOneWidget);
    expect(find.byType(VideoPlayer), findsNothing);
    expect(tester.takeException(), isNull);

    platform.failCreate = false;
    await tester.tap(find.byKey(const ValueKey('clip-edit-restore-retry')));
    await _settle(tester);
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(find.byKey(const ValueKey('clip-edit-restore-retry')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('salir durante la exportacion no lanza excepciones ni recrea el controller', (tester) async {
    await openEditor(tester);
    await startExport(tester);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ClipEditPage), findsNothing);

    // The late native result is ignored.
    export.complete(null);
    await _settle(tester);
    expect(platform.created, [1], reason: 'no controller is created after leaving');
    expect(tester.takeException(), isNull);
  });
}
