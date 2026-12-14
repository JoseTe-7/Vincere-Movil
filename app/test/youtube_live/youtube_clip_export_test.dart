import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/features/analysis/analysis_providers.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/data/templates.dart';
import 'package:vincere_handball/features/youtube_live/youtube_clip_export.dart';
import 'package:vincere_handball/features/youtube_live/youtube_media_gateway.dart';
import 'package:vincere_handball/features/youtube_live/youtube_project_page.dart';

import 'support.dart';

const target = YoutubeExportTarget(name: 'Final', templateId: BuiltInTemplates.generic);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Harness h;
  late ProviderContainer container;

  setUp(() async {
    h = Harness(capabilities: Capabilities.nativeAndroid);
    container = ProviderContainer(overrides: await h.overrides());
    await h.repo.upsertProject(youtubeProject());
    await h.repo.upsertMark(videoMark('a', 20000, rating: 'favorite', players: '["p1","p2"]'));
    await h.repo.upsertMark(videoMark('b', 40000));
    await h.repo.upsertMark(videoMark('c', 60000));
  });
  tearDown(() async {
    container.dispose();
    await h.db.close();
  });

  YoutubeClipExportNotifier notifier() => container.read(youtubeClipExportProvider.notifier);
  YoutubeClipExportState state() => container.read(youtubeClipExportProvider);
  Future<List<SessionRow>> sessions() => h.db.select(h.db.sessions).get();
  Future<List<ClipRow>> clips() => h.db.select(h.db.clips).get();

  test('downloads once, cuts each mark into one session and deletes the download', () async {
    await notifier().start(projectId, ['a', 'b', 'c'], target);
    expect((state().phase, state().done, state().total), (YoutubeExportPhase.done, 3, 3));
    expect(h.gateway.downloads, 1);
    expect([for (final c in h.gateway.cuts) (c.startMs, c.endMs)], [(10000, 23000), (30000, 43000), (50000, 63000)]);
    expect(h.gateway.deleted, contains(FakeGateway.source));
    expect(h.gateway.awake, [true, false]);
    expect(YoutubeNativeUse.downloading, isFalse);

    final session = (await sessions()).single;
    expect((session.name, session.type, state().sessionId), ('Final', SessionType.match, session.id));
    final rows = await clips();
    expect(rows, hasLength(3));
    final a = rows.singleWhere((c) => c.requestId == 'ytx:${session.id}:a');
    expect((a.durationMs, a.title, a.trimStartMs, a.trimEndMs), (13000, 'a', null, null));
    expect(a.requestedAt.difference(session.startedAt), const Duration(seconds: 10));
    expect(a.notes, contains('p2'));
    final links = await (h.db.select(h.db.clipTags)..where((t) => t.clipId.equals(a.id))).get();
    expect({for (final l in links) l.tagId}, {'meta:rating:favorite', 'meta:player:p1'});
  });

  test('marks outside the video or too short are left out and listed', () async {
    h.gateway.duration = 45000;
    await h.repo.upsertMark(videoMark('d', 30000).copyWith(preMs: const Value(0), postMs: const Value(100)));
    await notifier().start(projectId, ['a', 'b', 'c', 'd'], target);
    expect((state().done, state().total), (2, 2));
    expect({for (final s in state().skipped) (s.momentId, s.reason)},
        {('c', YoutubeSkipReason.outOfRange), ('d', YoutubeSkipReason.tooShort)});
    // Cut at the end of the video.
    expect(h.gateway.cuts.last.endMs, 43000);
  });

  test('a failed clip is retried into the same session without duplicates', () async {
    h.gateway.onCut = (n) async {
      if (n == 2) throw PlatformException(code: 'trim_annotate_failed');
    };
    await notifier().start(projectId, ['a', 'b', 'c'], target);
    expect((state().phase, state().done), (YoutubeExportPhase.done, 2));
    expect(state().failed.single, (momentId: 'b', error: YoutubeExportError.cut));
    final session = state().sessionId;

    await notifier().retryFailed();
    expect((state().done, state().total, state().failed.length, state().sessionId), (3, 3, 0, session));
    expect(h.gateway.downloads, 2);
    expect(await sessions(), hasLength(1));
    expect(await clips(), hasLength(3));
    expect(h.gateway.deleted.where((p) => p == FakeGateway.source), hasLength(2));
  });

  test('cancelling the download leaves nothing behind', () async {
    h.gateway.hold = Completer<void>();
    final running = notifier().start(projectId, ['a', 'b'], target);
    await pumpEventQueue();
    expect((state().phase, state().progress, state().etaSeconds), (YoutubeExportPhase.downloading, 40.0, 12));
    await notifier().cancel();
    await running;
    expect((state().phase, state().done, state().sessionId), (YoutubeExportPhase.cancelled, 0, null));
    expect(await sessions(), isEmpty);
    expect(YoutubeNativeUse.downloading, isFalse);
  });

  test('cancelling while cutting keeps the clips already made', () async {
    h.gateway.onCut = (n) async {
      if (n == 1) await notifier().cancel();
    };
    await notifier().start(projectId, ['a', 'b', 'c'], target);
    expect((state().phase, state().done), (YoutubeExportPhase.cancelled, 1));
    expect(await clips(), hasLength(1));
    expect(await sessions(), hasLength(1));
    expect(h.gateway.deleted, contains(FakeGateway.source));
  });

  test('a full disk stops the export and removes the empty session', () async {
    h.gateway.onCut = (_) async => throw PlatformException(code: 'trim_annotate_failed', message: 'ENOSPC');
    await notifier().start(projectId, ['a', 'b'], target);
    expect({for (final f in state().failed) f.error}, {YoutubeExportError.diskFull});
    expect(state().failed, hasLength(2));
    expect(h.gateway.cuts, isEmpty);
    expect(state().sessionId, isNull);
    expect(await sessions(), isEmpty);
  });

  test('a download removed by the system fails what is left', () async {
    h.gateway.onCut = (n) async {
      if (n == 1) h.gateway.files.remove(FakeGateway.source);
    };
    await notifier().start(projectId, ['a', 'b', 'c'], target);
    expect(state().done, 1);
    expect([for (final f in state().failed) f.error],
        [YoutubeExportError.cachePurged, YoutubeExportError.cachePurged]);
  });

  test('a download error is reported', () async {
    h.gateway.downloadError = PlatformException(code: 'youtube_download_failed');
    await notifier().start(projectId, ['a'], target);
    expect((state().phase, state().error), (YoutubeExportPhase.error, YoutubeExportError.download));
    expect(await sessions(), isEmpty);
  });

  test('is blocked by a capture, by another download and by a live match without sync', () async {
    YoutubeNativeUse.liveCapture = true;
    await notifier().start(projectId, ['a'], target);
    expect(state().error, YoutubeExportError.blockedCapture);
    YoutubeNativeUse.liveCapture = false;

    YoutubeNativeUse.downloading = true;
    await notifier().start(projectId, ['a'], target);
    expect(state().error, YoutubeExportError.blockedBusy);
    YoutubeNativeUse.downloading = false;

    await h.repo.upsertProject(youtubeProject(id: 'live:x').copyWith(kind: AnalysisKind.live));
    await notifier().start('live:x', ['a'], target);
    expect(state().error, YoutubeExportError.notSynced);
    expect(h.gateway.downloads, 0);
  });

  testWidgets('the sheet picks marks, names the session and shows the result', (tester) async {
    final app = Harness(capabilities: Capabilities.nativeAndroid);
    await app.repo.upsertProject(youtubeProject());
    await app.repo.upsertMark(videoMark('a', 20000, rating: 'positive'));
    await app.repo.upsertMark(videoMark('b', 40000));
    await app.pump(tester, const YoutubeProjectPage(projectId: projectId));

    await tester.tap(byKey('ytx-open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('autorización'), findsOneWidget);
    expect(find.text('2 de 2 seleccionadas'), findsOneWidget);
    await tester.tap(byKey('ytx-filter-rating-positive'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 1 seleccionadas'), findsOneWidget);
    await tester.ensureVisible(byKey('ytx-next'));
    await tester.tap(byKey('ytx-next'));
    await tester.pumpAndSettle();
    await tester.tap(byKey('ytx-start'));
    await tester.pumpAndSettle();

    expect(find.text('Exportación terminada'), findsOneWidget);
    expect(find.text('1 clip guardado en la Biblioteca.'), findsOneWidget);
    expect(byKey('ytx-open-session'), findsOneWidget);
    expect(app.gateway.cuts, hasLength(1));
  });

  testWidgets('a live match without sync cannot export clips', (tester) async {
    final app = Harness(capabilities: Capabilities.nativeAndroid);
    await app.repo.upsertProject(youtubeProject(id: 'live:x').copyWith(kind: AnalysisKind.live));
    await app.repo.upsertMark(videoMark('a', 20000, project: 'live:x'));
    await app.pump(tester, const YoutubeProjectPage(projectId: 'live:x'));
    expect(tester.widget<FilledButton>(byKey('ytx-open')).onPressed, isNull);
    expect(find.text('Sincroniza primero el proyecto con su vídeo.'), findsOneWidget);
  });
}
