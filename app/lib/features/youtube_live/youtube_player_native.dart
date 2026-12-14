import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'youtube_player.dart';

/// Android embeds the IFrame player in a WebView. iOS has none yet (it cannot tag YouTube,
/// see `Capabilities.nativeIos`), and neither does desktop.
YoutubePlayerFactory? get youtubePlayerFactory => Platform.isAndroid ? WebViewYoutubePlayer.new : null;

/// Origin of the embedding page: YouTube refuses embeds without an https referrer, and asks apps
/// to identify themselves with their application id.
const youtubeEmbedOrigin = 'https://com.vincerehandball.mobile';

/// The page of the player: the IFrame API, reporting to the `Vincere` JavaScript channel.
String youtubePlayerHtml(String videoId) {
  final id = jsonEncode(videoId);
  return '''<!DOCTYPE html>
<html><head>
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>html,body{margin:0;padding:0;background:#000;width:100%;height:100%;overflow:hidden}#p{width:100%;height:100%}</style>
</head><body><div id="p"></div>
<script>
var player, hold = false;
function send(m){ Vincere.postMessage(JSON.stringify(m)); }
function tick(){ if(player && player.getCurrentTime) send({t: player.getCurrentTime() || 0, d: player.getDuration() || 0}); }
function onYouTubeIframeAPIReady(){
  player = new YT.Player('p', {
    videoId: $id, width: '100%', height: '100%',
    playerVars: {playsinline: 1, rel: 0, fs: 0, origin: '$youtubeEmbedOrigin'},
    events: {
      onReady: function(){ send({ready: true}); tick(); setInterval(tick, 200); },
      onStateChange: function(e){
        if(e.data === 1 && hold){ hold = false; player.pauseVideo(); return; }
        if(e.data !== 3){ tick(); send({playing: e.data === 1}); }
      },
      onError: function(e){ send({error: e.data}); }
    }
  });
}
function restore(s){ hold = true; setTimeout(function(){ hold = false; }, 5000); player.seekTo(s, true); }
// A tap on the video moves the focus into its iframe: that play is the user's.
window.addEventListener('blur', function(){ hold = false; });
</script>
<script src="https://www.youtube.com/iframe_api" onerror="send({error: -1})"></script>
</body></html>''';
}

class WebViewYoutubePlayer extends YoutubePlayer {
  WebViewYoutubePlayer(this.videoId) {
    _controller = WebViewController();
    unawaited(_load());
  }

  final String videoId;
  late final WebViewController _controller;
  Timer? _timeout;
  bool _ready = false;
  bool _playing = false;
  bool _disposed = false;
  int? _error;
  int _positionMs = 0;
  int _durationMs = 0;

  Future<void> _load() async {
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setBackgroundColor(const Color(0xFF000000));
      await _controller.addJavaScriptChannel('Vincere', onMessageReceived: (m) => handleMessage(m.message));
      // The video stays in this page: links of the player do not take over the frame.
      await _controller.setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) => !request.isMainFrame || request.url.startsWith(youtubeEmbedOrigin)
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
      ));
      final platform = _controller.platform;
      if (platform is AndroidWebViewController) await platform.setMediaPlaybackRequiresUserGesture(false);
      if (_disposed) return;
      await _controller.loadHtmlString(youtubePlayerHtml(videoId), baseUrl: youtubeEmbedOrigin);
      _timeout = Timer(const Duration(seconds: 20), () {
        if (!_ready && _error == null) _fail(-1);
      });
    } catch (e) {
      debugPrint('Could not load the YouTube player: $e');
      _fail(-1);
    }
  }

  /// One report of the page (see [youtubePlayerHtml]).
  @visibleForTesting
  void handleMessage(String message) {
    if (_disposed) return;
    final Object? data;
    try {
      data = jsonDecode(message);
    } catch (_) {
      return;
    }
    if (data is! Map) return;
    if (data['t'] case final num t) _positionMs = (t * 1000).round();
    if (data['d'] case final num d) _durationMs = (d * 1000).round();
    var changed = false;
    if (data['ready'] == true) {
      _timeout?.cancel();
      _ready = true;
      _error = null;
      changed = true;
    }
    if (data['playing'] case final bool playing when playing != _playing) {
      _playing = playing;
      changed = true;
    }
    if (data['error'] case final num code) {
      _fail(code.toInt());
      return;
    }
    if (changed) notifyListeners();
  }

  void _fail(int code) {
    if (_disposed) return;
    _timeout?.cancel();
    _error = code;
    notifyListeners();
  }

  void _run(String script) {
    if (!_ready || _disposed) return;
    unawaited(_controller.runJavaScript(script).catchError((Object e) => debugPrint('YouTube player: $e')));
  }

  @override
  Widget buildView(BuildContext context) => WebViewWidget(controller: _controller);

  @override
  bool get ready => _ready;

  @override
  int? get errorCode => _error;

  @override
  int get positionMs => _positionMs;

  @override
  int get durationMs => _durationMs;

  @override
  bool get playing => _playing;

  @override
  void seekTo(int ms) {
    _run('hold = false; player.seekTo(${ms / 1000}, true)');
    _positionMs = ms;
  }

  @override
  void play() => _run('hold = false; player.playVideo()');

  @override
  void pause() => _run('player.pauseVideo()');

  @override
  void restore(int ms) {
    _run('restore(${ms / 1000})');
    _positionMs = ms;
  }

  @override
  void dispose() {
    _disposed = true;
    _timeout?.cancel();
    // A WebView keeps sounding until its page goes.
    unawaited(_controller.loadHtmlString('<html></html>').catchError((Object _) {}));
    super.dispose();
  }
}
