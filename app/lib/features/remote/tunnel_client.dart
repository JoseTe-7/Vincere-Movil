import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:replay_protocol/replay_protocol.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Opens the pipe socket to the relay. Replaced in tests.
typedef PipeConnector = Future<WebSocketChannel> Function(Uri uri);

Future<WebSocketChannel> _connectPipe(Uri uri) async {
  final channel = WebSocketChannel.connect(uri);
  await channel.ready;
  return channel;
}

/// A text WebSocket session carried by the tunnel (no Flutter types, so it is testable on the VM).
abstract class TunnelSocket {
  Stream<String> get incoming;
  void send(String text);
  Future<void> close();
}

class TunnelException implements Exception {
  const TunnelException(this.message);
  final String message;
  @override
  String toString() => 'TunnelException: $message';
}

/// The Viewer's end of a relay pipe to one remote Camera: an HTTP client and a WebSocket opener
/// whose traffic is carried as frames (see [TunnelFrameType]) to the Camera's own API server.
///
/// One pipe serves every request and socket of the Viewer. It connects on first use and again on
/// the next use after it drops (mobile networks switch), failing in-flight streams meanwhile; the
/// callers (`SessionLink`, downloads with Range) already retry.
class TunnelConnection {
  TunnelConnection({
    required this.relay,
    required this.roomId,
    PipeConnector? connect,
    this.pingInterval = const Duration(seconds: 10),
    this.silenceTimeout = const Duration(seconds: 30),
    this.connectTimeout = const Duration(seconds: 15),
  }) : _connect = connect ?? _connectPipe;

  /// `https://relay.example.com`.
  final Uri relay;
  final String roomId;
  final Duration pingInterval;
  final Duration silenceTimeout;
  final Duration connectTimeout;
  final PipeConnector _connect;

  WebSocketChannel? _channel;
  Future<WebSocketChannel>? _connecting;
  Timer? _timer;
  DateTime _lastHeard = DateTime.now();
  int _nextStream = 1;
  final _streams = <int, _Stream>{};
  bool _disposed = false;

  Uri get _pipeUri => relay.replace(
        scheme: relay.scheme == 'http' ? 'ws' : 'wss',
        path: RelayApi.viewer,
        queryParameters: {'room': roomId},
      );

  Future<WebSocketChannel> _ensure() {
    if (_disposed) return Future.error(const TunnelException('closed'));
    final live = _channel;
    if (live != null) return Future.value(live);
    return _connecting ??= _open().whenComplete(() => _connecting = null);
  }

  Future<WebSocketChannel> _open() async {
    final WebSocketChannel channel;
    try {
      channel = await _connect(_pipeUri).timeout(connectTimeout);
    } catch (e) {
      throw TunnelException('relay_unreachable: $e');
    }
    _channel = channel;
    _lastHeard = DateTime.now();
    channel.stream.listen(
      _onData,
      onDone: () => _onClosed(channel),
      onError: (Object _) => _onClosed(channel),
      cancelOnError: true,
    );
    _timer?.cancel();
    _timer = Timer.periodic(pingInterval, (_) {
      if (DateTime.now().difference(_lastHeard) > silenceTimeout) {
        _onClosed(channel);
        return;
      }
      _write(channel, TunnelFrame(TunnelFrameType.ping, 0));
    });
    return channel;
  }

  void _onClosed(WebSocketChannel channel) {
    if (!identical(channel, _channel)) return;
    final code = channel.closeCode;
    final reason = channel.closeReason;
    _channel = null;
    _timer?.cancel();
    unawaited(channel.sink.close().catchError((Object _) {}));
    final failure = TunnelException(switch (code) {
      4404 => 'camera_offline',
      4408 => 'camera_timeout',
      4429 => 'rate_limited',
      4503 => 'room_full',
      _ => 'pipe_closed${reason == null || reason.isEmpty ? '' : ': $reason'}',
    });
    for (final s in _streams.values.toList()) {
      s.fail(failure);
    }
    _streams.clear();
  }

  void _write(WebSocketChannel channel, TunnelFrame frame) {
    try {
      channel.sink.add(frame.encode());
    } catch (_) {
      _onClosed(channel);
    }
  }

  void _onData(Object? data) {
    _lastHeard = DateTime.now();
    if (data is! List<int>) return;
    final frame = TunnelFrame.decode(data);
    if (frame == null) return;
    if (frame.type == TunnelFrameType.pong) return;
    _streams[frame.stream]?.onFrame(frame);
  }

