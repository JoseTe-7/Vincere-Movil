import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/club_public/club_public_providers.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/presentation/publish_sheet.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/library/presentation/library_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'fake_public_storage.dart';

Widget _app(Widget home, {List<Override> overrides = const []}) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('publish sheet', () {
    Future<PublishChoice?> open(
      WidgetTester tester, {
      List<PublishTeamOption> teams = const [PublishTeamOption(id: 't1', name: 'Senior'), PublishTeamOption(id: 't2', name: 'Juvenil')],
      bool wholeClub = false,
      String? initial,
    }) async {
      PublishChoice? result;
      await tester.pumpWidget(_app(Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: const ValueKey('open'),
              onPressed: () async => result = await showPublishToClubSheet(
                context,
                subject: '3 clips',
                teams: teams,
                wholeClub: wholeClub,
                initialTeamId: initial,
                categories: const ['Pivote'],
              ),
              child: const Text('open'),
            ),
          ),
        ),
      )));
      await tester.tap(find.byKey(const ValueKey('open')));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('lists the assigned teams and the permissions note; submit returns the choice', (tester) async {
      PublishChoice? result;
      await tester.pumpWidget(_app(Builder(
        builder: (context) => Scaffold(
          body: FilledButton(
            key: const ValueKey('open'),
            onPressed: () async => result = await showPublishToClubSheet(
              context,
              subject: '3 clips',
              teams: const [PublishTeamOption(id: 't1', name: 'Senior'), PublishTeamOption(id: 't2', name: 'Juvenil')],
              wholeClub: false,
              initialTeamId: 't2',
              categories: const ['Pivote'],
            ),
            child: const Text('open'),
          ),
        ),
      )));
      await tester.tap(find.byKey(const ValueKey('open')));
      await tester.pumpAndSettle();

      expect(find.text('3 clips'), findsOneWidget);
      expect(find.byKey(const ValueKey('publish-team-t1')), findsOneWidget);
      expect(find.byKey(const ValueKey('publish-team-t2')), findsOneWidget);
      expect(find.byKey(const ValueKey('publish-team-club')), findsNothing, reason: 'only administrators publish for the whole club');
      expect(find.textContaining('not security'), findsOneWidget);
      // The initial team is the one preselected.
      expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('publish-team-t2'))).selected, isTrue);

      await tester.tap(find.byKey(const ValueKey('publish-team-t1')));
      await tester.tap(find.byKey(const ValueKey('publish-category-Pivote')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('publish-sheet-confirm')));
      await tester.pumpAndSettle();
      expect((result?.teamId, result?.teamName, result?.category), ('t1', 'Senior', 'Pivote'));
    });

    testWidgets('a typed category wins over a chip; administrators can pick the whole club', (tester) async {
      PublishChoice? result;
      await tester.pumpWidget(_app(Builder(
        builder: (context) => Scaffold(
          body: FilledButton(
            key: const ValueKey('open'),
            onPressed: () async => result = await showPublishToClubSheet(
              context,
              subject: 'x',
              teams: const [PublishTeamOption(id: 't1', name: 'Senior')],
              wholeClub: true,
            ),
            child: const Text('open'),
          ),
        ),
      )));
      await tester.tap(find.byKey(const ValueKey('open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('publish-team-club')));
      await tester.tap(find.byKey(const ValueKey('publish-category-Attack')));
      await tester.enterText(find.byKey(const ValueKey('publish-category-custom')), 'Zona 6-0');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('publish-sheet-confirm')));
      await tester.pumpAndSettle();
      expect((result?.teamId, result?.teamName, result?.category), (null, null, 'Zona 6-0'));
    });

    testWidgets('without assigned teams (and not administrator) publishing is disabled', (tester) async {
      await open(tester, teams: const []);
      expect(find.byKey(const ValueKey('publish-sheet-no-teams')), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byKey(const ValueKey('publish-sheet-confirm')));
      expect(button.onPressed, isNull);
    });
  });

  group('club library tab', () {
    late Directory tmp;
    late FakePublicStorage storage;
    late LibraryDatabase db;
    late String clubId;

    setUp(() async {
      tmp = Directory.systemTemp.createTempSync('vh_pub_ui_');
      storage = FakePublicStorage();
      db = LibraryDatabase(NativeDatabase.memory());
      final club = await db.seedDefaultClub(const ClubSeed(clubName: 'CB Norte', ownerName: 'Ana Ruiz', ownerAnalystId: 'DEV-ANA'));
      clubId = club.id;
    });

    tearDown(() async {
      await db.close();
      tmp.deleteSync(recursive: true);
    });

    /// Other devices publish into the shared folder (their own databases).
    Future<void> publishFrom(String author, String device, String clipId, {String team = 'team-a', String teamName = 'Senior', String category = 'Ataque'}) async {
      final other = LibraryDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final repo = DriveClubPublishRepository(
        db: other,
        storage: storage,
        clubId: 'other-club',
        rootFolderId: storage.rootId,
        retryDelay: Duration.zero,
      );
      final file = File('${tmp.path}/$clipId.mp4')..writeAsStringSync('v-$clipId');
      await repo.publish(PublishRequest(
        clipId: clipId,
        filePath: file.path,
        title: 'Clip $clipId',
        author: PublishActor(name: author, role: ClubRole.assistantCoach, deviceId: device),
        teamId: team,
        teamName: teamName,
        category: category,
      ));
    }

    Future<void> pumpLibrary(WidgetTester tester, {bool linked = true, PublishActor? actor}) async {
      SharedPreferences.setMockInitialValues({
        'profile.analystId': 'DEV-ANA',
        'profile.name': 'Ana Ruiz',
        'profile.club': 'CB Norte',
      });
      final prefs = await SharedPreferences.getInstance();
      if (linked) await tester.runAsync(() => db.setPublicFolder(clubId, folderId: storage.rootId, folderName: 'Club público'));
      await tester.pumpWidget(_app(const LibraryPage(), overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
        libraryDatabaseProvider.overrideWithValue(db),
        publicStorageProvider.overrideWithValue(storage),
        if (actor != null) publishActorProvider.overrideWithValue(actor),
      ]));
      await settle(tester);
    }

    uiTest('without a linked folder there is no tab, only the way to link it', (tester) async {
      await pumpLibrary(tester, linked: false);
      expect(find.byKey(const ValueKey('library-tab-public')), findsNothing);
      expect(find.byKey(const ValueKey('library-public-link')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('library-public-link')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('club-public-folder-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('club-public-folder-paste')), findsOneWidget);
      // The sample club's owner is the administrator: they can also pick or create the folder.
      expect(find.byKey(const ValueKey('club-public-folder-create')), findsOneWidget);
      expect(find.textContaining('not security'), findsOneWidget);
    });

    uiTest('with a linked folder the tab lists what colleagues published, with author and team', (tester) async {
      await tester.runAsync(() async {
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c1');
        await publishFrom('Marta', 'DEV-MARTA', 'c2', team: 'team-b', teamName: 'Juvenil', category: 'Defensa');
      });
      await pumpLibrary(tester);
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);

      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-author-team-a/c1')), findsOneWidget);
      expect(find.textContaining('Luis Gómez'), findsWidgets);
      expect(find.text('Team: Senior'), findsOneWidget);
      expect(find.text('Team: Juvenil'), findsOneWidget);
      expect(find.text('Defensa'), findsOneWidget);
    });

    uiTest('filters by team, author and category', (tester) async {
      await tester.runAsync(() async {
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c1');
        await publishFrom('Marta', 'DEV-MARTA', 'c2', team: 'team-b', teamName: 'Juvenil', category: 'Defensa');
      });
      await pumpLibrary(tester);
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);

      await tester.tap(find.byKey(const ValueKey('public-filter-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Juvenil').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsNothing);
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('public-filter-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('public-filter-author')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luis Gómez').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('public-filter-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ataque').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);
    });

    uiTest('the author (or an administrator) can remove a publication; another coach cannot', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      // A plain coach who is not the author: no remove action.
      await pumpLibrary(tester, actor: const PublishActor(name: 'Pedro', deviceId: 'DEV-PEDRO'));
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('public-clip-team-a/c1')));
      await tester.pumpAndSettle();
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Remove from club library'), findsNothing);
      await tester.tapAt(const Offset(5, 5)); // dismiss the sheet
      await tester.pumpAndSettle();
    });

    uiTest('a club administrator removes it and it leaves the list and the folder', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      await pumpLibrary(tester); // Ana owns the club: administrator
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('public-clip-team-a/c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from club library'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-unpublish')));
      await settle(tester);
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsNothing);
      expect(storage.allLiveFiles(), isEmpty);
    });

    uiTest('no connection: a clear message with retry, and it recovers', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.offline);
      await pumpLibrary(tester);
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);
      await tester.pump(const Duration(seconds: 3)); // the repository retries with a growing delay
      await settle(tester);
      expect(find.byKey(const ValueKey('public-error')), findsOneWidget);
      expect(find.textContaining('No connection to Google Drive'), findsOneWidget);

      storage.alwaysFail = null;
      await tester.tap(find.byKey(const ValueKey('public-retry')));
      await settle(tester);
      expect(find.byKey(const ValueKey('public-error')), findsNothing);
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);
    });

    uiTest('pull-to-refresh pulls the folder again', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      await pumpLibrary(tester);
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);
      final before = storage.listCalls;
      await tester.runAsync(() => publishFrom('Marta', 'DEV-MARTA', 'c2', team: 'team-b', teamName: 'Juvenil'));
      await tester.fling(find.byKey(const ValueKey('public-list')), const Offset(0, 400), 1500);
      await settle(tester);
      expect(storage.listCalls, greaterThan(before));
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsOneWidget);
    });

    uiTest('empty library explains how to publish', (tester) async {
      await pumpLibrary(tester);
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);
      expect(find.text('Nothing published yet'), findsOneWidget);
    });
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
