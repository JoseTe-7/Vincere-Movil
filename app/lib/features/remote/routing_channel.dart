import 'package:replay_protocol/replay_protocol.dart';

import '../viewer/data/session_link.dart';
import 'tunnel_client.dart';

/// [ChannelConnector] that opens sockets to a remote Camera (`r<room>.remote`) through the relay
/// tunnel and every other address directly.
ChannelConnector routingChannelConnector(ChannelConnector direct, TunnelRegistry tunnels) => (Uri uri) async {
      final room = RelayApi.roomFromHost(uri.host);
      if (room == null) return direct(uri);
      final socket = await tunnels.forRoom(room).openSocket(uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path);
      return _TunnelSessionChannel(socket);
    };

class _TunnelSessionChannel implements SessionChannel {
  _TunnelSessionChannel(this._socket);

  final TunnelSocket _socket;

  @override
  Stream<String> get incoming => _socket.incoming;

  @override
  void send(String text) => _socket.send(text);

  @override
  Future<void> close() => _socket.close();
}
