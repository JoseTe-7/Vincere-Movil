import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:replay_protocol/replay_protocol.dart';

import '../../core/preferences.dart';
import '../camera/camera_session.dart';
import '../camera/capture_layer.dart';
import '../discovery/discovered_camera.dart';
import '../discovery/nsd.dart';
import '../multitag/multitag_host_providers.dart';
import '../multitag/tagger_ports.dart' show taggerSecretParam;
import '../remote/native_ice.dart';
import '../remote/relay_client.dart';
import '../remote/relay_status.dart';
import '../remote/remote_providers.dart';
import 'api_server.dart';
import 'pairing.dart';

/// What the Camera screen shows about the server and pairing.
@immutable
class CameraServerState {
  const CameraServerState({
    required this.code,
    required this.token,
    this.running = false,
    this.port = defaultPort,
    this.address,
    this.viewers = 0,
    this.error,
    this.relayStatus = RelayStatus.off,
    this.remoteViewers = 0,
    this.relayRoom,
    this.relayUrl,
    this.taggerSecret,
  });

  /// The 6-digit pairing code.
  final String code;
  final String token;
  final bool running;
  final int port;

  /// Wi-Fi or hotspot IPv4; null when no network is up.
  final String? address;
  final int viewers;

  /// Why the server could not start (e.g. the port is taken).
  final String? error;

  /// Remote access (internet): state of the relay connection, viewers that come through it, and
  /// the room/relay that go in the QR. [relayRoom] is null while remote access is off.
  final RelayStatus relayStatus;
  final int remoteViewers;
  final String? relayRoom;
  final Uri? relayUrl;

  /// Secret of the multi-tagger mode, only in the QR (never sent to the relay). Null when off.
  final String? taggerSecret;

  /// What the QR encodes: opens the web viewer already paired. With remote access on it also
  /// carries the relay room and server, so the Viewer can fall back to the internet when the
  /// Camera is not on its network. When there is no local address (mobile data only) the QR is
  /// still useful for a remote Viewer, so it falls back to a placeholder host.
  String? get url => urlFor(tagger: true);

  /// The same link with or without the multi-tagger secret: [tagger] false is a viewer-only
  /// invitation (it can watch and save clips, but cannot join the tagging team).
  String? urlFor({required bool tagger}) {
    final remote = relayRoom != null && relayUrl != null
        ? '&r=$relayRoom&s=${Uri.encodeQueryComponent(relayUrl.toString())}'
        : '';
    final host = address ?? (remote.isEmpty ? null : '192.0.2.1');
    if (host == null) return null;
    final secret = tagger ? taggerSecret : null;
    final team = secret == null ? '' : '&$taggerSecretParam=$secret';
    return 'http://$host:$port/?${Api.tokenParam}=$token$remote$team';
  }

  CameraServerState copyWith({
    bool? running,
    int? port,
    String? Function()? address,
    int? viewers,
    String? Function()? error,
    RelayStatus? relayStatus,
    int? remoteViewers,
    String? Function()? relayRoom,
    Uri? Function()? relayUrl,
  }) =>
      CameraServerState(
        code: code,
        taggerSecret: taggerSecret,
        token: token,
        running: running ?? this.running,
        port: port ?? this.port,
        address: address == null ? this.address : address(),
        viewers: viewers ?? this.viewers,
        error: error == null ? this.error : error(),
        relayStatus: relayStatus ?? this.relayStatus,
        remoteViewers: remoteViewers ?? this.remoteViewers,
        relayRoom: relayRoom == null ? this.relayRoom : relayRoom(),
        relayUrl: relayUrl == null ? this.relayUrl : relayUrl(),
      );
}

/// Runs the API server for the Camera role: starts once capture first runs and stays up across
/// profile restarts, so viewers keep their token; stops when the Camera screen goes away.
/// While it runs on a network it is announced over NSD (SPEC §4), so native Viewers list it.
class CameraServerNotifier extends Notifier<CameraServerState> {
  static const _addressRefresh = Duration(seconds: 5);

  ApiServer? _server;
  bool _starting = false;
  String? _profileId;
  String _deviceName = 'VincereHandball';
  StreamSubscription<int>? _viewerSub;
  Timer? _addressTimer;
  NsdAnnouncement? _announcement;
  RelayHandle? _relay;
  StreamSubscription<RelayStatus>? _relaySub;
  Timer? _relayPoll;
  Timer? _iceRefresh;
  PairingSecrets? _secrets;

