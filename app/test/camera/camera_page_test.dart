import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/app.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/camera/camera_page.dart';
import 'package:vincere_handball/features/camera/camera_session.dart';
import 'package:vincere_handball/features/camera/capture_layer.dart';
import 'package:vincere_handball/features/server/api_server.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:replay_capture_android/replay_capture_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_capture_layer.dart';
import 'fake_server_platform.dart';

Future<SharedPreferences> _pumpCamera(
  WidgetTester tester,
  FakeCaptureLayer fake, {
  double height = 1080,
  double width = 2400,
  FakeServerPlatform? server,
  Map<String, Object> saved = const {},
}) async {
  // A landscape phone; tests that read the whole status panel use a taller view.
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'role': 'camera', 'app.locale': 'system', ...saved});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
      captureLayerProvider.overrideWithValue(fake),
      serverPlatformProvider.overrideWithValue((server ?? FakeServerPlatform()).platform),
    ],
    child: const VincereHandballApp(),
  ));
  await tester.pumpAndSettle();
  // A saved role no longer skips the menu: open the Camera the way the menu does.
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/camera');
  await tester.pumpAndSettle();
  return prefs;
}

/// Opens the technical panel of the HUD and its collapsed "Advanced" section.
Future<void> _openAdvanced(WidgetTester tester) async {
  await _tapNow(tester, find.byKey(const Key('camera-panel-button')));
  await _tapVisible(tester, find.text('Advanced'));
}

/// Opens the quick-invitation card (QR + code) of the HUD.
Future<void> _openInvite(WidgetTester tester) => _tapNow(tester, find.byKey(const Key('camera-invite-button')));

/// Closes the open bottom sheet by tapping its barrier.
Future<void> _dismissSheet(WidgetTester tester) async {
  await tester.tapAt(const Offset(4, 4));
  await tester.pumpAndSettle();
}

/// Taps [finder]; inside the technical sheet it scrolls to it first (it may be below the fold).
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isNotEmpty) {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
  }
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The Camera's own recording buttons (on the preview in setup, on the black operating screen).
Finder _rec(String name) => find.byKey(Key('camera-rec-$name'));

