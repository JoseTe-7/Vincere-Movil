import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/core/build_flavor.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/media/media_store_io.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('es'));
  List<String> paths(Capabilities caps) =>
      [for (final d in VincereNavigationLeading.destinationsFor(caps, l10n)) d.$1];

  test('the default build is not the LAN flavor', () => expect(kIsLanViewer, isFalse));

  test('the Web App offers everything but the camera', () {
    expect(paths(Capabilities.web),
        ['/', '/viewer', '/youtube', '/live-tag', '/library', '/teams', '/profile', '/settings']);
    expect(Capabilities.web.connectsByRelayOnly, isTrue);
    expect(Capabilities.web.originIsCamera, isFalse);
    expect(Capabilities.web.canCaptureYoutube, isFalse);
    expect(Capabilities.web.canScanQr, isFalse);
    expect(Capabilities.web.canRenderClips, isFalse);
    expect(VincereNavigationLeading.destinationsFor(Capabilities.web, l10n)[1].$2, l10n.webConnectNav);
  });

  test('the LAN Viewer keeps the reduced menu and no cloud', () {
    expect(paths(Capabilities.lanViewer), ['/', '/viewer', '/teams', '/profile', '/settings']);
    expect(Capabilities.lanViewer.connectsByRelayOnly, isFalse);
    expect(Capabilities.lanViewer.originIsCamera, isTrue);
    expect(Capabilities.lanViewer.canUseCloud, isFalse);
  });

  test('Android keeps every destination', () {
    expect(paths(Capabilities.nativeAndroid), [for (final d in VincereNavigationLeading.allDestinations) d.$1]);
    expect(Capabilities.nativeAndroid.connectsByRelayOnly, isFalse);
  });

  test('live tagging is offered wherever there is a library, never on the LAN Viewer', () {
    expect(Capabilities.nativeAndroid.canTagLive, isTrue);
    expect(Capabilities.nativeIos.canTagLive, isTrue);
    expect(Capabilities.web.canTagLive, isTrue);
    expect(Capabilities.lanViewer.canTagLive, isFalse);
    expect(Capabilities.desktop.canTagLive, isFalse);
  });

  test('io media store writes, keeps sidecars and deletes them with the media', () async {
    final dir = await Directory.systemTemp.createTemp('media');
    addTearDown(() => dir.delete(recursive: true));
    final store = IoMediaStore(root: () async => dir.path);
    final ref = await store.write('clips/s/a.mp4', Stream.value([1, 2, 3]));
    await store.writeSidecar(ref, '.drawings.json', '{}');
    expect(await store.length(ref), 3);
    expect(await store.readSidecar(ref, '.drawings.json'), '{}');
    await store.delete(ref);
    expect(await store.exists(ref), isFalse);
    expect(await store.readSidecar(ref, '.drawings.json'), isNull);
  });
}
