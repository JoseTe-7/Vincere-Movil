
import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/media/backend_media_store.dart';
import 'package:vincere_handball/core/media/media_store.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/library/presentation/clip_availability.dart';
import 'package:vincere_handball/features/library/presentation/library_page.dart';
import 'package:vincere_handball/features/library/presentation/video_import.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import '../core/fake_media_backend.dart';

XFile video(String name, int bytes) =>
    XFile.fromData(Uint8List(bytes), path: name, name: name, mimeType: 'video/mp4', lastModified: DateTime(2026, 5, 2));

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('availability: empty is nowhere, native paths are not on web', () {
    expect(clipFileAvailable('', web: false), isFalse);
    expect(clipFileAvailable('/a.mp4', web: false), isTrue);
    expect(clipFileAvailable('/a.mp4', web: true), isFalse);
    expect(clipFileAvailable('opfs:clips/s/a.mp4', web: true), isTrue);
  });

  test('imports videos into the store and the session', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final backend = FakeMediaBackend();
    final session = await db.createSession(name: 'S', type: SessionType.other);
    final added = await importVideos(
      db: db,
      store: BackendMediaStore(backend),
      sessionId: session.id,
      files: [video('first half.mp4', 4)],
      durationOf: (_) async => 12000,
    );
    expect(added, 1);
    expect(backend.persisted, isTrue);
    final clip = (await db.watchSessionClips(session.id).first).single.clip;
    expect(clip.title, 'first half');
    expect(clip.filePath, 'opfs:clips/${session.id}/${clip.id}.mp4');
    expect((clip.sizeBytes, clip.durationMs, clip.requestedAt), (4, 12000, DateTime(2026, 5, 2)));
    expect(clip.sha256, hasLength(64));
    expect(backend.files.values.single, hasLength(4));
  });

  test('stops at the quota keeping what already fit', () async {
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final backend = FakeMediaBackend(quota: 6);
    final session = await db.createSession(name: 'S', type: SessionType.other);
    await expectLater(
      importVideos(
        db: db,
        store: BackendMediaStore(backend),
        sessionId: session.id,
        files: [video('a.mp4', 4), video('b.mp4', 4)],
      ),
      throwsA(isA<MediaQuotaExceededException>()),
    );
    expect(await db.watchSessionClips(session.id).first, hasLength(1));
    expect(backend.files, hasLength(1));
  });

  testWidgets('web library: imports MP4, hides native actions and marks missing files', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    final db = LibraryDatabase(NativeDatabase.memory());
    final backend = FakeMediaBackend();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        capabilitiesProvider.overrideWithValue(Capabilities.web),
        libraryStorageAvailableProvider.overrideWithValue(true),
        libraryDatabaseProvider.overrideWithValue(db),
        libraryRootProvider.overrideWithValue(() async => ''),
        mediaStoreProvider.overrideWithValue(BackendMediaStore(backend)),
        videoFilePickerProvider.overrideWithValue(() async => [video('match.mp4', 3)]),
        videoDurationProbeProvider.overrideWithValue((_) async => 5000),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LibraryPage(),
      ),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 400));
    }

    await settle();
    expect(find.byKey(const ValueKey('library-import-drive')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('library-import-video')));
    await settle();
    expect(backend.files, hasLength(1));
    expect(find.textContaining('Imported '), findsWidgets);

    // A clip synced from another device: listed, flagged and without a thumbnail.
    late SessionRow session;
    await tester.runAsync(() async {
      session = (await db.watchSessions().first).first.session;
      await db.addClip(ClipsCompanion.insert(
        id: 'remote',
        sessionId: session.id,
        requestedAt: DateTime(2026, 5, 3),
        filePath: '',
        sizeBytes: 10,
        title: const Value('Elsewhere'),
        createdAt: DateTime(2026, 5, 3),
        updatedAt: DateTime(2026, 5, 3),
      ));
    });
    await tester.tap(find.text(session.name));
    await settle();
    expect(find.byKey(const ValueKey('library-clip-unavailable')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-upload-drive')), findsNothing);
    expect(find.byKey(const ValueKey('library-configure-intros')), findsNothing);
    expect(
        find.descendant(of: find.byType(SessionClipsPage), matching: find.byKey(const ValueKey('library-import-video'))),
        findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('library-clip-remote')));
    await settle();
    expect(find.text('Not available on this device'), findsWidgets);
    expect(find.byType(SessionClipsPage), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    var closed = false;
    unawaited(db.close().then((_) => closed = true));
    for (var i = 0; !closed && i < 50; i++) {
      await settle();
    }
  });
}
