import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:replay_protocol/replay_protocol.dart';

import 'relay_status.dart';

/// Makes the Camera reachable from the internet through the relay (see `relay/`).
///
/// The Camera dials out (works behind CG-NAT and firewalls, nothing is opened on the router) and
/// keeps one *control* WebSocket to the relay. For each remote Viewer the relay announces a session
/// id; the agent opens a *data* WebSocket for it and serves the tunnel protocol on it: every
/// request becomes a real HTTP request to this device's own API server on loopback, every
/// WebSocket session a real local WebSocket. So the whole API v1 (pairing, token auth, Range
/// downloads, events, live-view signaling) works unchanged, and no API code knows about the relay.
///
/// Live video does not go through here: it is WebRTC, negotiated with the signaling that does.
class CameraRelayAgent implements RelayHandle {
  CameraRelayAgent({
    required this.relay,
    required this.roomId,
    required this.roomSecret,
    required this.codeHash,
    required this.localPort,
    this.maxBackoff = const Duration(seconds: 30),
  });

  /// `https://relay.example.com` (or `http://` for a local test relay).
  final Uri relay;
  final String roomId;
  final String roomSecret;

  /// SHA-256 of the pairing code as the relay stores it (never the code itself).
  final String codeHash;
  final int localPort;
  final Duration maxBackoff;

  final _status = StreamController<RelayStatus>.broadcast();
  final _viewers = StreamController<int>.broadcast();
  final _pipes = <_Pipe>{};
  RelayStatus _current = RelayStatus.off;
  WebSocket? _control;
  bool _running = false;
  Completer<void>? _wake;

  @override
  RelayStatus get status => _current;
  @override
  Stream<RelayStatus> get statusChanges => _status.stream;

  /// Remote viewers currently connected through the relay.
  @override
  int get viewerCount => _pipes.length;
  Stream<int> get viewerCountChanges => _viewers.stream;

  Uri _wsUri(String path, [Map<String, String> query = const {}]) => relay.replace(
        scheme: relay.scheme == 'http' ? 'ws' : 'wss',
        path: path,
        queryParameters: {'room': roomId, 'secret': roomSecret, ...query},
      );

  void start() {
    if (_running) return;
    _running = true;
    unawaited(_run());
  }

  @override
  Future<void> stop() async {
    _running = false;
    _wake?.complete();
    for (final pipe in _pipes.toList()) {
      pipe.close();
    }
    await _control?.close().catchError((Object _) {});
    _control = null;
    _set(RelayStatus.off);
  }

  /// Reconnect now (network changed) instead of waiting for the backoff.
  @override
  void retryNow() {
    final wake = _wake;
    if (wake != null && !wake.isCompleted) wake.complete();
  }

  void _set(RelayStatus status) {
    if (_current == status) return;
    _current = status;
    if (!_status.isClosed) _status.add(status);
  }

  Future<void> _run() async {
    var failures = 0;
    final random = Random();
    while (_running) {
      _set(RelayStatus.connecting);
      try {
        final ws = await WebSocket.connect(_wsUri(RelayApi.camera).toString()).timeout(const Duration(seconds: 15));
        _control = ws;
        // Dart answers the relay's pings by itself; this detects a dead link from our side too.
        ws.pingInterval = const Duration(seconds: 20);
        ws.add(jsonEncode({'t': 'hello', 'codeHash': codeHash}));
        final ready = Completer<void>();
        final closed = Completer<void>();
        ws.listen(
          (message) {
            if (message is! String) return;
            final Object? decoded;
            try {
              decoded = jsonDecode(message);
            } catch (_) {
              return;
            }
            if (decoded is! Map<String, Object?>) return;
            switch (decoded['t']) {
              case 'ready':
                if (!ready.isCompleted) ready.complete();
                failures = 0;
                _set(RelayStatus.online);
              case 'viewer':
                final sid = decoded['sid'];
                if (sid is String) unawaited(_openPipe(sid));
            }
          },
          onDone: () {
            if (!closed.isCompleted) closed.complete();
          },
          onError: (Object _) {
            if (!closed.isCompleted) closed.complete();
          },
          cancelOnError: true,
        );
        await closed.future;
        final code = ws.closeCode;
        _control = null;
        if (code == 4401) {
          _set(RelayStatus.unauthorized);
        } else if (_running) {
          _set(RelayStatus.error);
        }
      } catch (_) {
        _control = null;
        if (_running) _set(RelayStatus.error);
      }
      if (!_running) return;
      failures++;
      final base = min(maxBackoff.inMilliseconds, 1000 * (1 << min(failures, 5)));
      final delay = Duration(milliseconds: base + random.nextInt(500));
      final wake = _wake = Completer<void>();
      final timer = Timer(delay, () {
        if (!wake.isCompleted) wake.complete();
      });
      await wake.future;
      timer.cancel();
      _wake = null;
    }
  }