Future<void> _tapNow(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool _operating(WidgetTester tester) => find.byKey(const Key('camera-operating')).evaluate().isNotEmpty;

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.localesTestValue = const [Locale('en')]);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearLocalesTestValue());

  testWidgets('setup has a back arrow that returns to the main menu', (tester) async {
    await _pumpCamera(tester, FakeCaptureLayer());
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
  });

  testWidgets('asks for permissions and auto-starts the default profile', (tester) async {
    final fake = FakeCaptureLayer();
    await _pumpCamera(tester, fake);

    expect(fake.calls.take(2), ['cameraPermission', 'notificationPermission']);
    expect(fake.starts, ['1080p30']);
    expect(find.byType(Texture), findsOneWidget);
  });

  testWidgets('falls back to the first profile without 1080p30', (tester) async {
    final fake = FakeCaptureLayer(profiles: [profile('720p30', width: 1280, height: 720), profile('1080p60', fps: 60)]);
    await _pumpCamera(tester, fake);
    expect(fake.starts, ['720p30']);
  });

  testWidgets('starts even when notifications are denied', (tester) async {
    final fake = FakeCaptureLayer(notificationsGranted: false);
    await _pumpCamera(tester, fake);
    expect(fake.starts, ['1080p30']);
    expect(find.textContaining('Notifications are off'), findsOneWidget);
  });

  testWidgets('shows a retry when camera permission is denied', (tester) async {
    final fake = FakeCaptureLayer(cameraGranted: false);
    await _pumpCamera(tester, fake);
    expect(fake.starts, isEmpty);
    expect(find.text('VincereHandball needs camera and storage permissions to record. On Android 8.1 and 9, also allow storage access.'), findsOneWidget);

    fake.cameraGranted = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(fake.starts, ['1080p30']);
  });

  testWidgets('changing the profile restarts capture', (tester) async {
    final fake = FakeCaptureLayer();
    await _pumpCamera(tester, fake);
    await _openAdvanced(tester);

    await _tapVisible(tester, find.byKey(const Key('camera-profile')));
    await tester.tap(find.text('1080p60 · 20 Mbps · 9.0 GB/h').last);
    await tester.pumpAndSettle();

    expect(fake.calls.where((c) => c == 'stop' || c.startsWith('start:')), ['start:1080p30', 'stop', 'start:1080p60']);
  });

  testWidgets('the chosen profile is remembered for the next session', (tester) async {
    final eight = CaptureProfile(id: '1080p30-8m', width: 1920, height: 1080, fps: 30, bitrate: 8000000);
    final fake = FakeCaptureLayer(profiles: [profile('1080p30'), eight]);
    final prefs = await _pumpCamera(tester, fake);
    await _openAdvanced(tester);
    await _tapVisible(tester, find.byKey(const Key('camera-profile')));
    await tester.tap(find.text('1080p30 · 8 Mbps · 3.6 GB/h').last);
    await tester.pumpAndSettle();
    expect(fake.starts, ['1080p30', '1080p30-8m']);
    expect(prefs.getString('camera.profile'), '1080p30-8m');

    await tester.pumpWidget(const SizedBox());
    final next = FakeCaptureLayer(profiles: [profile('1080p30'), eight]);
    await _pumpCamera(tester, next, saved: {'camera.profile': '1080p30-8m'});
    expect(next.starts, ['1080p30-8m']);
  });

  testWidgets('a remembered profile the device lacks falls back to the default', (tester) async {
    final fake = FakeCaptureLayer();
    await _pumpCamera(tester, fake, saved: {'camera.profile': '1080p30-8m'});
    expect(fake.starts, ['1080p30']);
  });

  testWidgets('shows stats from the stream', (tester) async {
    final fake = FakeCaptureLayer();
    await _pumpCamera(tester, fake, height: 2400);

    fake.statsController.add(stats(plugged: false));
    await tester.pumpAndSettle();
    await _openAdvanced(tester);
    expect(find.text('30.0 fps'), findsOneWidget);
    expect(find.text('42 s · 100 MB'), findsOneWidget);
    expect(find.text('3 clips · 30 MB'), findsOneWidget);
    expect(find.text('36.5 °C · 80 % · not charging'), findsOneWidget);
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Not charging. Connect power for long sessions.'), findsOneWidget);
  });

  testWidgets('power-saving mode turns the preview off and a tap brings it back', (tester) async {
    final fake = FakeCaptureLayer();
    await _pumpCamera(tester, fake);
    fake.statsController.add(stats());
    await tester.pumpAndSettle();

    // Power-saving mode is a single button: one tap darkens the screen.
    await tester.tap(find.byKey(const Key('camera-power-saver')));
    await tester.pumpAndSettle();
    expect(fake.calls.last, 'preview:false');
    expect(find.byType(Texture), findsNothing);
    expect(find.text('REC · buffer 42 s · outbox 3 · 36.5 °C'), findsOneWidget);

    await tester.tap(find.byKey(const Key('camera-operating')));
    await tester.pumpAndSettle();
    expect(fake.calls.last, 'preview:true');
    expect(find.byType(Texture), findsOneWidget);
    expect(fake.starts, ['1080p30'], reason: 'operating mode must not restart capture');
  });

  testWidgets('the Camera has no manual recording controls and no Entreno/Partido slider', (tester) async {
    final server = FakeServerPlatform();
    final fake = FakeCaptureLayer();
    await _pumpCamera(tester, fake, server: server);
    fake.statsController.add(stats());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('camera-power-saver')), findsOneWidget);
    expect(find.byKey(const Key('camera-match-mode')), findsNothing);
    expect(find.byKey(const Key('camera-recording')), findsNothing);
    expect(_rec('record'), findsNothing);
    expect(find.text('ENTRENO'), findsNothing);

    // The same in the power-saving screen the first viewer switches on.
    server.last!.viewers.add(1);
    await tester.pumpAndSettle();
    expect(_operating(tester), isTrue);
    expect(find.byKey(const Key('camera-recording')), findsNothing);
    expect(_rec('record'), findsNothing);
  });

  testWidgets('camera errors are shown until dismissed', (tester) async {
    final fake = FakeCaptureLayer();
    await _pumpCamera(tester, fake);

    fake.errorsController.add('Camera device disconnected');
    await tester.pumpAndSettle();
    expect(find.text('Camera errors'), findsOneWidget);
    expect(find.text('Camera device disconnected'), findsOneWidget);

    await _tapVisible(tester, find.text('Dismiss'));
    expect(find.text('Camera device disconnected'), findsNothing);
  });

  testWidgets('a failed start is shown with a retry', (tester) async {
    final fake = FakeCaptureLayer()..startError = Exception('encoder missing');
    await _pumpCamera(tester, fake);
    expect(find.textContaining('The camera could not start'), findsOneWidget);
    expect(find.textContaining('encoder missing'), findsOneWidget);

    fake.startError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(Texture), findsOneWidget);
  });

  testWidgets('switching role stops capture', (tester) async {
    final fake = FakeCaptureLayer();
    final prefs = await _pumpCamera(tester, fake);

    await tester.tap(find.byTooltip('Switch role'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(fake.calls.last, 'stop');
    expect(prefs.getString('role'), isNull);
  });

  testWidgets('the Advanced section lives in the technical panel, collapsed, with the profile selector', (tester) async {
    await _pumpCamera(tester, FakeCaptureLayer());
    expect(find.text('Advanced'), findsNothing);
    expect(find.byKey(const Key('camera-profile')), findsNothing);
    await _tapNow(tester, find.byKey(const Key('camera-panel-button')));
    expect(find.text('Advanced'), findsOneWidget);
    expect(find.byKey(const Key('camera-profile')), findsNothing);
    expect(find.text('Frame rate'), findsNothing);

    await _tapVisible(tester, find.text('Advanced'));
    expect(find.byKey(const Key('camera-profile')), findsOneWidget);
    expect(find.text('1080p30 · 20 Mbps · 9.0 GB/h'), findsOneWidget);
    expect(find.text('Save test clip (last 20 s)'), findsOneWidget);
  });

  testWidgets('warnings float over the viewfinder without opening the panel', (tester) async {
    final fake = FakeCaptureLayer(notificationsGranted: false);
    await _pumpCamera(tester, fake, height: 2400);
    fake.statsController.add(stats(plugged: false));
    fake.thermalController.add(ThermalEvent(status: 2, action: ThermalAction.none));
    fake.errorsController.add('Camera device disconnected');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('camera-profile')), findsNothing);
    expect(find.text('Not charging. Connect power for long sessions.'), findsOneWidget);
    expect(find.text('The phone is hot (Moderate). Shade it or lower the quality.'), findsOneWidget);
    expect(find.textContaining('Notifications are off'), findsOneWidget);
    expect(find.text('Camera device disconnected'), findsOneWidget);
  });

  testWidgets('fits a small landscape phone (640x360) in both modes', (tester) async {
    final server = FakeServerPlatform();
    final fake = FakeCaptureLayer(notificationsGranted: false);
    // 1600x900 physical at 2.5 = 640x360 logical.
    await _pumpCamera(tester, fake, width: 1600, height: 900, server: server);
    fake.statsController.add(stats(plugged: false));
    fake.thermalController.add(ThermalEvent(status: 3, action: ThermalAction.none));
    fake.errorsController.add('Camera device disconnected');
    await tester.pumpAndSettle();
    await _openInvite(tester);
    expect(find.byKey(const Key('camera-pairing-code')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _dismissSheet(tester);
    await _openAdvanced(tester);
    expect(tester.takeException(), isNull);
    await _dismissSheet(tester);

    server.last!.viewers.add(3);
    await tester.pumpAndSettle();
    expect(_operating(tester), isTrue);
    expect(find.text('Severe'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('adaptive layout', () {
    // Portrait phone, landscape phone and a large text scale: nothing may overflow in either mode.
    for (final (name, w, h, scale) in [
      ('portrait 390x844', 390.0, 844.0, 1.0),
      ('landscape 844x390', 844.0, 390.0, 1.0),
      ('portrait 390x844 text x2', 390.0, 844.0, 2.0),
      ('landscape 844x390 text x2', 844.0, 390.0, 2.0),
    ]) {
      testWidgets('setup and power-saving fit in $name', (tester) async {
        final server = FakeServerPlatform();
        final fake = FakeCaptureLayer(notificationsGranted: false);
        // The app starts on the default view (the role menu is not under test) and is then resized.
        await _pumpCamera(tester, fake, server: server);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = Size(w * 2.5, h * 2.5); // devicePixelRatio is 2.5
        await tester.pumpAndSettle();
        fake.statsController.add(stats(plugged: false));
        fake.thermalController.add(ThermalEvent(status: 3, action: ThermalAction.none));
        fake.errorsController.add('Camera device disconnected');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('camera-live-pill')), findsOneWidget);
        expect(find.byKey(const Key('camera-code-chip')), findsOneWidget);
        expect(find.byKey(const Key('camera-power-saver')), findsOneWidget);
        expect(find.byKey(const Key('camera-invite-button')), findsOneWidget);
        expect(find.byTooltip('Back'), findsOneWidget);

        await _openInvite(tester);
        expect(find.byKey(const Key('camera-pairing-code')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _dismissSheet(tester);
        await _openAdvanced(tester);
        expect(find.byKey(const Key('camera-profile')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _dismissSheet(tester);

        server.last!.viewers.add(1);
        await tester.pumpAndSettle();
        expect(_operating(tester), isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('rotating the device reflows the HUD without losing state', (tester) async {
      final fake = FakeCaptureLayer();
      await _pumpCamera(tester, fake);
      tester.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hud-portrait'), skipOffstage: false), findsOneWidget);

      tester.view.physicalSize = const Size(844 * 2.5, 390 * 2.5);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hud-landscape'), skipOffstage: false), findsOneWidget);
      expect(find.byKey(const Key('hud-portrait'), skipOffstage: false), findsNothing);
      expect(find.byType(Texture), findsOneWidget);
      expect(fake.starts, ['1080p30'], reason: 'rotating must not restart capture');
      expect(tester.takeException(), isNull);
    });
  });

  group('full-session recording', () {
    testWidgets('recovers crashed recordings on entry, before the first start, with a note', (tester) async {
      final old = RecordingSaved(
          name: 'VincereHandball_old.mp4', parts: 1, durationMs: 47 * 60000, bytes: 1, reason: RecordingEnd.recovered);
      final fake = FakeCaptureLayer()..toRecover = [old];
      await _pumpCamera(tester, fake, height: 2400);

      expect(fake.calls.where((c) => c == 'recoverRecordings' || c.startsWith('start:')),
          ['recoverRecordings', 'start:1080p30']);
      expect(find.text('Recovered a 47 min recording'), findsOneWidget);

      // The same file announced again by the recorder's event is not a second note.
      fake.recordingSavedController.add(old);
      await tester.pumpAndSettle();
      expect(find.text('Recovered a 47 min recording'), findsOneWidget);

      await _tapVisible(
          tester, find.descendant(of: find.byKey(const Key('camera-recovered')), matching: find.text('Dismiss')));
      expect(find.text('Recovered a 47 min recording'), findsNothing);
    });

    testWidgets('tells when a recording asked for by a viewer stopped because the Camera ran out of space',
        (tester) async {
      final fake = FakeCaptureLayer();
      await _pumpCamera(tester, fake, height: 2400);
      fake.recordingSavedController
          .add(RecordingSaved(name: 'a.mp4', parts: 1, durationMs: 3600000, bytes: 1, reason: RecordingEnd.lowSpace));
      await tester.pumpAndSettle();
      expect(find.text('The camera ran out of space: the recording stopped and was saved (1 h)'), findsOneWidget);
    });
  });

  group('automatic operating mode', () {
    testWidgets('the first viewer turns the screen black', (tester) async {
      final server = FakeServerPlatform();
      final fake = FakeCaptureLayer();
      await _pumpCamera(tester, fake, server: server);
      expect(_operating(tester), isFalse);

      server.last!.viewers.add(1);
      await tester.pumpAndSettle();
      expect(_operating(tester), isTrue);
      expect(fake.calls.last, 'preview:false');
      expect(find.byType(Texture), findsNothing);
    });

    testWidgets('is not forced again while viewers stay connected', (tester) async {
      final server = FakeServerPlatform();
      final fake = FakeCaptureLayer();
      await _pumpCamera(tester, fake, server: server);
      final api = server.last!;
      api.viewers.add(1);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('camera-operating')));
      await tester.pumpAndSettle();
      expect(_operating(tester), isFalse);

      // More viewers join, or one leaves: the coach stays in setup.
      api.viewers.add(2);
      await tester.pumpAndSettle();
      api.viewers.add(1);
      await tester.pumpAndSettle();
      expect(_operating(tester), isFalse);
      expect(fake.calls.last, 'preview:true');

      // The viewer drops and reconnects (screen lock, Wi-Fi blip) right after the coach woke the
      // Camera: it must not blank the screen mid-reframing.
      api.viewers.add(0);
      await tester.pumpAndSettle();
      api.viewers.add(1);
      await tester.pumpAndSettle();
      expect(_operating(tester), isFalse);

      // Long after the wake, everyone left and someone connects again: operating mode once more.
      final container = ProviderScope.containerOf(tester.element(find.byType(CameraPage)));
      container.read(cameraSessionProvider.notifier).lastWokenAt =
          DateTime.now().subtract(autoOperatingQuietPeriod + const Duration(seconds: 1));
      api.viewers.add(0);
      await tester.pumpAndSettle();
      expect(_operating(tester), isFalse);
      api.viewers.add(1);
      await tester.pumpAndSettle();
      expect(_operating(tester), isTrue);
    });
  });

  group('pairing', () {
    testWidgets('shows the QR, the code, the URL and the viewer count once capture runs', (tester) async {
      final server = FakeServerPlatform();
      await _pumpCamera(tester, FakeCaptureLayer(), server: server, height: 2400);

      final api = server.last!;
      expect(api.started, isTrue);
      final secrets = api.config.secrets;
      expect(secrets.code, matches(RegExp(r'^\d{6}$')));
      expect(secrets.token, matches(RegExp(r'^[0-9a-f]{32}$')));

      final viewerUrl = 'http://192.168.43.1:8080/?k=${secrets.token}';
      final url = '$viewerUrl&m=${api.config.taggerHub!.signer.secret}';
      await _openInvite(tester);
      expect(find.text('${secrets.code.substring(0, 3)} ${secrets.code.substring(3)}'), findsOneWidget);
      // Least privilege: the default invitation carries no tagging key.
      expect(find.text(viewerUrl), findsOneWidget);
      expect(tester.widget<QrImageView>(find.byType(QrImageView)).semanticsLabel, viewerUrl);
      await tester.tap(find.text('Tagger'));
      await tester.pumpAndSettle();
      expect(find.text(url), findsOneWidget);
      expect(tester.widget<QrImageView>(find.byType(QrImageView)).semanticsLabel, url);
      expect(find.text('No viewers connected'), findsOneWidget);
      await _dismissSheet(tester);

      api.viewers.add(2);
      await tester.pumpAndSettle();
      // The first viewers switch to operating mode; a tap wakes the setup screen again.
      await tester.tap(find.byKey(const Key('camera-operating')));
      await tester.pumpAndSettle();
      await _openInvite(tester);
      expect(find.text('2 viewers connected'), findsOneWidget);
    });

    testWidgets('/info reports the camera id, device name and current profile', (tester) async {
      final server = FakeServerPlatform();
      final prefs = await _pumpCamera(tester, FakeCaptureLayer(), server: server);

      final info = server.last!.config.cameraInfo();
      expect(info.protocolVersion, 1);
      expect(info.name, 'Test Phone');
      expect(info.profileId, '1080p30');
      expect(info.cameraId, prefs.getString('cameraId'));
      expect(info.cameraId, isNotEmpty);
    });

    testWidgets('says so when there is no Wi-Fi or hotspot', (tester) async {
      await _pumpCamera(tester, FakeCaptureLayer(), server: FakeServerPlatform(address: null), height: 2400);
      await _openInvite(tester);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.textContaining('No Wi-Fi or hotspot found'), findsOneWidget);
    });

    testWidgets('a profile change keeps the server and its token', (tester) async {
      final server = FakeServerPlatform();
      final fake = FakeCaptureLayer();
      await _pumpCamera(tester, fake, server: server);
      await _openAdvanced(tester);

      await _tapVisible(tester, find.byKey(const Key('camera-profile')));
      await tester.tap(find.text('1080p60 · 20 Mbps · 9.0 GB/h').last);
      await tester.pumpAndSettle();

      expect(fake.starts, ['1080p30', '1080p60']);
      expect(server.servers, hasLength(1));
      expect(server.last!.closed, isFalse);
      expect(server.last!.config.cameraInfo().profileId, '1080p60');
      // Viewers are told to renegotiate their live view.
      expect(server.last!.restarts, 1);
    });

    testWidgets('the operating line shows the viewer count', (tester) async {
      final server = FakeServerPlatform();
      final fake = FakeCaptureLayer();
      await _pumpCamera(tester, fake, server: server);
      server.last!.viewers.add(1);
      await tester.pumpAndSettle();
      expect(find.text('1 viewer'), findsOneWidget);
    });

    testWidgets('leaving the Camera role stops the server', (tester) async {
      final server = FakeServerPlatform();
      await _pumpCamera(tester, FakeCaptureLayer(), server: server);

      await tester.tap(find.byTooltip('Switch role'));
      await tester.pumpAndSettle();
      expect(server.last!.closed, isTrue);
    });
  });
}
