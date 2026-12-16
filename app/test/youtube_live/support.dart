import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/analysis/analysis_providers.dart';
import 'package:vincere_handball/features/club/club_providers.dart';
import 'package:vincere_handball/features/data_export/file_delivery.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/youtube_live/youtube_media_gateway.dart';
import 'package:vincere_handball/features/youtube_live/youtube_player.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

const videoId = 'dQw4w9WgXcQ';
const projectId = 'yt:$videoId';

class FakePlayer extends YoutubePlayer {
  FakePlayer(this.videoId);

  final String videoId;
  final calls = <String>[];
  bool isReady = true;
  bool isPlaying = false;
  int? error;
  int position = 20000;
  int duration = 600000;
  bool disposed = false;

  void emit() => notifyListeners();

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
  int get durationMs => duration;

  @override
  bool get playing => isPlaying;

  @override
  void seekTo(int ms) => calls.add('seek $ms');

  @override
  void play() => calls.add('play');

  @override
  void pause() => calls.add('pause');

  @override
  void restore(int ms) => calls.add('restore $ms');

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

/// A device that downloads and cuts in memory.
class FakeGateway implements YoutubeMediaGateway {
  final files = <String, int>{};
  final deleted = <String>[];
  final cuts = <({int startMs, int endMs, String output})>[];
  final awake = <bool>[];
  int downloads = 0;
  int duration = 600000;
  Object? downloadError;

  /// Set to keep the download open until it completes (or is cancelled).
  Completer<void>? hold;

  /// Runs before each cut; throwing fails it. Gets the number of the cut, from 1.
  Future<void> Function(int number)? onCut;
  int _attempts = 0;

  static const source = '/cache/youtube_finished.mp4';

  @override
  Future<String> download(String url, void Function(double? percent, int? etaSeconds) onProgress) async {
    downloads++;
    onProgress(40, 12);
    await hold?.future;
    if (downloadError case final error?) throw error;
    files[source] = 1000;
    return source;
  }

  @override
  Future<void> cancelDownload() async {
    downloadError = PlatformException(code: 'cancelled');
    hold?.complete();
  }

  @override
  Future<int> durationMs(String path) async => duration;

  @override
  Future<String> cut({required String input, required String output, required int startMs, required int endMs}) async {
    await onCut?.call(++_attempts);
    cuts.add((startMs: startMs, endMs: endMs, output: output));
    files[output] = 100;
    return output;
  }

  @override
  Future<bool> exists(String path) async => files.containsKey(path);

  @override
  Future<int> sizeBytes(String path) async => files[path] ?? 0;

  @override
  Future<void> delete(String path) async {
    deleted.add(path);
    files.remove(path);
  }

  @override
  Future<void> keepAwake(bool on) async => awake.add(on);

  int staleCleanups = 0;

  @override
  Future<void> deleteStaleDownloads() async => staleCleanups++;
}

LibraryDatabase memoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return LibraryDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
}

/// What a test sees of one app.
class Harness {
  Harness({this.capabilities = Capabilities.web, this.library = true});

  final Capabilities capabilities;
  final bool library;
  final db = memoryDatabase();
  final gateway = FakeGateway();
  final players = <FakePlayer>[];
  final delivered = <(String, String)>[];
  late SharedPreferences prefs;

  AnalysisRepository get repo => AnalysisRepository(db);

  Future<List<Override>> overrides() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    return [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(capabilities),
      libraryDatabaseProvider.overrideWithValue(db),
      libraryStorageAvailableProvider.overrideWithValue(library),
      libraryRootProvider.overrideWithValue(() async => '/files'),
      clipFileDeleterProvider.overrideWithValue((paths) async {}),
      authorStampProvider.overrideWithValue(null),
      youtubeMediaGatewayProvider.overrideWithValue(gateway),
      youtubePlayerFactoryProvider.overrideWithValue((id) {
        final player = FakePlayer(id);
        players.add(player);
        return player;
      }),
      fileDeliveryProvider.overrideWithValue((name, bytes, mime) async => delivered.add((name, utf8.decode(bytes)))),
    ];
  }

  Future<void> pump(WidgetTester tester, Widget home, {double textScale = 1, Size size = const Size(600, 1600)}) async {
    tester.view.physicalSize = size * 1.5;
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: await overrides(),
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ));
    await tester.pumpAndSettle();
  }
}

Finder byKey(String key) => find.byKey(ValueKey(key));

/// A mark of the video [videoId], 10 s before and 3 s after [instant].
LinkedMomentRow videoMark(String id, int instant, {String project = projectId, String? rating, String? players}) =>
    LinkedMomentRow(
      id: id,
      sessionId: project,
      sourceType: youtubeSourceType,
      sourceRef: videoId,
      startMs: 0,
      endMs: 0,
      instantMs: instant,
      preMs: 10000,
      postMs: 3000,
      title: id,
      tagIdsJson: '[]',
      playerIdsJson: players,
      rating: rating,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

AnalysisProjectRow youtubeProject({String id = projectId, int? lastPositionMs, String title = 'Final'}) =>
    AnalysisProjectRow(
      id: id,
      kind: AnalysisKind.youtube,
      title: title,
      videoId: videoId,
      url: 'https://youtu.be/$videoId',
      lastPositionMs: lastPositionMs,
      isMatchActive: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
