import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/ui_kit.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/club_public/club_public_providers.dart';
import 'package:vincere_handball/features/club_public/data/drive_club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/presentation/club_public_view.dart';
import 'package:vincere_handball/features/club_public/presentation/public_player_page.dart';
import 'package:vincere_handball/features/club_public/presentation/share_destination_sheet.dart';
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

  group('share destination sheet', () {
    const teams = [ShareTeamOption(id: 't1', name: 'Senior'), ShareTeamOption(id: 't2', name: 'Juvenil')];
    final results = <ShareChoice?>[];

    Future<void> open(WidgetTester tester, {List<ShareTeamOption> options = teams, String? active = 't2'}) async {
      results.clear();
      await tester.pumpWidget(_app(Builder(
        builder: (context) => Scaffold(
          body: FilledButton(
            key: const ValueKey('open'),
            onPressed: () async => results.add(await showShareDestinationSheet(
              context,
              subject: '3 clips',
              teams: options,
              activeTeamId: active,
              categories: const ['Pivote'],
            )),
            child: const Text('open'),
          ),
        ),
      )));
      await tester.tap(find.byKey(const ValueKey('open')));
      await tester.pumpAndSettle();
    }

    testWidgets('one tap on my team (the active one, preselected) shares with it', (tester) async {
      await open(tester);
      expect(find.text('My team: Juvenil'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('share-my-team')));
      await tester.pumpAndSettle();
      expect((results.single?.scope, results.single?.teamId, results.single?.teamName), (PublishScope.team, 't2', 'Juvenil'));
    });

    testWidgets('another team, the whole club and the general resources', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('share-other-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Senior').last);
      await tester.pumpAndSettle();
      expect((results.single?.scope, results.single?.teamId), (PublishScope.team, 't1'));

      await open(tester);
      await tester.tap(find.byKey(const ValueKey('share-club')));
      await tester.pumpAndSettle();
      expect((results.single?.scope, results.single?.teamId), (PublishScope.club, null));

      await open(tester);
      await tester.tap(find.byKey(const ValueKey('share-resources')));
      await tester.pumpAndSettle();
      expect(results.single?.scope, PublishScope.resource);
    });

    testWidgets('the optional category travels with the choice; without teams only club and resources', (tester) async {
      await open(tester, options: const []);
      expect(find.byKey(const ValueKey('share-my-team')), findsNothing);
      expect(find.byKey(const ValueKey('share-no-teams')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('share-category')));
      await tester.pumpAndSettle();
      await tester.enterText(find.descendant(of: find.byType(BottomSheet).last, matching: find.byType(TextField)), 'Pivote');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pivote').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('share-club')));
      await tester.pumpAndSettle();
      expect(results.single?.category, 'Pivote');
    });

    testWidgets('fits at 360x640 with text x2', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      expect(tester.takeException(), isNull);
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
      try {
        tmp.deleteSync(recursive: true);
      } on FileSystemException {
        // Windows may still hold a just-written file; the temp dir is disposable.
      }
    });

    /// Other devices publish into the shared folder (their own databases).
    Future<void> publishFrom(String author, String device, String clipId, {String? team = 'team-a', String? teamName = 'Senior', String category = 'Ataque', String? collectionId, String? collectionName, String? collectionKind, int bytes = 0}) async {
      final other = LibraryDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final repo = DriveClubPublishRepository(
        db: other,
        storage: storage,
        clubId: 'other-club',
        rootFolderId: storage.rootId,
        retryDelay: Duration.zero,
        now: () => _publishedAt,
      );
      final file = File('${tmp.path}/$clipId.mp4')..writeAsBytesSync(bytes > 0 ? List.filled(bytes, 7) : 'v-$clipId'.codeUnits);
      await repo.publish(PublishRequest(
        clipId: clipId,
        filePath: file.path,
        title: 'Clip $clipId',
        author: PublishActor(name: author, role: ClubRole.assistantCoach, deviceId: device),
        teamId: team,
        teamName: teamName,
        category: category,
        collectionId: collectionId,
        collectionName: collectionName,
        collectionKind: collectionKind,
      ));
    }

    Future<void> pumpLibrary(WidgetTester tester, {bool linked = true, PublishActor? actor, List<Override> overrides = const []}) async {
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
        clubPublishRetryDelayProvider.overrideWithValue(Duration.zero),
        if (actor != null) publishActorProvider.overrideWithValue(actor),
        ...overrides,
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

    Future<void> openTab(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);
    }

    Future<void> tapAndSettle(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(ValueKey(key)));
      await settle(tester);
    }

    uiTest('level 1 lists the teams of the club; 1 -> 2 -> 3 and back with the breadcrumb and the back button', (tester) async {
      await tester.runAsync(() async {
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c1');
        await publishFrom('Marta', 'DEV-MARTA', 'c2', team: 'team-b', teamName: 'Juvenil', category: 'Defensa');
      });
      await pumpLibrary(tester);
      await openTab(tester);

      // Level 1: teams only, no clips yet.
      expect(find.byKey(const ValueKey('public-team-team-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-team-team-b')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsNothing);
      expect(find.byKey(const ValueKey('public-back')), findsNothing);
      expect(find.text('Senior'), findsOneWidget);
      expect(find.text('1 clip · Latest: ${DateFormat.yMMMd('en').format(_publishedAt)}'), findsWidgets);
      expect(find.text('Cloud only'), findsWidgets);
      expect(find.byKey(const ValueKey('library-scope-bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-last-sync')), findsOneWidget);

      // Level 2: the team's loose clips group.
      await tapAndSettle(tester, 'public-team-team-a');
      expect(find.byKey(const ValueKey('public-group-_loose')), findsOneWidget);
      expect(find.text('Loose clips'), findsWidgets);
      expect(find.byKey(const ValueKey('public-crumb-1')), findsOneWidget);

      // Level 3: the clips with author, team-less tile and category.
      await tapAndSettle(tester, 'public-group-_loose');
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsNothing);
      expect(find.byKey(const ValueKey('public-author-team-a/c1')), findsOneWidget);
      expect(find.text('Ataque'), findsOneWidget);
      expect(find.byKey(const ValueKey('public-saved-team-a/c1')), findsOneWidget);

      // Back: button, then breadcrumb root.
      await tapAndSettle(tester, 'public-back');
      expect(find.byKey(const ValueKey('public-group-_loose')), findsOneWidget);
      await tapAndSettle(tester, 'public-group-_loose');
      await tapAndSettle(tester, 'public-crumb-0');
      expect(find.byKey(const ValueKey('public-team-team-b')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-back')), findsNothing);
    });

    uiTest('level 2 groups by collectionId (not by name) and puts the rest in "Loose clips"; no team: club scope', (tester) async {
      await tester.runAsync(() async {
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c1', collectionId: 'S1', collectionName: 'Jornada 3', collectionKind: 'session');
        // Same id, different name: still the same group.
        await publishFrom('Marta', 'DEV-MARTA', 'c2', collectionId: 'S1', collectionName: 'Jornada tres', collectionKind: 'session');
        // Same name, different id: another group.
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c3', collectionId: 'D1', collectionName: 'Jornada 3', collectionKind: 'dossier');
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c4');
        await publishFrom('Ana', 'DEV-ANA2', 'c5', team: null, teamName: null);
      });
      await pumpLibrary(tester);
      await openTab(tester);
      // The clip without a team is not under "My teams" but under "Club", straight at the groups.
      expect(find.byKey(ValueKey('public-team-${PublicFilter.clubWide}')), findsNothing);
      await tapAndSettle(tester, 'library-scope-club');
      expect(find.byKey(const ValueKey('public-group-_loose')), findsOneWidget);
      await tapAndSettle(tester, 'public-group-_loose');
      expect(find.byKey(const ValueKey('public-clip-_club/c5')), findsOneWidget);
      await tapAndSettle(tester, 'public-back');
      await tapAndSettle(tester, 'library-scope-team');

      await tapAndSettle(tester, 'public-team-team-a');
      expect(find.byKey(const ValueKey('public-group-S1')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-group-D1')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-group-_loose')), findsOneWidget);
      expect(find.textContaining('Session · 2 clips'), findsOneWidget);
      expect(find.textContaining('Collection · 1 clip'), findsOneWidget);
      expect(find.textContaining('By Luis Gómez, Marta'), findsOneWidget);
      expect(find.byIcon(Icons.collections_bookmark_outlined), findsWidgets);
      expect(find.byIcon(Icons.event_note_outlined), findsWidgets);

      await tapAndSettle(tester, 'public-group-S1');
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-a/c2')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-a/c3')), findsNothing);
      expect(find.byKey(const ValueKey('public-clip-team-a/c4')), findsNothing);
    });

    uiTest('browsing and playing never download or create files; saving a group asks first, shows the size and then saves', (tester) async {
      await tester.runAsync(() async {
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c1', collectionId: 'S1', collectionName: 'Jornada 3', collectionKind: 'session', bytes: 2048);
        await publishFrom('Marta', 'DEV-MARTA', 'c2', collectionId: 'S1', collectionName: 'Jornada 3', collectionKind: 'session', bytes: 1024);
      });
      final libRoot = '${tmp.path}/mylib';
      await pumpLibrary(tester, overrides: [libraryRootProvider.overrideWithValue(() async => libRoot)]);
      await openTab(tester);
      await tapAndSettle(tester, 'public-team-team-a');
      await tapAndSettle(tester, 'public-group-S1');
      // Play opens the player (streaming); still nothing is downloaded.
      await tapAndSettle(tester, 'public-clip-team-a/c1');
      await tester.tap(find.text('Watch'));
      await settle(tester);
      expect(find.byType(PublicPlayerPage), findsOneWidget);
      await tester.pageBack();
      await settle(tester);
      expect(storage.downloadCalls, 0);
      expect(Directory(libRoot).existsSync(), isFalse);

      // Save all: the confirmation shows count and size, cancelling downloads nothing.
      await tapAndSettle(tester, 'public-save-group');
      expect(find.text('Save 2 clips to your library?'), findsOneWidget);
      expect(find.descendant(of: find.byType(AlertDialog), matching: find.textContaining('~ 3.0 KB')), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(storage.downloadCalls, 0);

      await tapAndSettle(tester, 'public-save-group');
      await tester.tap(find.byKey(const ValueKey('confirm-save')));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 80 && find.byKey(const ValueKey('public-save-progress')).evaluate().isNotEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await settle(tester);
      expect(storage.downloadCalls, 2);
      expect(find.text('2 clips saved to your library'), findsOneWidget);
      expect(find.byKey(const ValueKey('public-save-group')), findsNothing, reason: 'everything is saved');
      expect(find.text('All saved'), findsWidgets);
    });

    uiTest('a team chip narrows the tree; author, category and kind give a flat list; back clears', (tester) async {
      await tester.runAsync(() async {
        await db.insertTeam(id: 'team-a', name: 'Senior', clubId: clubId);
        await db.insertTeam(id: 'team-b', name: 'Juvenil', clubId: clubId);
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c1');
        await publishFrom('Marta', 'DEV-MARTA', 'c2', team: 'team-b', teamName: 'Juvenil', category: 'Defensa');
      });
      await pumpLibrary(tester);
      await openTab(tester);

      expect(find.descendant(of: find.byType(ClubPublicView), matching: find.byType(LibraryToolbar)), findsWidgets);
      await tapAndSettle(tester, 'public-filter-team');
      await tester.tap(find.text('Juvenil').last);
      await settle(tester);
      expect(find.byKey(const ValueKey('public-team-team-a')), findsNothing);
      expect(find.byKey(const ValueKey('public-group-_loose')), findsOneWidget, reason: 'the groups of that team');
      await tapAndSettle(tester, 'public-group-_loose');
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsNothing);
      expect(find.descendant(of: find.byType(ClubPublicView), matching: find.byType(Card)), findsNothing, reason: 'flat list');
      expect(find.byType(FlatDivider), findsWidgets);
      await tapAndSettle(tester, 'public-back');
      await tapAndSettle(tester, 'public-back');
      expect(find.byKey(const ValueKey('public-team-team-a')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('public-filter-author')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luis Gómez').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsNothing);
      expect(find.text('Results'), findsOneWidget);

      await tester.drag(find.byKey(const ValueKey('toolbar-filters')), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('public-filter-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ataque').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsOneWidget);

      // Back clears everything and returns to the tree.
      await tester.tap(find.byKey(const ValueKey('public-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-team-team-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsNothing);
    });

    uiTest('search matches titles, authors and tags at any level; no match offers to clear', (tester) async {
      await tester.runAsync(() async {
        await publishFrom('Luis Gómez', 'DEV-LUIS', 'c1');
        await publishFrom('Marta', 'DEV-MARTA', 'c2', team: 'team-b', teamName: 'Juvenil');
      });
      await pumpLibrary(tester);
      await openTab(tester);
      await tester.enterText(find.byKey(const ValueKey('public-search')), 'marta');
      await tester.pump(const Duration(milliseconds: 250)); // search debounce
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-clip-team-b/c2')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsNothing);

      await tester.enterText(find.byKey(const ValueKey('public-search')), 'zzz');
      await tester.pump(const Duration(milliseconds: 250)); // search debounce
      await tester.pumpAndSettle();
      expect(find.text('No clip matches the filters.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('public-clear-filters')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-team-team-a')), findsOneWidget);
    });

    uiTest('the author (or an administrator) can remove a publication; another coach cannot', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      // A plain coach who is not the author: no remove action.
      await pumpLibrary(tester, actor: const PublishActor(name: 'Pedro', deviceId: 'DEV-PEDRO'));
      await openTab(tester);
      await tapAndSettle(tester, 'public-team-team-a');
      await tapAndSettle(tester, 'public-group-_loose');
      await tester.tap(find.byKey(const ValueKey('public-clip-team-a/c1')));
      await tester.pumpAndSettle();
      expect(find.text('Watch'), findsOneWidget);
      expect(find.text('Remove from club library'), findsNothing);
      await tester.tapAt(const Offset(5, 5)); // dismiss the sheet
      await tester.pumpAndSettle();
    });

    uiTest('a club administrator removes it and it leaves the list and the folder', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      await pumpLibrary(tester); // Ana owns the club: administrator
      await openTab(tester);
      await tapAndSettle(tester, 'public-team-team-a');
      await tapAndSettle(tester, 'public-group-_loose');
      await tester.tap(find.byKey(const ValueKey('public-clip-team-a/c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from club library'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-unpublish')));
      await settle(tester);
      expect(find.byKey(const ValueKey('public-clip-team-a/c1')), findsNothing);
      expect(storage.allLiveFiles(), isEmpty);
    });

    uiTest('no connection and nothing cached: a clear message with retry, and it recovers', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.offline);
      await pumpLibrary(tester);
      await tester.tap(find.byKey(const ValueKey('library-tab-public')));
      await settle(tester);
      await settle(tester);
      expect(find.byKey(const ValueKey('public-error')), findsOneWidget);
      expect(find.textContaining('No connection to Google Drive'), findsOneWidget);

      storage.alwaysFail = null;
      await tester.tap(find.byKey(const ValueKey('public-retry')));
      await settle(tester);
      expect(find.byKey(const ValueKey('public-error')), findsNothing);
      expect(find.byKey(const ValueKey('public-team-team-a')), findsOneWidget);
    });

    uiTest('offline with a cached library: it stays visible; playing a cloud-only clip is refused with a notice', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      await pumpLibrary(tester);
      await openTab(tester);
      expect(find.byKey(const ValueKey('public-team-team-a')), findsOneWidget);

      storage.alwaysFail = const ClubPublicException(ClubPublicErrorKind.offline);
      await tester.fling(find.byKey(const ValueKey('public-teams-list')), const Offset(0, 400), 1500);
      await settle(tester);
      await settle(tester);
      expect(find.byKey(const ValueKey('public-error')), findsOneWidget);
      expect(find.textContaining('Showing what was last synced.'), findsOneWidget);
      expect(find.byKey(const ValueKey('public-team-team-a')), findsOneWidget);

      await tapAndSettle(tester, 'public-team-team-a');
      expect(find.byKey(const ValueKey('public-group-save-_loose')), findsNothing, reason: 'saving needs a connection');
      await tapAndSettle(tester, 'public-group-_loose');
      await tester.tap(find.byKey(const ValueKey('public-clip-team-a/c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Watch'));
      await tester.pumpAndSettle();
      expect(find.textContaining('only in the cloud'), findsOneWidget);
      expect(find.byType(PublicPlayerPage), findsNothing);
    });

    uiTest('pull-to-refresh pulls the folder again', (tester) async {
      await tester.runAsync(() => publishFrom('Luis Gómez', 'DEV-LUIS', 'c1'));
      await pumpLibrary(tester);
      await openTab(tester);
      final before = storage.listCalls;
      await tester.runAsync(() => publishFrom('Marta', 'DEV-MARTA', 'c2', team: 'team-b', teamName: 'Juvenil'));
      await tester.fling(find.byKey(const ValueKey('public-teams-list')), const Offset(0, 400), 1500);
      await settle(tester);
      expect(storage.listCalls, greaterThan(before));
      expect(find.byKey(const ValueKey('public-team-team-b')), findsOneWidget);
    });

    uiTest('empty library explains how to publish', (tester) async {
      await pumpLibrary(tester);
      await openTab(tester);
      expect(find.text('No videos found in Club público'), findsOneWidget);
    });

    for (final (name, size, scale) in [('360x640', const Size(360, 640), 1.0), ('1280x800 text x2', const Size(1280, 800), 2.0), ('360x640 text x2', const Size(360, 640), 2.0)]) {
      uiTest('every level fits without overflow at $name', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.runAsync(() async {
          await publishFrom('Luis Gómez con un nombre muy largo', 'DEV-LUIS', 'c1', collectionId: 'S1', collectionName: 'Sesión con un nombre larguísimo de entrenamiento', collectionKind: 'session', teamName: 'Senior Masculino División de Honor');
          await publishFrom('Marta', 'DEV-MARTA', 'c2', collectionId: 'S1', collectionName: 'Sesión con un nombre larguísimo de entrenamiento', collectionKind: 'session', teamName: 'Senior Masculino División de Honor');
          await publishFrom('Marta', 'DEV-MARTA', 'c3', teamName: 'Senior Masculino División de Honor');
        });
        await pumpLibrary(tester);
        await openTab(tester);
        expect(tester.takeException(), isNull);
        await tapAndSettle(tester, 'public-team-team-a');
        expect(tester.takeException(), isNull);
        await tapAndSettle(tester, 'public-group-S1');
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('public-save-group')), findsOneWidget);
      });
    }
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

/// Fixed publication time of the fixtures: nothing depends on the real clock (or on midnight).
final _publishedAt = DateTime(2026, 11, 3, 10);