  /// NSD calls run one after another, so a quick address change can't leave two announcements.
  Future<void> _nsd = Future.value();

  @override
  CameraServerState build() {
    final secrets = _secrets = PairingSecrets.generate();
    final host = ref.watch(taggerHostProvider);
    // Remote access is switched on/off (or the relay address changes) while the server runs.
    ref.listen(remoteAccessEnabledProvider, (_, _) => unawaited(_syncRelay()));
    ref.listen(relayUrlProvider, (_, _) => unawaited(_syncRelay()));
    ref.listen(cameraSessionProvider, (previous, session) {
      _profileId = session.phase == CameraPhase.running ? session.profileId : null;
      if (session.phase != CameraPhase.running) return;
      unawaited(_start(secrets));
      // A new capture session while the server runs (profile change, retry): live calls restart.
      final restarted = previous?.session != null && !identical(previous!.session, session.session);
      final wasStopped = previous != null && previous.phase != CameraPhase.running;
      if (restarted || wasStopped) _server?.captureRestarted();
    }, fireImmediately: true);
    ref.onDispose(() {
      _addressTimer?.cancel();
      _relayPoll?.cancel();
      _iceRefresh?.cancel();
      unawaited(NativeIce.set(const []));
      unawaited(_relaySub?.cancel());
      final relay = _relay;
      _relay = null;
      if (relay != null) unawaited(relay.stop().catchError((Object _) {}));
      _nsd = _nsd.then((_) => _stopAnnouncing());
      unawaited(_viewerSub?.cancel());
      final server = _server;
      _server = null;
      if (server != null) unawaited(server.close().catchError((Object _) {}));
    });
    return CameraServerState(code: secrets.code, token: secrets.token, taggerSecret: host.secret);
  }

  Future<void> _start(PairingSecrets secrets) async {
    if (_server != null || _starting) return;
    _starting = true;
    final platform = ref.read(serverPlatformProvider);
    final cameraId = ref.read(cameraIdProvider);
    ApiServer? server;
    try {
      _deviceName = await platform.deviceName().catchError((Object _) => _deviceName);
      if (!ref.mounted) return;
      server = await platform.createServer(ApiServerConfig(
        capture: ref.read(captureLayerProvider),
        taggerHub: ref.read(taggerHostProvider).hub,
        secrets: secrets,
        cameraInfo: () => CameraInfo(
          protocolVersion: protocolVersion,
          cameraId: cameraId,
          name: _deviceName,
          profileId: _profileId,
        ),
      ));
      if (!ref.mounted) return;
      _viewerSub = server.viewerCountChanges.listen((n) {
        if (ref.mounted) state = state.copyWith(viewers: n);
      });
      final announce = platform.announce;
      final port = await server.start();
      if (!ref.mounted) {
        await server.close();
        return;
      }
      _server = server;
      state = state.copyWith(running: true, port: port, error: () => null);
      final advert = (name: _deviceName, port: port, txt: cameraTxt(cameraId: cameraId, name: _deviceName));
      await _refreshAddress(onChange: () => _announce(announce, advert));
      _addressTimer = Timer.periodic(_addressRefresh, (_) => _refreshAddress(onChange: () => _announce(announce, advert)));
      await _syncRelay();
    } catch (e) {
      if (server != null && _server != server) unawaited(server.close().catchError((Object _) {}));
      if (ref.mounted) state = state.copyWith(running: false, error: () => '$e');
    } finally {
      _starting = false;
    }
  }