  Future<void> _openPipe(String sid) async {
    WebSocket ws;
    try {
      ws = await WebSocket.connect(_wsUri(RelayApi.cameraData, {'sid': sid}).toString()).timeout(const Duration(seconds: 10));
    } catch (_) {
      return; // The relay times the viewer out; it will retry.
    }
    if (!_running) {
      unawaited(ws.close());
      return;
    }
    ws.pingInterval = const Duration(seconds: 20);
    final pipe = _Pipe(ws, localPort, onClosed: (p) {
      _pipes.remove(p);
      if (!_viewers.isClosed) _viewers.add(_pipes.length);
    });
    _pipes.add(pipe);
    _viewers.add(_pipes.length);
  }

  Future<void> dispose() async {
    await stop();
    await _status.close();
    await _viewers.close();
  }
}

/// One Viewer's pipe: serves tunnel streams against the local API server.
class _Pipe {
  _Pipe(this._ws, this._port, {required this.onClosed}) {
    _http = HttpClient()
      ..autoUncompress = false // Range offsets refer to the bytes on the wire
      ..connectionTimeout = const Duration(seconds: 5)
      ..idleTimeout = const Duration(seconds: 30);
    _ws.listen(_onData, onDone: close, onError: (Object _) => close(), cancelOnError: true);
    _lastHeard = DateTime.now();
    _watchdog = Timer.periodic(const Duration(seconds: 10), (_) {
      // The viewer pings every 10 s; silence for 45 s means the mobile link is gone.
      if (DateTime.now().difference(_lastHeard) > const Duration(seconds: 45)) close();
    });
  }

  final WebSocket _ws;
  final int _port;
  final void Function(_Pipe) onClosed;
  late final HttpClient _http;
  late final Timer _watchdog;
  late DateTime _lastHeard;
  bool _closed = false;
  final _requests = <int, _Request>{};
  final _sockets = <int, WebSocket>{};

  void _send(TunnelFrame frame) {
    if (_closed) return;
    try {
      _ws.add(frame.encode());
    } catch (_) {
      close();
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _watchdog.cancel();
    for (final r in _requests.values) {
      r.abort();
    }
    _requests.clear();
    for (final s in _sockets.values) {
      unawaited(s.close().catchError((Object _) {}));
    }
    _sockets.clear();
    _http.close(force: true);
    unawaited(_ws.close().catchError((Object _) {}));
    onClosed(this);
  }

  void _onData(Object? data) {
    _lastHeard = DateTime.now();
    if (data is! List<int>) return;
    final frame = TunnelFrame.decode(data);
    if (frame == null) return;
    final id = frame.stream;
    switch (frame.type) {
      case TunnelFrameType.ping:
        _send(TunnelFrame(TunnelFrameType.pong, 0));
      case TunnelFrameType.request:
        final spec = frame.jsonBody;
        final request = _requests[id] = _Request(this, id);
        unawaited(request.begin(
          spec['m'] as String? ?? 'GET',
          spec['p'] as String? ?? '/',
          {for (final e in ((spec['h'] as Map<String, Object?>?) ?? const {}).entries) e.key: '${e.value}'},
        ));
      case TunnelFrameType.requestBody:
        _requests[id]?.addBody(frame.body!);
      case TunnelFrameType.requestEnd:
        _requests[id]?.endBody();
      case TunnelFrameType.credit:
        _requests[id]?.grant(frame.creditBytes);
      case TunnelFrameType.wsOpen:
        unawaited(_openSocket(id, frame.jsonBody['p'] as String? ?? '/'));
      case TunnelFrameType.wsText:
        _sockets[id]?.add(frame.textBody);
      case TunnelFrameType.wsClose:
        final socket = _sockets.remove(id);
        if (socket != null) unawaited(socket.close(_closeCode(frame.jsonBody['c']), '').catchError((Object _) {}));
      case TunnelFrameType.cancel:
        _requests.remove(id)?.abort();
        final socket = _sockets.remove(id);
        if (socket != null) unawaited(socket.close().catchError((Object _) {}));
    }
  }

  static int _closeCode(Object? c) => c is int && (c == 1000 || (c >= 3000 && c <= 4999)) ? c : 1000;

  Future<void> _openSocket(int id, String path) async {
    try {
      final socket = await WebSocket.connect('ws://127.0.0.1:$_port$path', headers: {'x-vincere-tunnel': '1'})
          .timeout(const Duration(seconds: 5));
      if (_closed) {
        unawaited(socket.close());
        return;
      }
      _sockets[id] = socket;
      _send(TunnelFrame(TunnelFrameType.wsOpened, id));
      socket.listen(
        (message) {
          if (message is String) _send(TunnelFrame.text(TunnelFrameType.wsText, id, message));
        },
        onDone: () {
          if (_sockets.remove(id) != null) {
            _send(TunnelFrame.json(TunnelFrameType.wsClose, id, {'c': socket.closeCode ?? 1000, 'r': socket.closeReason ?? ''}));
          }
        },
        onError: (Object _) {
          if (_sockets.remove(id) != null) _send(TunnelFrame.json(TunnelFrameType.wsClose, id, {'c': 1011, 'r': 'error'}));
        },
        cancelOnError: true,
      );
    } catch (e) {
      _send(TunnelFrame.json(TunnelFrameType.error, id, {'m': 'ws_failed: $e'}));
    }
  }
}

/// One tunnelled HTTP request being served against the local API server.
class _Request {
  _Request(this._pipe, this._id);

