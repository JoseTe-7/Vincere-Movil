import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/analysis/analysis_providers.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/youtube_live/youtube_project_page.dart';
import 'package:vincere_handball/features/youtube_live/youtube_sync_panel.dart';

import 'support.dart';

const liveId = 'live:x';

/// A finished match: the second half kicked off 40 min after the first one, of 30 min halves.
AnalysisProjectRow match({String? video}) => AnalysisProjectRow(
      id: liveId,
      kind: AnalysisKind.live,
      title: 'Partido',
      videoId: video,
      kickoffEpochMs: 1000000,
      secondHalfKickoffEpochMs: 1000000 + 2400000,
      halfDurationMs: 1800000,
      isMatchActive: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

LinkedMomentRow liveMark(String id, int instant, {int period = 1}) => LinkedMomentRow(
      id: id,
      sessionId: liveId,
      sourceType: liveSourceType,
      sourceRef: liveId,
      startMs: 0,
      endMs: 0,
      instantMs: instant,
      preMs: 10000,
      postMs: 3000,
      period: period,
      title: id,
      tagIdsJson: '[]',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<Harness> open(WidgetTester tester, {String? video = videoId}) async {
    final h = Harness();
    await h.repo.upsertProject(match(video: video));
    await h.repo.upsertMark(liveMark('m1', 60000));
    // One minute into the second half (instants count from the first kickoff).
    await h.repo.upsertMark(liveMark('m2', 2460000, period: 2));
    await h.pump(tester, const YoutubeProjectPage(projectId: liveId), size: const Size(600, 3000));
    return h;
  }

  Future<Map<String, (int, int)>> windows(Harness h) async =>
      {for (final m in await h.repo.marks(liveId)) m.id: (m.startMs, m.endMs)};

  test('the base of a mark may fall before the start of the video', () {
    final project = match(video: videoId).copyWith(anchorFirstMs: const Value(-90000));
    expect(markBaseMs(liveMark('m', 60000), project), -30000);
  });

  testWidgets('links a video by its link', (tester) async {
    final h = await open(tester, video: null);
    await tapVisible(tester, byKey('ytsync-link'));
    await tester.enterText(byKey('ytsync-link-field'), 'https://youtu.be/$videoId');
    await tapVisible(tester, byKey('ytsync-link-ok'));
    expect((await h.repo.project(liveId))!.videoId, videoId);
    expect(h.players.single.videoId, videoId);
    expect(byKey('ytsync-start'), findsOneWidget);
  });

  testWidgets('anchors both halves, keeps fine tuning when synchronizing again, or drops it', (tester) async {
    final h = await open(tester);
    final player = h.players.single;

    player.position = 100000;
    await tapVisible(tester, byKey('ytsync-start'));
    // Without a second anchor the second half counts from the first kickoff, with a warning.
    expect(await windows(h), {'m1': (150000, 163000), 'm2': (2550000, 2563000)});
    expect(find.textContaining('puede haber desfase'), findsOneWidget);

    // The second kickoff is at 45 min of the video.
    player.position = 2700000;
    player.duration = 3600000;
    await tapVisible(tester, byKey('ytsync-second'));
    expect((await windows(h))['m2'], (2750000, 2763000));

    await tapVisible(tester, find.byKey(const Key('mark-row-m1')));
    await tapVisible(tester, byKey('ytsync-forward5'));
    await tapVisible(tester, byKey('ytsync-back1'));
    expect((await windows(h))['m1'], (154000, 167000));

    player.position = 110000;
    await tapVisible(tester, byKey('ytsync-resync'));
    await tapVisible(tester, byKey('ytsync-keep'));
    expect((await windows(h))['m1'], (164000, 177000));

    await tapVisible(tester, byKey('ytsync-resync'));
    await tapVisible(tester, byKey('ytsync-reset'));
    expect((await windows(h))['m1'], (160000, 173000));
  });

  testWidgets('here-it-is places every mark, and the clip start and end can be set', (tester) async {
    final h = await open(tester);
    final player = h.players.single;

    await tapVisible(tester, find.byKey(const Key('mark-row-m1')));
    // The video shows the mark at 0:30: the kickoff was before the video started.
    player.position = 30000;
    await tapVisible(tester, byKey('ytsync-here'));
    expect((await h.repo.project(liveId))!.anchorFirstMs, -30000);
    expect((await windows(h))['m1'], (20000, 33000));

    player.position = 25000;
    await tapVisible(tester, byKey('ytsync-set-start'));
    player.position = 40000;
    await tapVisible(tester, byKey('ytsync-set-end'));
    expect((await windows(h))['m1'], (25000, 40000));

    player.position = 90000;
    await tapVisible(tester, byKey('ytsync-current'));
    expect((await windows(h))['m1'], (85000, 100000));
  });

  testWidgets('marks past the end of the video are pointed out; a live stream is not checked', (tester) async {
    final h = await open(tester);
    final player = h.players.single;
    player
      ..duration = 300000
      ..position = 0;
    await tapVisible(tester, byKey('ytsync-start'));
    expect(find.text('1 marca cae fuera del vídeo'), findsOneWidget);
    player
      ..duration = 0
      ..emit();
    await tester.pumpAndSettle();
    expect(find.text('1 marca cae fuera del vídeo'), findsNothing);
    expect(find.textContaining('en directo'), findsOneWidget);
  });

  test('changing the video keeps the marks and asks for a new kickoff', () async {
    final h = Harness();
    addTearDown(h.db.close);
    await h.repo.upsertProject(match(video: videoId));
    await h.repo.upsertMark(liveMark('m1', 60000).copyWith(adjustMs: const Value(2000)));
    await h.repo.applyAnchors(liveId, first: 100000);
    await linkProjectVideo(h.repo, (await h.repo.project(liveId))!, 'aaaaaaaaaaa');
    final project = (await h.repo.project(liveId))!;
    expect((project.videoId, project.anchorFirstMs, project.anchorSecondMs), ('aaaaaaaaaaa', null, null));
    final mark = (await h.repo.marks(liveId)).single;
    expect((mark.instantMs, mark.adjustMs, mark.startMs), (60000, 2000, 52000));
  });
}