  /// Sends one HTTP request through the tunnel (what `ViewerApi` does with its `http.Client`).
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().toBytes();
    final channel = await _ensure();
    final id = _nextStream;
    _nextStream += 2;
    final stream = _HttpStream(this, channel, id, request);
    _streams[id] = stream;
    final headers = {
      for (final e in request.headers.entries)
        if (e.key.toLowerCase() != 'host') e.key: e.value,
    };
    final path = request.url.hasQuery ? '${request.url.path}?${request.url.query}' : request.url.path;
    _write(channel, TunnelFrame.json(TunnelFrameType.request, id, {'m': request.method, 'p': path, 'h': headers}));
    for (var i = 0; i < body.length; i += tunnelChunkSize) {
      _write(channel, TunnelFrame(TunnelFrameType.requestBody, id, Uint8List.sublistView(body, i, min(i + tunnelChunkSize, body.length))));
    }
    _write(channel, TunnelFrame(TunnelFrameType.requestEnd, id));
    return stream.response.future.timeout(const Duration(seconds: 30), onTimeout: () {
      stream.abort();
      throw const TunnelException('request_timeout');
    });
  }

  /// Opens a WebSocket to the Camera's API ([pathAndQuery] like `/api/v1/ws?k=<token>`).
  Future<TunnelSocket> openSocket(String pathAndQuery) async {
    final channel = await _ensure();
    final id = _nextStream;
    _nextStream += 2;
    final socket = _SocketStream(this, channel, id);
    _streams[id] = socket;
    _write(channel, TunnelFrame.json(TunnelFrameType.wsOpen, id, {'p': pathAndQuery}));
    await socket.opened.future.timeout(const Duration(seconds: 15), onTimeout: () {
      socket.abort();
      throw const TunnelException('ws_open_timeout');
    });
    return socket;
  }

  void close() {
    _disposed = true;
    _timer?.cancel();
    final channel = _channel;
    _channel = null;
    for (final s in _streams.values.toList()) {
      s.fail(const TunnelException('closed'));
    }
    _streams.clear();
    if (channel != null) unawaited(channel.sink.close().catchError((Object _) {}));
  }
}

abstract class _Stream {
  void onFrame(TunnelFrame frame);
  void fail(TunnelException error);
}

class _HttpStream implements _Stream {
  _HttpStream(this._tunnel, this._channel, this._id, this._request);

  final TunnelConnection _tunnel;
  final WebSocketChannel _channel;
  final int _id;
  final http.BaseRequest _request;
  final response = Completer<http.StreamedResponse>();
  late final StreamController<List<int>> _body = StreamController<List<int>>(
    onResume: _flushCredit,
    onCancel: () {
      if (_tunnel._streams.remove(_id) != null) _tunnel._write(_channel, TunnelFrame(TunnelFrameType.cancel, _id));
    },
  );
  int _unacknowledged = 0;
  bool _responded = false;

  /// Credit goes back to the Camera only as fast as the consumer reads, so a slow reader slows the
  /// Camera's sending instead of filling this phone's memory.
  void _flushCredit() {
    if (_unacknowledged <= 0) return;
    final grant = _unacknowledged;
    _unacknowledged = 0;
    _tunnel._write(_channel, TunnelFrame.credit(_id, grant));
  }

  void abort() {
    if (_tunnel._streams.remove(_id) != null) _tunnel._write(_channel, TunnelFrame(TunnelFrameType.cancel, _id));
  }

  @override
  void onFrame(TunnelFrame frame) {
    switch (frame.type) {
      case TunnelFrameType.response:
        if (_responded) return;
        _responded = true;
        final spec = frame.jsonBody;
        final headers = {
          for (final e in ((spec['h'] as Map<String, Object?>?) ?? const {}).entries) e.key.toLowerCase(): '${e.value}',
        };
        response.complete(http.StreamedResponse(
          _body.stream,
          (spec['s'] as num?)?.toInt() ?? 502,
          contentLength: int.tryParse(headers['content-length'] ?? ''),
          request: _request,
          headers: headers,
          reasonPhrase: spec['r'] as String?,
        ));
      case TunnelFrameType.responseBody:
        final chunk = frame.body!;
        if (_body.isClosed) return;
        _body.add(chunk);
        _unacknowledged += chunk.length;
        if (!_body.isPaused) _flushCredit();
      case TunnelFrameType.responseEnd:
        _tunnel._streams.remove(_id);
        unawaited(_body.close());
      case TunnelFrameType.error:
        _tunnel._streams.remove(_id);
        fail(TunnelException(frame.jsonBody['m'] as String? ?? 'error'));
    }
  }