  final _Pipe _pipe;
  final int _id;
  final _body = BytesBuilder(copy: false);
  final _bodyDone = Completer<void>();
  bool _aborted = false;
  int _credit = tunnelInitialCredit;
  StreamSubscription<List<int>>? _sub;
  HttpClientRequest? _request;

  static const _skipRequestHeaders = {'host', 'connection', 'content-length', 'transfer-encoding', 'x-vincere-tunnel'};
  static const _skipResponseHeaders = {'connection', 'transfer-encoding', 'keep-alive'};

  void addBody(Uint8List bytes) => _body.add(bytes);

  void endBody() {
    if (!_bodyDone.isCompleted) _bodyDone.complete();
  }

  void grant(int bytes) {
    _credit += bytes;
    if (_credit > 0 && (_sub?.isPaused ?? false)) _sub!.resume();
  }

  void abort() {
    _aborted = true;
    if (!_bodyDone.isCompleted) _bodyDone.complete();
    unawaited(_sub?.cancel());
    try {
      _request?.abort();
    } catch (_) {}
  }

  Future<void> begin(String method, String path, Map<String, String> headers) async {
    try {
      await _bodyDone.future;
      if (_aborted) return;
      final request = _request = await _pipe._http.openUrl(method, Uri.parse('http://127.0.0.1:${_pipe._port}$path'));
      request.followRedirects = false;
      headers.forEach((name, value) {
        if (!_skipRequestHeaders.contains(name.toLowerCase())) request.headers.set(name, value);
      });
      request.headers.set('x-vincere-tunnel', '1'); // only believed from loopback (rate-limit key)
      final bytes = _body.takeBytes();
      if (bytes.isNotEmpty) {
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close();
      if (_aborted) {
        unawaited(response.drain<void>().catchError((Object _) {}));
        return;
      }
      final out = <String, String>{};
      response.headers.forEach((name, values) {
        if (!_skipResponseHeaders.contains(name.toLowerCase())) out[name] = values.join(', ');
      });
      _pipe._send(TunnelFrame.json(
          TunnelFrameType.response, _id, {'s': response.statusCode, 'r': response.reasonPhrase, 'h': out}));
      final done = Completer<void>();
      _sub = response.listen(
        (chunk) {
          for (var i = 0; i < chunk.length; i += tunnelChunkSize) {
            final end = min(i + tunnelChunkSize, chunk.length);
            final piece = chunk is Uint8List ? Uint8List.sublistView(chunk, i, end) : Uint8List.fromList(chunk.sublist(i, end));
            _pipe._send(TunnelFrame(TunnelFrameType.responseBody, _id, piece));
          }
          _credit -= chunk.length;
          // Out of credit: stop reading the local file until the viewer has consumed what it got.
          if (_credit <= 0) _sub?.pause();
        },
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
        onError: (Object _) {
          if (!done.isCompleted) done.complete();
        },
        cancelOnError: true,
      );
      await done.future;
      if (!_aborted) _pipe._send(TunnelFrame(TunnelFrameType.responseEnd, _id));
    } catch (e) {
      if (!_aborted) _pipe._send(TunnelFrame.json(TunnelFrameType.error, _id, {'m': '$e'}));
    } finally {
      _pipe._requests.remove(_id);
    }
  }
}
