

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/viewer/clips/clip_transfers.dart';
import 'package:vincere_handball/features/viewer/player/frame_timeline.dart';
import 'package:vincere_handball/features/viewer/player/player_platform.dart';
import 'package:vincere_handball/features/viewer/tags/tags.dart';
import 'package:vincere_handball/features/viewer/ui/review_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'fakes.dart';

void main() {
  late FakeVideo video;
  late FakePlatform platform;

  Future<void> pump(
    WidgetTester tester, {
    FrameTimeline? timeline,
    SeekRule rule = SeekRule.atOrAfter,
    String? clipFilePath,
  }) async {
    video = FakeVideo();
    platform = FakePlatform(video, timeline, rule);
    final clip = SessionClip(
      requestId: 'r1',
      seconds: 10,
      requestedAt: DateTime(2026, 10, 30, 12, 41),
      phase: SessionClipPhase.ready,
      stored: MemoryClip('c1', 1, path: clipFilePath),
    );
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReviewPage(clip: clip, playerFactory: () => video, platformFactory: (_) => platform),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }


  testWidgets('the tag picked in review is kept for the clip', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('review-tag')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tag').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('clip-tag-select-${TagsNotifier.bad}')));
    await tester.pumpAndSettle();
    final beforeSave = ProviderScope.containerOf(tester.element(find.byType(ReviewPage)));
    expect(beforeSave.read(clipTagsProvider), isEmpty, reason: 'Selections must not persist before Save.');
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(ReviewPage)));
    expect(container.read(clipTagsProvider), {'r1': [TagsNotifier.bad]});
    expect(find.text('Bad · 12:41'), findsOneWidget);
  });


  testWidgets('cancelling the tag picker does not change clip tags', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('review-tag')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tag').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('clip-tag-select-${TagsNotifier.bad}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(ReviewPage)));
    expect(container.read(clipTagsProvider), isEmpty);
  });

  testWidgets('autoplays in a loop, muted', (tester) async {
    await pump(tester);
    expect(video.value.isPlaying, isTrue);
    expect(video.value.isLooping, isTrue);
    expect(video.value.volume, 0);
  });

  testWidgets('tap on the video toggles play/pause', (tester) async {
    await pump(tester);
    platform.shown = const Duration(milliseconds: 500);
    await tester.tap(find.byKey(const ValueKey('review-video')));
    await tester.pumpAndSettle();
    expect(video.value.isPlaying, isFalse);
    await tester.tap(find.byKey(const ValueKey('review-video')));
    await tester.pumpAndSettle();
    expect(video.value.isPlaying, isTrue);
    expect(platform.awake, isFalse);
  });

  testWidgets('horizontal drag scrubs frame by frame and resumes playback', (tester) async {
    await pump(tester);
    platform.shown = Duration.zero;
    final drag = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('review-video'))));
    for (var i = 0; i < 20; i++) {
      await drag.moveBy(const Offset(ReviewPage.dragPixelsPerFrame, 0));
      await tester.pumpAndSettle();
    }
    // The first move is eaten by the drag slop; the rest move one frame each.
    expect(video.value.isPlaying, isFalse);
    expect(video.seeks.last, greaterThan(const Duration(milliseconds: 400)));
    final last = video.seeks.last;
    await drag.up();
    await tester.pumpAndSettle();
    expect(video.value.isPlaying, isTrue);
    expect(video.seeks.last, last);
  });

  testWidgets('speed buttons set the playback rate', (tester) async {
    await pump(tester);
    await tester.tap(find.textContaining('0.25'));
    await tester.pumpAndSettle();
    expect(video.value.playbackSpeed, 0.25);
  });
}


/// A 10 s, 30 fps controller without a platform player.
class FakeVideo extends VideoPlayerController {
  FakeVideo() : super.networkUrl(Uri.parse('blob:fake'));

  final seeks = <Duration>[];

  @override
  Future<void> initialize() async {
    value = value.copyWith(isInitialized: true, duration: const Duration(seconds: 10), size: const Size(1920, 1080));
  }

  @override
  Future<void> play() async => value = value.copyWith(isPlaying: true);

  @override
  Future<void> pause() async => value = value.copyWith(isPlaying: false);

  @override
  Future<void> setLooping(bool looping) async => value = value.copyWith(isLooping: looping);

  @override
  Future<void> setVolume(double volume) async => value = value.copyWith(volume: volume);

  @override
  Future<void> setPlaybackSpeed(double speed) async => value = value.copyWith(playbackSpeed: speed);

  @override
  Future<void> seekTo(Duration position) async {
    seeks.add(position);
    value = value.copyWith(position: position);
  }

  @override
  Future<Duration?> get position async => value.position;

}

class FakePlatform implements PlayerPlatform {
  FakePlatform(this.player, this.timeline, this.seekRule);

  final FakeVideo player;
  final FrameTimeline? timeline;
  Duration? shown;
  bool awake = false;

  @override
  final SeekRule seekRule;

  @override
  Future<FrameTimeline?> loadTimeline() async => timeline;

  @override
  Future<Duration?> shownFrameTime() async => shown;

  @override
  void keepAwake(bool on) => awake = on;

  @override
  void dispose() {}
}
