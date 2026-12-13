import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club_public/club_public_providers.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/presentation/linked_documents.dart';
import 'package:vincere_handball/features/club_public/presentation/public_document_page.dart';
import 'package:vincere_handball/features/club_public/presentation/public_player_page.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/library/presentation/library_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'fake_public_storage.dart';

const _pdf = 'application/pdf';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory tmp;
  late FakePublicStorage storage;
  late LibraryDatabase db;
  late String clubId;
  final opened = <Uri>[];

  setUp(() async {
    opened.clear();
    tmp = Directory.systemTemp.createTempSync('vh_lib_ui_');
    storage = FakePublicStorage();
    db = LibraryDatabase(NativeDatabase.memory());
    final club = await db.seedDefaultClub(const ClubSeed(clubName: 'CB Norte', ownerName: 'Ana Ruiz', ownerAnalystId: 'DEV-ANA'));
    clubId = club.id;
    await db.setPublicFolder(clubId, folderId: storage.rootId, folderName: 'Club público');
  });

  tearDown(() async {
    await db.close();
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may still hold a just-written file; the temp dir is disposable.
    }
  });

  DriveClubPublishRepository repoOn(LibraryDatabase database) => DriveClubPublishRepository(
        db: database,
        storage: storage,
        clubId: clubId,
        rootFolderId: storage.rootId,
        retryDelay: Duration.zero,
      );

  /// A video shared from another device.
  Future<void> shareVideo(String clipId, {PublishScope scope = PublishScope.club}) async {
    final other = LibraryDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final file = File('${tmp.path}/$clipId.mp4')..writeAsBytesSync('v-$clipId'.codeUnits);
    await repoOn(other).share(ShareRequest(
      clipId: clipId,
      filePath: file.path,
      title: 'Clip $clipId',
      author: const PublishActor(name: 'Marta', deviceId: 'DEV-MARTA'),
      scope: scope,
    ));
  }

  /// A PDF placed by hand in the resources folder of Drive. Returns its published id.
  String addDocument(String name) {
    final folder = storage.addFolder(storage.rootId, 'Recursos_y_Metodologia');
    return 'drive:${storage.addFile(folder, name, mime: _pdf)}';
  }

  Future<List<Override>> overrides([List<Override> extra = const []]) async {
    SharedPreferences.setMockInitialValues({'profile.analystId': 'DEV-ANA', 'profile.name': 'Ana Ruiz', 'profile.club': 'CB Norte'});
    final prefs = await SharedPreferences.getInstance();
    return [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
      libraryDatabaseProvider.overrideWithValue(db),
      publicStorageProvider.overrideWithValue(storage),
      clubPublishRetryDelayProvider.overrideWithValue(Duration.zero),
      externalUrlOpenerProvider.overrideWithValue((uri) async {
        opened.add(uri);
        return true;
      }),
      ...extra,
    ];
  }

  Future<void> pump(WidgetTester tester, Widget home, {ThemeData? theme, List<Override> extra = const []}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: await overrides(extra),
      child: MaterialApp(
        theme: theme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  /// The filter chips are a lazy horizontal row: scroll it until the chip is built.
  Future<void> tapChip(WidgetTester tester, String key) async {
    final row = find.byKey(const ValueKey('toolbar-filters')).first;
    await tester.drag(row, const Offset(2000, 0));
    await tester.pump();
    for (var i = 0; i < 30 && find.byKey(ValueKey(key)).evaluate().isEmpty; i++) {
      await tester.drag(row, const Offset(-120, 0));
      await tester.pump();
    }
    await tap(tester, key);
  }

  /// Real file work needs several turns of the event loop: wait until [finder] matches.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
      await settle(tester);
    }
  }

  Future<void> openPublicTab(WidgetTester tester, {ThemeData? theme, List<Override> extra = const []}) async {
    await pump(tester, const LibraryPage(), theme: theme, extra: extra);
    await tap(tester, 'library-tab-public');
    await settle(tester);
  }

  void small(WidgetTester tester, {double scale = 2}) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  for (final (name, theme) in [('light', AppTheme.light()), ('dark', AppTheme.dark()), ('vincere', AppTheme.vincere())]) {
    uiTest('scope bar and filters work and fit at 360x640 with text x2 ($name)', (tester) async {
      await tester.runAsync(() async {
        await db.insertTeam(id: 'team-a', name: 'Senior Masculino División de Honor', clubId: clubId);
        await db.insertTeam(id: 'team-b', name: 'Juvenil Femenino', clubId: clubId);
        await shareVideo('c1');
        addDocument('Modelo de juego.pdf');
      });
      small(tester);
      await openPublicTab(tester, theme: theme);
      expect(find.byKey(const ValueKey('library-scope-bar')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tap(tester, 'library-scope-resource');
      expect(find.byKey(const ValueKey('public-resources-help')), findsOneWidget);
      await tapChip(tester, 'public-kind-document');
      expect(find.text('Modelo de juego'), findsOneWidget);
      await tapChip(tester, 'public-kind-video');
      expect(find.text('Modelo de juego'), findsNothing);
      await tapChip(tester, 'public-kind-all');
      await tap(tester, 'library-scope-team');
      expect(find.byKey(const ValueKey('public-scope-empty')), findsOneWidget);
      await tapChip(tester, 'public-filter-team');
      await tester.tap(find.text('Juvenil Femenino').last);
      await settle(tester);
      expect(find.textContaining('Juvenil Femenino'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tap(tester, 'library-scope-club');
      expect(find.byKey(const ValueKey('public-groups-list')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tap(tester, 'library-scope-collections');
      expect(DefaultTabController.of(tester.element(find.byType(TabBar))).index, 1);
    });
  }

  uiTest('a document is never played: it has its own page and opens in Drive without downloading', (tester) async {
    late String doc;
    await tester.runAsync(() async => doc = addDocument('Modelo.pdf'));
    await openPublicTab(tester);
    await tap(tester, 'public-group-_loose');
    expect(find.byKey(ValueKey('public-import-$doc')), findsNothing);
    await tap(tester, 'public-clip-$doc');
    expect(find.byType(PublicPlayerPage), findsNothing);
    expect(find.byType(PublicDocumentPage), findsOneWidget);
    await tap(tester, 'doc-open');
    expect(opened.single.host, 'drive.google.com');
    expect(opened.single.path, '/file/d/${doc.substring(6)}/view');
    expect(storage.downloadCalls, 0);
  });

  uiTest('link a document to a video from the player, see it from the document, unlink it', (tester) async {
    late String doc;
    await tester.runAsync(() async {
      await shareVideo('c1');
      doc = addDocument('Plan defensivo.pdf');
      await repoOn(db).refresh();
    });
    final video = await tester.runAsync(() => db.select(db.publishedClips).get().then((r) => r.firstWhere((c) => c.kind == 'video').id));
    await pump(
      tester,
      PublicPlayerPage(source: const LocalPlayback('missing.mp4'), title: 'Clip', clipId: video, controllerFactory: (_, _) => throw StateError('no player')),
    );
    expect(find.text('No linked documents'), findsOneWidget);
    await tap(tester, 'doc-link');
    await tester.tap(find.text('Plan defensivo'));
    await tester.pump();
    await waitFor(tester, find.byKey(ValueKey('linked-doc-$doc')));
    expect(find.byKey(ValueKey('linked-doc-$doc')), findsOneWidget);
    final links = await tester.runAsync(() => db.linksOf(video!));
    expect((links!.single.fromId, links.single.toId, links.single.kind), (doc, video, 'video'));

    await tap(tester, 'linked-doc-$doc');
    expect(opened.single.path, contains(doc.substring(6)));

    await tap(tester, 'doc-unlink-$doc');
    await waitFor(tester, find.text('No linked documents'));
    expect(find.text('No linked documents'), findsOneWidget);
    expect(await tester.runAsync(() => db.linksOf(video!)), isEmpty);
  });

  uiTest('an unpublished session cannot link documents and nothing is written to Drive', (tester) async {
    await tester.runAsync(() async {
      addDocument('Calentamiento.pdf');
      await repoOn(db).refresh();
    });
    final session = (await tester.runAsync(() => db.createSession(name: 'Martes', type: SessionType.training)))!;
    small(tester);
    await pump(tester, SessionClipsPage(session: session));
    await tap(tester, 'session-documents');
    expect(find.byKey(const ValueKey('docs-not-published')), findsOneWidget);
    expect(find.byKey(const ValueKey('doc-link')), findsNothing);
    expect(await tester.runAsync(() => db.select(db.contentLinks).get()), isEmpty);
    expect(tester.takeException(), isNull);
  });

  uiTest('a document linked to a published session is seen from its group on another device', (tester) async {
    late String doc;
    late SessionRow session;
    await tester.runAsync(() async {
      doc = addDocument('Calentamiento.pdf');
      session = await db.createSession(name: 'Martes', type: SessionType.training);
      final file = File('${tmp.path}/s1.mp4')..writeAsBytesSync('v-s1'.codeUnits);
      await db.into(db.clips).insert(ClipsCompanion.insert(
            id: 's1',
            sessionId: session.id,
            filePath: file.path,
            requestedAt: DateTime(2026, 5, 1),
            createdAt: DateTime(2026, 5, 1),
            updatedAt: DateTime(2026, 5, 1),
            durationMs: const Value(1000),
            sizeBytes: 4,
          ));
      await repoOn(db).refresh();
      await repoOn(db).share(ShareRequest(
        clipId: 's1',
        filePath: file.path,
        title: 'Clip s1',
        author: const PublishActor(name: 'Ana Ruiz', deviceId: 'DEV-ANA'),
        scope: PublishScope.club,
        collectionName: 'Martes',
        collectionKind: 'session',
      ));
    });
    final shared = (await tester.runAsync(() => db.select(db.publishedClips).get()))!.singleWhere((c) => c.kind == 'video').collectionId!;
    await pump(tester, SessionClipsPage(session: session));
    await tap(tester, 'session-documents');
    await tap(tester, 'doc-link');
    await tester.tap(find.text('Calentamiento').last);
    await tester.pump();
    await waitFor(tester, find.byKey(ValueKey('linked-doc-$doc')));
    expect(find.byKey(ValueKey('linked-doc-$doc')), findsOneWidget);
    final link = (await tester.runAsync(() => db.select(db.contentLinks).get()))!.single;
    expect((link.fromId, link.toId, link.kind), (doc, shared, 'session'));

    // Another device: only what is on Drive.
    final other = (await tester.runAsync(() async {
      final other = LibraryDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      await repoOn(other).refresh();
      return other;
    }))!;
    final seen = (await tester.runAsync(() => other.linksOf(shared)))!;
    expect(seen.single.fromId, doc);

    // And from the session group of the club library.
    await tester.pumpWidget(const SizedBox());
    await openPublicTab(tester);
    await tap(tester, 'library-scope-club');
    await tap(tester, 'public-group-$shared');
    await waitFor(tester, find.byKey(ValueKey('linked-doc-$doc')));
    expect(find.byKey(ValueKey('linked-doc-$doc')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  uiTest('import a copy to edit: progress, an independent copy and a way to open it', (tester) async {
    await tester.runAsync(() => shareVideo('c1'));
    await openPublicTab(tester, extra: [libraryRootProvider.overrideWithValue(() async => '${tmp.path}/mylib')]);
    await tap(tester, 'public-group-_loose');
    final id = (await tester.runAsync(() => db.select(db.publishedClips).get()))!.single.id;
    await tap(tester, 'public-import-$id');
    for (var i = 0; i < 40 && find.byKey(const ValueKey('public-import-progress')).evaluate().isNotEmpty; i++) {
      await settle(tester);
    }
    final copies = (await tester.runAsync(() => db.select(db.clips).get()))!;
    expect(copies.single.sourcePublishedId, id);
    expect(find.textContaining('Editable copy added'), findsOneWidget);
    await tester.tap(find.text('Open'));
    await settle(tester);
    expect(find.byType(SessionClipsPage), findsOneWidget);
  });

  uiTest('a club of 30 teams: searchable team picker and a lazy list that scrolls', (tester) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 30; i++) {
        final n = i.toString().padLeft(2, '0');
        await db.insertTeam(id: 't$n', name: 'Equipo $n', category: 'Cat ${i % 3}', clubId: clubId);
        final folder = storage.addFolder(storage.rootId, 'Equipos');
        final team = storage.addFolder(folder, 'Equipo $n');
        storage.addFile(team, 'partido-$n.mp4', mime: 'video/mp4', modified: DateTime(2026, 1, 1).add(Duration(days: i)));
      }
    });
    small(tester, scale: 1);
    await openPublicTab(tester);
    await settle(tester);
    expect(find.byKey(const ValueKey('public-filter-team')), findsOneWidget, reason: 'one chip, not thirty');
    expect(find.byKey(const ValueKey('public-teams-list')), findsOneWidget);
    await tester.drag(find.byKey(const ValueKey('public-teams-list')), const Offset(0, -2000));
    await settle(tester);
    expect(tester.takeException(), isNull);

    await tap(tester, 'public-filter-team');
    await tester.enterText(find.widgetWithText(TextField, 'Search teams'), 'Equipo 07');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equipo 07').last);
    await settle(tester);
    expect(find.byKey(const ValueKey('public-teams-list')), findsNothing);
    expect(find.byKey(const ValueKey('public-groups-list')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  uiTest('the administrator prepares the folder structure', (tester) async {
    await tester.runAsync(() => db.insertTeam(id: 't1', name: 'Senior', clubId: clubId));
    await openPublicTab(tester);
    await tap(tester, 'public-folder-settings');
    await tap(tester, 'club-public-folder-prepare');
    await settle(tester);
    expect(find.byKey(const ValueKey('club-public-folder-prepare-result')), findsOneWidget);
    expect(find.text('Folders ready for 1 teams'), findsOneWidget);
    expect(await tester.runAsync(() => storage.findFolder(storage.rootId, 'Compartido_Club')), isNotNull);
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// A widget test that lets Drift close its query streams (on a timer) before it ends.
void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
