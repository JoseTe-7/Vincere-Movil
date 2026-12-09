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
import 'package:vincere_handball/app/theme.dart';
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
  final themes = <String, ThemeData Function()>{
    'claro': () => AppTheme.light(),
    'oscuro': () => AppTheme.dark(),
    'azul vincere': () => AppTheme.vincere(),
  };

  for (final entry in themes.entries) {
    for (final restoreError in [false, true]) {
      testWidgets('ClipEditPage sin overflow 360x640 textScale 2 tema ${entry.key}${restoreError ? ' con error de restauracion' : ''}', (tester) async {
        final platform = _RecordingPlatform();
        VideoPlayerPlatform.instance = platform;
        final db = LibraryDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final export = Completer<String?>();
        final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(const MethodChannel('instant_replay/export'), (call) => export.future);
        addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel('instant_replay/export'), null));
        tester.view.physicalSize = const Size(720, 1280);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(() {
          tester.view.reset();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        final dir = Directory.systemTemp.createTempSync('clip_edit_overflow');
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
            theme: entry.value(),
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
                clipId: 'src',
                seconds: 10,
                requestedAt: DateTime(2026),
                phase: SessionClipPhase.ready,
                stored: _FakeStoredClip(path),
              ),
              tags: const [],
            ),
          ),
        ));
        await _settle(tester);
        expect(tester.takeException(), isNull);
        if (restoreError) {
          await tester.tap(find.byKey(const ValueKey('clip-edit-save')), warnIfMissed: false);
          await _settle(tester);
          platform.failCreate = true;
          export.complete(null);
          await _settle(tester);
          expect(find.byKey(const ValueKey('clip-edit-restore-retry')), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        for (final tool in ['clip-tool-speed', 'clip-tool-zoom', 'clip-tool-trim']) {
          await tester.tap(find.byKey(ValueKey(tool)), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull, reason: tool);
        }
        await tester.pumpWidget(const SizedBox());
        await _settle(tester, 2);
      });
    }
  }
}
