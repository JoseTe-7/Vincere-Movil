import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/youtube_live/youtube_player_native.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();

  final scripts = <String>[];
  String? baseUrl;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams javaScriptChannelParams) async {}
  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate handler) async {}
  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async => this.baseUrl ??= baseUrl;
  @override
  Future<void> runJavaScript(String javaScript) async => scripts.add(javaScript);
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback onNavigationRequest) async {}
}

class _Platform extends WebViewPlatform {
  late _Controller controller;

  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) =>
      controller = _Controller(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams params) =>
      _Delegate(params);
}

void main() {
  test('embeds the video from an https origin and follows what the page reports', () async {
    final platform = _Platform();
    WebViewPlatform.instance = platform;
    expect(youtubePlayerHtml('abc'), contains('videoId: "abc"'));

    final player = WebViewYoutubePlayer('dQw4w9WgXcQ');
    await pumpEventQueue();
    expect(platform.controller.baseUrl, startsWith('https://'));
    var changes = 0;
    player.addListener(() => changes++);

    player.seekTo(5000);
    expect(platform.controller.scripts, isEmpty, reason: 'not ready');
    player.handleMessage('{"ready":true}');
    player.handleMessage('{"t":12.5,"d":600}');
    player.handleMessage('{"playing":true}');
    expect((player.ready, player.positionMs, player.durationMs, player.playing), (true, 12500, 600000, true));
    player.restore(30000);
    expect((platform.controller.scripts.single, player.positionMs), ('restore(30.0)', 30000));
    player.handleMessage('not json');
    player.handleMessage('{"error":150}');
    expect((player.errorCode, changes), (150, 3));
    player.dispose();
  });
}