  @override
  void fail(TunnelException error) {
    if (!_responded) {
      _responded = true;
      response.completeError(http.ClientException(error.message, _request.url));
    } else if (!_body.isClosed) {
      _body.addError(http.ClientException(error.message, _request.url));
      unawaited(_body.close());
    }
  }
}

class _SocketStream implements _Stream, TunnelSocket {
  _SocketStream(this._tunnel, this._channel, this._id);

  final TunnelConnection _tunnel;
  final WebSocketChannel _channel;
  final int _id;
  final opened = Completer<void>();
  final _incoming = StreamController<String>();
  bool _closed = false;

  @override
  Stream<String> get incoming => _incoming.stream;

  @override
  void send(String text) {
    if (_closed) return;
    _tunnel._write(_channel, TunnelFrame.text(TunnelFrameType.wsText, _id, text));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (_tunnel._streams.remove(_id) != null) {
      _tunnel._write(_channel, TunnelFrame.json(TunnelFrameType.wsClose, _id, {'c': 1000, 'r': ''}));
    }
    await _incoming.close();
  }

  void abort() {
    _closed = true;
    _tunnel._streams.remove(_id);
    _tunnel._write(_channel, TunnelFrame(TunnelFrameType.cancel, _id));
  }

  @override
  void onFrame(TunnelFrame frame) {
    switch (frame.type) {
      case TunnelFrameType.wsOpened:
        if (!opened.isCompleted) opened.complete();
      case TunnelFrameType.wsText:
        if (!_incoming.isClosed) _incoming.add(frame.textBody);
      case TunnelFrameType.wsClose:
        _closed = true;
        _tunnel._streams.remove(_id);
        unawaited(_incoming.close());
      case TunnelFrameType.error:
        _tunnel._streams.remove(_id);
        fail(TunnelException(jsonDecodeMessage(frame)));
    }
  }

  @override
  void fail(TunnelException error) {
    _closed = true;
    if (!opened.isCompleted) {
      opened.completeError(error);
    } else if (!_incoming.isClosed) {
      _incoming.addError(error);
      unawaited(_incoming.close());
    }
  }

  static String jsonDecodeMessage(TunnelFrame frame) => frame.jsonBody['m'] as String? ?? 'error';
}

/// One [TunnelConnection] per remote Camera (room), created on first use.
class TunnelRegistry {
  TunnelRegistry({required this.relayFor, PipeConnector? connect}) : _connect = connect;

  /// Relay base URL known for a room (stored when the Camera was paired); null if unknown.
  final Uri? Function(String roomId) relayFor;
  final PipeConnector? _connect;
  final _connections = <String, TunnelConnection>{};

  TunnelConnection forRoom(String roomId) {
    final relay = relayFor(roomId);
    if (relay == null) throw const TunnelException('relay_unknown');
    final existing = _connections[roomId];
    if (existing != null && existing.relay == relay) return existing;
    existing?.close();
    return _connections[roomId] = TunnelConnection(relay: relay, roomId: roomId, connect: _connect);
  }

  void dispose() {
    for (final c in _connections.values) {
      c.close();
    }
    _connections.clear();
  }
}

/// `http.Client` that sends requests to a remote Camera (`r<room>.remote`) through the tunnel and
/// everything else directly.
class RoutingHttpClient extends http.BaseClient {
  RoutingHttpClient(this._direct, this._tunnels);

  final http.Client _direct;
  final TunnelRegistry _tunnels;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final room = RelayApi.roomFromHost(request.url.host);
    if (room == null) return _direct.send(request);
    try {
      return _tunnels.forRoom(room).send(request);
    } on TunnelException catch (e) {
      return Future.error(http.ClientException(e.message, request.url));
    }
  }

  @override
  void close() => _direct.close();
}

/// What the ID of a Camera in the Viewer looks like for a remote one; used to build [Uri]s.
Uri remoteCameraBase(String roomId) => Uri(scheme: 'http', host: RelayApi.hostForRoom(roomId), port: defaultPort);

/// JSON helper kept here so callers need not import dart:convert for relay answers.
Object? decodeJson(String body) => jsonDecode(body);
