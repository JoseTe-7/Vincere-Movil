import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/presentation/public_player_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';
import 'package:vincere_handball/l10n/app_localizations_en.dart';

/// A player platform that never decodes anything: it records every source it was asked to open and
/// fails the first [failures] of them with [error].
class _FakePlayerPlatform extends VideoPlayerPlatform with MockPlatformInterfaceMixin {
  _FakePlayerPlatform({this.failures = 0, this.error = 'Response code: 401'});

  final int failures;
  final String error;
  final opened = <DataSource>[];

  /// What the player reports as current position (the controller polls it while playing).
  Duration position = Duration.zero;

  /// Makes the player [id] fail while playing.
  void failLive(int id, String message) => _streams[id]!.addError(PlatformException(code: 'VideoError', message: message));
  final _streams = <int, StreamController<VideoEvent>>{};

  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) async => _streams.remove(playerId)?.close();

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    opened.add(options.dataSource);
    final id = opened.length;
    final controller = StreamController<VideoEvent>();
    _streams[id] = controller;
    if (id <= failures) {
      controller.addError(PlatformException(code: 'VideoError', message: error));
    } else {
      controller.add(VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 10),
        size: const Size(1280, 720),
      ));
    }
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _streams[playerId]!.stream;

  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> play(int playerId) async {}
  @override
  Future<void> pause(int playerId) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> seekTo(int playerId, Duration position) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<Duration> getPosition(int playerId) async => position;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox(key: ValueKey('fake-video-view'));
}

