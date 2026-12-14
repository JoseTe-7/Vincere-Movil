import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club/club_providers.dart';
import 'package:vincere_handball/features/data_export/file_delivery.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/viewer/tags/tags.dart';
import 'package:vincere_handball/features/youtube_live/youtube_marks_store.dart';
import 'package:vincere_handball/features/youtube_live/youtube_player.dart';
import 'package:vincere_handball/features/youtube_live/youtube_web_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

class FakePlayer extends YoutubePlayer {
  FakePlayer(this.videoId);

  final String videoId;
  final calls = <String>[];
  bool isReady = true;
  int? error;
  int position = 20000;
  bool disposed = false;

  void fail(int code) {
    error = code;
    notifyListeners();
  }

  @override
  Widget buildView(BuildContext context) => const SizedBox(key: ValueKey('fake-video'));

  @override
  bool get ready => isReady;

  @override
  int? get errorCode => error;

  @override
  int get positionMs => position;

  @override
  int get durationMs => 600000;

  @override
  void seekTo(int ms) => calls.add('seek $ms');

  @override
  void play() => calls.add('play');

  @override
  void pause() => calls.add('pause');

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

class FakeStore implements MomentStore {
  final moments = <String, LinkedMomentRow>{};
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<LinkedMomentRow>> watch(String videoId) async* {
    List<LinkedMomentRow> now() => [
          for (final m in moments.values)
            if (m.sourceRef == videoId) m,
        ]..sort((a, b) => a.startMs.compareTo(b.startMs));
    yield now();
    await for (final _ in _changes.stream) {
      yield now();
    }
  }

  @override
  Future<void> upsert(LinkedMomentRow moment) async {
    moments[moment.id] = moment;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    moments.remove(id);
    _changes.add(null);
  }
}

void main() {
  const id = 'dQw4w9WgXcQ';
  late FakeStore store;
  late List<FakePlayer> players;
  late List<(String, String)> delivered;

  setUp(() {
    store = FakeStore();
    players = [];
    delivered = [];
  });

  Future<void> pump(WidgetTester tester, {bool library = true}) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        capabilitiesProvider.overrideWithValue(Capabilities.web),
        authorStampProvider.overrideWithValue(null),
        momentStoreProvider.overrideWithValue(library ? store : null),
        markTagSetsProvider.overrideWith((ref, l10n) async => [
              (id: 'set', name: 'Set', tags: const [ViewerTag(id: 'goal', name: 'Gol', color: 0xFF00FF00)]),
            ]),
        youtubePlayerFactoryProvider.overrideWithValue((videoId) {
          final player = FakePlayer(videoId);
          players.add(player);
          return player;
        }),
        fileDeliveryProvider.overrideWithValue((name, bytes, mime) async => delivered.add((name, utf8.decode(bytes)))),
      ],
      child: const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: YoutubeWebPage(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> load(WidgetTester tester, String link) async {
    await tester.enterText(find.byKey(const ValueKey('web-yt-link')), link);
    await tester.tap(find.byKey(const ValueKey('web-yt-load')));
    await tester.pumpAndSettle();
  }

  testWidgets('a bad link says so and opens nothing', (tester) async {
    await pump(tester);
    await load(tester, 'https://example.com');
    expect(find.text('No es un enlace de vídeo de YouTube.'), findsOneWidget);
    expect(players, isEmpty);
  });

  testWidgets('marks around the instant, replays with stop at the end, deletes and undoes', (tester) async {
    await pump(tester);
    await load(tester, 'https://youtu.be/$id');
    final player = players.single;
    expect(player.videoId, id);

    await tester.tap(find.byKey(const ValueKey('web-yt-pre-10')));
    await tester.tap(find.byKey(const ValueKey('web-yt-tag-goal')));
    await tester.pumpAndSettle();
    final mark = store.moments.values.single;
    expect((mark.startMs, mark.endMs, mark.sessionId, mark.sourceRef), (10000, 25000, 'yt:$id', id));
    expect(mark.tagIdsJson, '["goal"]');
    expect(find.text('0:10 – 0:25 · Gol'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('web-yt-mark-${mark.id}')));
    await tester.pump();
    expect(player.calls, ['seek 10000', 'play']);
    // The old position (past the end) must not stop it before the seek lands.
    player.position = 90000;
    await tester.pump(const Duration(milliseconds: 250));
    expect(player.calls, isNot(contains('pause')));
    player.position = 11000;
    await tester.pump(const Duration(milliseconds: 250));
    player.position = 25100;
    await tester.pump(const Duration(milliseconds: 250));
    expect(player.calls.last, 'pause');

    await tester.tap(find.byKey(ValueKey('web-yt-delete-${mark.id}')));
    await tester.pumpAndSettle();
    expect(store.moments, isEmpty);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(store.moments.keys, [mark.id]);
  });

  testWidgets('exports the marks as CSV with a link to each', (tester) async {
    await pump(tester);
    await load(tester, id);
    await tester.tap(find.byKey(const ValueKey('web-yt-mark')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('web-yt-export')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar datos CSV').last);
    await tester.pumpAndSettle();
    expect(delivered.single.$1, endsWith('.csv'));
    expect(delivered.single.$2, contains('https://youtu.be/$id?t=15'));
  });

  testWidgets('an embed the owner forbids explains itself', (tester) async {
    await pump(tester);
    await load(tester, id);
    players.single.fail(150);
    await tester.pumpAndSettle();
    expect(find.text('El propietario no permite ver este vídeo fuera de YouTube.'), findsOneWidget);
    expect(find.byKey(const ValueKey('web-yt-open')), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('web-yt-mark'))).onPressed, isNull);
  });

  testWidgets('loading another video disposes the previous player', (tester) async {
    await pump(tester);
    await load(tester, id);
    await load(tester, 'aaaaaaaaaaa');
    expect(players.first.disposed, isTrue);
    expect(players.last.disposed, isFalse);
  });

  testWidgets('without a library the video still plays and says why it cannot mark', (tester) async {
    await pump(tester, library: false);
    await load(tester, id);
    expect(find.byKey(const ValueKey('fake-video')), findsOneWidget);
    expect(find.byKey(const ValueKey('web-yt-mark')), findsNothing);
    expect(find.textContaining('Las marcas necesitan la biblioteca'), findsOneWidget);
  });
}
