import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'youtube_player.dart';

const YoutubePlayerFactory youtubePlayerFactory = _IframePlayer.new;

@JS('YT.Player')
extension type _YtPlayer._(JSObject _) implements JSObject {
  external factory _YtPlayer(web.HTMLElement element, JSObject options);
  external double? getCurrentTime();
  external double? getDuration();
  external void seekTo(double seconds, bool allowSeekAhead);
  external void playVideo();
  external void pauseVideo();
  external void destroy();
}

extension type _YtEvent._(JSObject _) implements JSObject {
  external JSAny? get data;
}

Future<void>? _api;

/// Loads the IFrame Player API once, the first time a player is shown.
Future<void> _loadApi() {
  if (_api case final api?) return api;
  final done = Completer<void>();
  bool loaded() => globalContext.has('YT') && (globalContext['YT'] as JSObject).has('Player');
  if (loaded()) return _api = Future.value();
  globalContext['onYouTubeIframeAPIReady'] = (() {
    if (!done.isCompleted) done.complete();
  }).toJS;
  final script = web.HTMLScriptElement()..src = 'https://www.youtube.com/iframe_api';
  void fail() {
    if (done.isCompleted) return;
    _api = null;
    script.remove();
    done.completeError(StateError('YouTube API unavailable'));
  }

  script.onerror = ((web.Event _) => fail()).toJS;
  web.document.head!.append(script);
  Timer(const Duration(seconds: 20), fail);
  return _api = done.future;
}

var _views = 0;

class _IframePlayer extends YoutubePlayer {
  _IframePlayer(this.videoId) {
    _viewType = 'vincere-youtube-${_views++}';
    final host = _host = web.HTMLDivElement()
      ..style.width = '100%'
      ..style.height = '100%';
    // YT.Player replaces this element with its iframe.
    final target = web.HTMLDivElement();
    host.append(target);
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) => host);
    web.window.addEventListener('blur', _onBlur);
    unawaited(_create(target));
  }

  final String videoId;
  late final String _viewType;
  _YtPlayer? _player;
  late final web.HTMLDivElement _host;
  bool _ready = false;
  bool _disposed = false;
  int? _error;
  bool _playing = false;

  /// Set while restoring a position: seeking a cued video starts it, which is undone once.
  bool _holdPaused = false;
  Timer? _holdTimer;

  /// The window loses focus to the iframe when the user clicks the video: that play is theirs.
  late final JSFunction _onBlur = ((web.Event _) {
    // The focused element is only known after the event.
    Timer(Duration.zero, () {
      if (_host.contains(web.document.activeElement)) _holdPaused = false;
    });
  }).toJS;

  Future<void> _create(web.HTMLElement target) async {
    try {
      await _loadApi();
    } catch (_) {
      _fail(-1);
      return;
    }
    if (_disposed) return;
    final events = JSObject()
      ..['onReady'] = ((_YtEvent _) {
        if (_disposed) return;
        _ready = true;
        notifyListeners();
      }).toJS
      ..['onStateChange'] = ((_YtEvent e) {
        if (_disposed) return;
        // 1 playing, 3 buffering.
        final state = (e.data as JSNumber?)?.toDartInt;
        if (state == 1 && _holdPaused) {
          _holdPaused = false;
          _player?.pauseVideo();
          return;
        }
        final playing = state == 1;
        if (state == 3 || playing == _playing) return;
        _playing = playing;
        notifyListeners();
      }).toJS
      ..['onError'] = ((_YtEvent e) {
        _fail((e.data as JSNumber?)?.toDartInt ?? -1);
      }).toJS;
    final options = JSObject()
      ..['videoId'] = videoId.toJS
      ..['width'] = '100%'.toJS
      ..['height'] = '100%'.toJS
      ..['playerVars'] = (JSObject()
        ..['playsinline'] = 1.toJS
        ..['rel'] = 0.toJS
        ..['origin'] = web.window.location.origin.toJS)
      ..['events'] = events;
    _player = _YtPlayer(target, options);
  }

  void _fail(int code) {
    if (_disposed) return;
    _error = code;
    notifyListeners();
  }

  @override
  Widget buildView(BuildContext context) => HtmlElementView(viewType: _viewType);

  @override
  bool get ready => _ready;

  @override
  int? get errorCode => _error;

  @override
  int get positionMs => _ready ? ((_player?.getCurrentTime() ?? 0) * 1000).round() : 0;

  @override
  int get durationMs => _ready ? ((_player?.getDuration() ?? 0) * 1000).round() : 0;

  @override
  void seekTo(int ms) {
    _holdPaused = false;
    if (_ready) _player?.seekTo(ms / 1000, true);
  }

  @override
  void play() {
    _holdPaused = false;
    if (_ready) _player?.playVideo();
  }

  @override
  void pause() {
    if (_ready) _player?.pauseVideo();
  }

  @override
  bool get playing => _playing;

  @override
  void restore(int ms) {
    if (!_ready) return;
    _holdPaused = true;
    _holdTimer?.cancel();
    _holdTimer = Timer(const Duration(seconds: 5), () => _holdPaused = false);
    _player?.seekTo(ms / 1000, true);
  }

  @override
  void setInteractive(bool interactive) {
    // Inherited by the iframe the API puts inside.
    _host.style.pointerEvents = interactive ? 'auto' : 'none';
  }

  @override
  void dispose() {
    _disposed = true;
    _ready = false;
    _holdTimer?.cancel();
    web.window.removeEventListener('blur', _onBlur);
    _player?.destroy();
    super.dispose();
  }
}