void main() {
  late VideoPlayerPlatform previous;
  late Directory tmp;

  setUp(() {
    previous = VideoPlayerPlatform.instance;
    tmp = Directory.systemTemp.createTempSync('vh_player_test_');
  });

  tearDown(() {
    VideoPlayerPlatform.instance = previous;
    tmp.deleteSync(recursive: true);
  });

  Widget app(Widget home) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  final l10n = AppLocalizationsEn();

  RemotePlayback remote(List<bool> refreshes) => RemotePlayback(
        uri: Uri.parse('https://fake.example/files/v1?alt=media'),
        headers: ({bool forceRefresh = false}) async {
          refreshes.add(forceRefresh);
          return {'Authorization': 'Bearer t${refreshes.length}'};
        },
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('streams with a fresh token and writes nothing to disk', (tester) async {
    final platform = _FakePlayerPlatform();
    VideoPlayerPlatform.instance = platform;
    final refreshes = <bool>[];
    await tester.pumpWidget(app(PublicPlayerPage(source: remote(refreshes), title: 'Clip')));
    await settle(tester);

    expect(find.byKey(const ValueKey('player-ready')), findsOneWidget);
    expect(refreshes, [false]);
    expect(platform.opened, hasLength(1));
    expect(platform.opened.single.sourceType, DataSourceType.network);
    expect(platform.opened.single.uri, contains('alt=media'));
    expect(platform.opened.single.httpHeaders, {'Authorization': 'Bearer t1'});
    expect(tmp.listSync(), isEmpty);
  });

  testWidgets('a rejected token restarts once with a forced refresh', (tester) async {
    final platform = _FakePlayerPlatform(failures: 1);
    VideoPlayerPlatform.instance = platform;
    final refreshes = <bool>[];
    await tester.pumpWidget(app(PublicPlayerPage(source: remote(refreshes), title: 'Clip')));
    await settle(tester);

    expect(refreshes, [false, true]);
    expect(platform.opened, hasLength(2));
    expect(platform.opened.last.httpHeaders, {'Authorization': 'Bearer t2'});
    expect(find.byKey(const ValueKey('player-ready')), findsOneWidget);
  });

  testWidgets('after the one retry fails it shows a readable error and does not loop', (tester) async {
    final platform = _FakePlayerPlatform(failures: 9);
    VideoPlayerPlatform.instance = platform;
    final refreshes = <bool>[];
    await tester.pumpWidget(app(PublicPlayerPage(source: remote(refreshes), title: 'Clip')));
    await settle(tester);

    expect(platform.opened, hasLength(2));
    expect(find.byKey(const ValueKey('player-error')), findsOneWidget);
    expect(find.text(l10n.clubPublicErrNotConnected), findsOneWidget);

    // Retry is explicit and starts again from a plain token.
    await tester.tap(find.byKey(const ValueKey('player-retry')));
    await settle(tester);
    expect(platform.opened.length, 4);
  });

  testWidgets('no connection says so', (tester) async {
    VideoPlayerPlatform.instance = _FakePlayerPlatform(failures: 9, error: 'Unable to resolve host');
    await tester.pumpWidget(app(PublicPlayerPage(source: remote([]), title: 'Clip')));
    await settle(tester);
    expect(find.text(l10n.clubCloudPlayerOffline), findsOneWidget);
  });

  testWidgets('a token that expires after stable playback is refreshed again', (tester) async {
    final platform = _FakePlayerPlatform(failures: 1);
    VideoPlayerPlatform.instance = platform;
    final refreshes = <bool>[];
    await tester.pumpWidget(app(PublicPlayerPage(source: remote(refreshes), title: 'Clip')));
    await settle(tester);
    expect(platform.opened, hasLength(2)); // first rejected, retry consumed, now playing

    platform.position = const Duration(seconds: 15);
    await settle(tester);
    platform.failLive(2, 'Response code: 401'); // the hour-long token expired
    await settle(tester);

    expect(platform.opened, hasLength(3));
    expect(refreshes, [false, true, true]);
    expect(find.byKey(const ValueKey('player-ready')), findsOneWidget);
  });

  testWidgets('a failure right after the retry does not loop', (tester) async {
    final platform = _FakePlayerPlatform(failures: 1);
    VideoPlayerPlatform.instance = platform;
    await tester.pumpWidget(app(PublicPlayerPage(source: remote([]), title: 'Clip')));
    await settle(tester);
    platform.failLive(2, 'Response code: 401');
    await settle(tester);
    expect(platform.opened, hasLength(2));
    expect(find.byKey(const ValueKey('player-error')), findsOneWidget);
  });

  testWidgets('a network drop while playing shows no connection and keeps the retry', (tester) async {
    final platform = _FakePlayerPlatform();
    VideoPlayerPlatform.instance = platform;
    final refreshes = <bool>[];
    await tester.pumpWidget(app(PublicPlayerPage(source: remote(refreshes), title: 'Clip')));
    await settle(tester);
    platform.failLive(1, 'Unable to resolve host');
    await settle(tester);

    expect(find.text(l10n.clubCloudPlayerOffline), findsOneWidget);
    expect(platform.opened, hasLength(1)); // no automatic restart
    expect(refreshes, [false]);

    // The explicit retry then works, and a later 401 can still be recovered.
    await tester.tap(find.byKey(const ValueKey('player-retry')));
    await settle(tester);
    expect(find.byKey(const ValueKey('player-ready')), findsOneWidget);
    platform.failLive(2, 'Response code: 401');
    await settle(tester);
    expect(platform.opened, hasLength(3));
    expect(refreshes.last, isTrue);
  });

  testWidgets('an unknown failure is a readable error, without restarting', (tester) async {
    final platform = _FakePlayerPlatform(failures: 9, error: 'boom');
    VideoPlayerPlatform.instance = platform;
    await tester.pumpWidget(app(PublicPlayerPage(source: remote([]), title: 'Clip')));
    await settle(tester);
    expect(platform.opened, hasLength(1));
    expect(find.text(l10n.clubPublicPlayerError), findsOneWidget);
  });

  testWidgets('a clip in the library plays from its file, with no token', (tester) async {
    final platform = _FakePlayerPlatform();
    VideoPlayerPlatform.instance = platform;
    await tester.pumpWidget(app(PublicPlayerPage(source: const LocalPlayback('/lib/c1.mp4'), title: 'Clip')));
    await settle(tester);
    expect(platform.opened.single.sourceType, DataSourceType.file);
    expect(find.byKey(const ValueKey('player-ready')), findsOneWidget);
  });

  test('error classification', () {
    expect(classifyPlayerError('Source error: Response code: 401'), ClubPublicErrorKind.notConnected);
    expect(classifyPlayerError('Response code: 403'), ClubPublicErrorKind.noPermission);
    expect(classifyPlayerError('java.net.UnknownHostException'), ClubPublicErrorKind.offline);
    expect(classifyPlayerError('boom'), ClubPublicErrorKind.unknown);
    expect(classifyPlayerError(const ClubPublicException(ClubPublicErrorKind.noPermission)), ClubPublicErrorKind.noPermission);
  });
}
