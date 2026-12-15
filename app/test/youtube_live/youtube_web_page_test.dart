import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/features/youtube_live/youtube_project_page.dart';
import 'package:vincere_handball/features/youtube_live/youtube_section_page.dart';
import 'package:vincere_handball/features/youtube_live/youtube_web_page.dart';

import 'support.dart';

void main() {
  Future<void> load(WidgetTester tester, String link) async {
    await tester.enterText(byKey('web-yt-link'), link);
    await tester.tap(byKey('web-yt-load'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> mark(WidgetTester tester) => tapVisible(tester, byKey('markpad-mark'));

  testWidgets('a bad link says so and opens nothing', (tester) async {
    final h = Harness();
    await h.pump(tester, const YoutubeWebPage());
    await load(tester, 'https://example.com');
    expect(find.text('No es un enlace de vídeo de YouTube.'), findsOneWidget);
    expect(h.players, isEmpty);
  });

  testWidgets('a new video has no project until the first mark, which is saved in it', (tester) async {
    final h = Harness();
    await h.pump(tester, const YoutubeWebPage());
    await load(tester, 'https://youtu.be/$videoId');
    expect(h.players.single.videoId, videoId);
    expect(await h.repo.project(projectId), isNull);
    expect(byKey('ytp-save'), findsOneWidget);

    h.players.single.position = 20000;
    await mark(tester);
    final project = (await h.repo.project(projectId))!;
    expect((project.videoId, project.url), (videoId, 'https://youtu.be/$videoId'));
    final row = (await h.repo.marks(projectId)).single;
    expect((row.sourceType, row.sourceRef, row.instantMs, row.startMs, row.endMs),
        ('youtube', videoId, 20000, 10000, 23000));
    expect(byKey('ytp-save'), findsNothing);
  });

  testWidgets('a saved link opens its project; the list continues it and see all shows every one', (tester) async {
    final h = Harness();
    await h.repo.upsertProject(youtubeProject());
    for (var i = 1; i <= 3; i++) {
      await h.repo.upsertProject(youtubeProject(id: 'yt:aaaaaaaaaa$i', title: 'Otro $i'));
    }
    await h.repo.upsertMark(videoMark('m1', 20000));
    await h.pump(tester, const YoutubeWebPage());
    expect(find.textContaining('Otro'), findsNWidgets(3));
    expect(find.text('Final'), findsNothing);
    await tapVisible(tester, byKey('ytp-see-all'));
    expect(find.textContaining('Otro'), findsNWidgets(3));
    expect(find.text('Final'), findsOneWidget);
    expect(find.textContaining('Sin equipo · 1 marca'), findsOneWidget);

    await load(tester, videoId);
    expect(find.byType(YoutubeProjectPage), findsOneWidget);
    expect(find.text('Este vídeo ya tenía un proyecto: se ha abierto.'), findsOneWidget);
    expect(find.text('Final'), findsOneWidget);
  });

  testWidgets('marks of an older version get a project and are not lost', (tester) async {
    final h = Harness();
    await h.db.upsertLinkedMoment(videoMark('old', 20000));
    await h.pump(tester, const YoutubeWebPage());
    expect(byKey('ytp-project-$projectId'), findsOneWidget);
    expect((await h.repo.marks(projectId)).single.id, 'old');
  });

  testWidgets('save project creates it without marks', (tester) async {
    final h = Harness();
    await h.pump(tester, const YoutubeProjectPage(projectId: projectId));
    await tapVisible(tester, byKey('ytp-save'));
    expect((await h.repo.project(projectId))!.title, 'YouTube $videoId');
  });

  testWidgets('reopens paused where it was and remembers the position', (tester) async {
    final h = Harness();
    await h.repo.upsertProject(youtubeProject(lastPositionMs: 90000));
    await h.pump(tester, const YoutubeProjectPage(projectId: projectId));
    final player = h.players.single;
    player.position = 0;
    player.emit();
    await tester.pumpAndSettle();
    expect(player.calls, ['restore 90000']);
    expect(find.text('Retomado en 1:30'), findsOneWidget);

    // Every five seconds.
    player.position = 95000;
    await tester.pump(const Duration(seconds: 5));
    expect((await h.repo.project(projectId))!.lastPositionMs, 95000);

    // On pause.
    player
      ..isPlaying = true
      ..emit();
    player
      ..position = 99000
      ..isPlaying = false
      ..emit();
    await tester.pumpAndSettle();
    expect((await h.repo.project(projectId))!.lastPositionMs, 99000);

    // When the app goes to the background.
    player.position = 120000;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    expect((await h.repo.project(projectId))!.lastPositionMs, 120000);
    expect(player.calls.last, 'pause');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    // On leaving.
    player.position = 130000;
    await tester.pumpWidget(const SizedBox());
    expect((await h.repo.project(projectId))!.lastPositionMs, 130000);
    expect(player.disposed, isTrue);
  });

  testWidgets('a mark replays with stop at its end and the data export links to it', (tester) async {
    final h = Harness();
    await h.repo.upsertProject(youtubeProject());
    await h.repo.upsertMark(videoMark('m1', 20000, rating: 'positive'));
    await h.pump(tester, const YoutubeProjectPage(projectId: projectId));
    final player = h.players.single;

    // Past the end of the mark until the seek lands.
    player.position = 90000;
    await tapVisible(tester, find.byKey(const Key('mark-row-m1')));
    expect(player.calls, ['seek 10000', 'play']);
    await tester.pump(const Duration(milliseconds: 250));
    expect(player.calls, isNot(contains('pause')));
    player.position = 11000;
    await tester.pump(const Duration(milliseconds: 250));
    player.position = 23100;
    await tester.pump(const Duration(milliseconds: 250));
    expect(player.calls.last, 'pause');

    await tapVisible(tester, byKey('web-yt-export'));
    await tester.tap(find.text('Exportar datos CSV').last);
    await tester.pumpAndSettle();
    expect(h.delivered.single.$1, endsWith('.csv'));
    expect(h.delivered.single.$2, contains('https://youtu.be/$videoId?t=10'));
  });

  testWidgets('a video that cannot be embedded keeps its marks and explains itself', (tester) async {
    final h = Harness();
    await h.repo.upsertProject(youtubeProject());
    await h.repo.upsertMark(videoMark('m1', 20000));
    await h.pump(tester, const YoutubeProjectPage(projectId: projectId));
    h.players.single.fail(100);
    await tester.pumpAndSettle();
    expect(find.textContaining('Tus marcas siguen disponibles'), findsOneWidget);
    expect(byKey('web-yt-open'), findsOneWidget);
    expect(find.byKey(const Key('mark-row-m1')), findsOneWidget);
  });

  testWidgets('deleting a project asks first and takes its marks', (tester) async {
    final h = Harness();
    await h.repo.upsertProject(youtubeProject());
    await h.repo.upsertMark(videoMark('m1', 20000));
    await h.pump(tester, const YoutubeWebPage());
    await tapVisible(tester, byKey('ytp-project-$projectId'));
    await tapVisible(tester, byKey('ytp-menu'));
    await tester.tap(find.text('Borrar proyecto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('el proyecto y su marca'), findsOneWidget);
    await tapVisible(tester, byKey('ytp-delete-ok'));
    expect(await h.repo.project(projectId), isNull);
    expect(await h.repo.marks(projectId), isEmpty);
    expect(find.byType(YoutubeProjectPage), findsNothing);
  });

  testWidgets('without a library the video still plays and says why it cannot mark', (tester) async {
    final h = Harness(library: false);
    await h.pump(tester, const YoutubeProjectPage(projectId: projectId));
    expect(byKey('fake-video'), findsOneWidget);
    expect(find.byKey(const Key('markpad-mark')), findsNothing);
    expect(find.textContaining('Las marcas necesitan la biblioteca'), findsOneWidget);
  });

  testWidgets('a deleted live project says it no longer exists', (tester) async {
    final h = Harness();
    await h.pump(tester, const YoutubeProjectPage(projectId: 'live:gone'));
    expect(find.text('Este proyecto ya no existe.'), findsOneWidget);
    expect(h.players, isEmpty);
  });

  testWidgets('on web the clip export explains itself and offers the data files', (tester) async {
    final h = Harness();
    await h.repo.upsertProject(youtubeProject());
    await h.repo.upsertMark(videoMark('m1', 20000));
    await h.pump(tester, const YoutubeProjectPage(projectId: projectId));
    await tapVisible(tester, byKey('ytx-open'));
    expect(find.textContaining('solo está disponible en la app de Android'), findsOneWidget);
    await tapVisible(tester, byKey('ytx-csv'));
    expect(h.delivered.single.$1, endsWith('.csv'));
  });

  testWidgets('on Android the section offers marking and the saved projects', (tester) async {
    final h = Harness(capabilities: Capabilities.nativeAndroid);
    await h.repo.upsertProject(youtubeProject());
    await h.pump(tester, const YoutubeSectionPage());
    expect(byKey('ytp-project-$projectId'), findsOneWidget);
    await tapVisible(tester, byKey('ytp-mark-video'));
    expect(find.byType(YoutubeWebPage), findsOneWidget);
  });

  testWidgets('large text does not overflow, on a phone and on a wide screen', (tester) async {
    for (final size in const [Size(360, 740), Size(1280, 800)]) {
      final h = Harness(capabilities: Capabilities.nativeAndroid);
      await h.repo.upsertProject(youtubeProject());
      await h.repo.upsertMark(videoMark('m1', 20000));
      await h.pump(tester, const YoutubeProjectPage(projectId: projectId), textScale: 2, size: size);
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.scrollUntilVisible(find.byKey(const Key('mark-row-m1')), 200,
          // The history list: the header has a scrollable of its own (its actions).
          scrollable: find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first);
      await tapVisible(tester, find.byKey(const Key('mark-row-m1')));
      expect(tester.takeException(), isNull, reason: 'tuner at $size');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