  /// Starts, restarts or stops the relay agent to match the "remote access" setting and the relay
  /// address. Needs the server to be running (the agent replays viewers' requests against it).
  Future<void> _syncRelay() async {
    if (!ref.mounted || _server == null) return;
    final secrets = _secrets;
    final startRelay = ref.read(serverPlatformProvider).startRelay;
    final relayUrl = ref.read(relayUrlProvider);
    final wanted = ref.read(remoteAccessEnabledProvider) && relayUrl != null && startRelay != null && secrets != null;
    final room = ref.read(cameraRoomProvider);
    if (!wanted) {
      await _stopRelay();
      return;
    }
    if (_relay != null && state.relayUrl == relayUrl) return;
    await _stopRelay();
    final handle = startRelay(RelayConfig(
      relay: relayUrl,
      roomId: room.id,
      roomSecret: room.secret,
      codeHash: relayCodeHash(secrets.code),
      localPort: state.port,
    ));
    _relay = handle;
    state = state.copyWith(relayStatus: handle.status, relayRoom: () => room.id, relayUrl: () => relayUrl);
    _relaySub = handle.statusChanges.listen((s) {
      if (!ref.mounted) return;
      state = state.copyWith(relayStatus: s);
      // Online (first time or after a drop): get fresh STUN/TURN servers for the live view.
      if (s == RelayStatus.online) unawaited(_refreshIce(relayUrl, room.id));
    });
    // TURN credentials are short-lived; refresh well within their lifetime.
    _iceRefresh = Timer.periodic(const Duration(minutes: 10), (_) {
      if (state.relayStatus == RelayStatus.online) unawaited(_refreshIce(relayUrl, room.id));
    });
    // The agent counts remote viewers as they come and go; poll it with the other 5 s timers.
    _relayPoll = Timer.periodic(const Duration(seconds: 2), (_) {
      final n = _relay?.viewerCount ?? 0;
      if (ref.mounted && n != state.remoteViewers) state = state.copyWith(remoteViewers: n);
    });
  }

  Future<void> _refreshIce(Uri relayUrl, String roomId) async {
    final client = http.Client();
    try {
      await NativeIce.set(await RelayClient(relayUrl, client).iceServers(roomId));
    } catch (e) {
      debugPrint('ICE servers unavailable: $e');
    } finally {
      client.close();
    }
  }

  Future<void> _stopRelay() async {
    _relayPoll?.cancel();
    _relayPoll = null;
    _iceRefresh?.cancel();
    _iceRefresh = null;
    unawaited(NativeIce.set(const []));
    await _relaySub?.cancel();
    _relaySub = null;
    final relay = _relay;
    _relay = null;
    await relay?.stop().catchError((Object _) {});
    if (ref.mounted) {
      state = state.copyWith(
        relayStatus: RelayStatus.off,
        remoteViewers: 0,
        relayRoom: () => null,
        relayUrl: () => null,
      );
    }
  }

  /// The network changed: reconnect the relay now instead of waiting for its backoff.
  void retryRelay() => _relay?.retryNow();

  /// The hotspot or Wi-Fi may come up after the Camera screen, so keep looking.
  Future<void> _refreshAddress({required void Function() onChange}) async {
    final address = await ref.read(serverPlatformProvider).localAddress().catchError((Object _) => null);
    if (!ref.mounted || address == state.address) return;
    state = state.copyWith(address: () => address);
    if (address != null) _relay?.retryNow();
    onChange();
  }

  /// (Re)announces on the current network, or stops when there is none. Re-announcing on every
  /// address change makes the OS publish on the new interface (e.g. the hotspot came up).
  void _announce(Future<NsdAnnouncement?> Function(NsdAdvert) announce, NsdAdvert advert) {
    _nsd = _nsd.then((_) async {
      await _stopAnnouncing();
      if (!ref.mounted || state.address == null) return;
      try {
        final announcement = await announce(advert);
        if (ref.mounted) {
          _announcement = announcement;
        } else {
          await announcement?.stop();
        }
      } catch (e) {
        // Viewers can still use the QR or the address; don't fail the server for it.
        debugPrint('NSD announce failed: $e');
      }
    });
  }

  Future<void> _stopAnnouncing() async {
    final announcement = _announcement;
    _announcement = null;
    await announcement?.stop().catchError((Object _) {});
  }
}

final cameraServerProvider =
    NotifierProvider.autoDispose<CameraServerNotifier, CameraServerState>(CameraServerNotifier.new);

/// Stable id of this Camera install, persisted on first use (`/info`, NSD TXT).
final cameraIdProvider = Provider<String>((ref) {
  const key = 'cameraId';
  final prefs = ref.watch(sharedPreferencesProvider);
  final existing = prefs.getString(key);
  if (existing != null && existing.isNotEmpty) return existing;
  final random = Random.secure();
  final id = List.generate(8, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  unawaited(prefs.setString(key, id));
  return id;
});
