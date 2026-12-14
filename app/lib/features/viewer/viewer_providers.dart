import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:replay_protocol/replay_protocol.dart';
import 'package:uuid/uuid.dart';

import '../../core/capabilities.dart';
import '../../core/preferences.dart';
import '../library/library_providers.dart';
import '../remote/relay_client.dart';
import '../remote/remote_providers.dart';
import '../remote/routing_channel.dart';
import '../remote/tunnel_client.dart';
import '../settings/settings_providers.dart';
import 'clips/clip_store.dart';
import 'clips/clip_transfers.dart';
import 'clips/partial_download.dart';
import 'data/page_url.dart';
import 'data/session_link.dart';
import 'data/viewer_api.dart';
import 'live/live_ice.dart';
import 'live/live_signaling.dart';
import 'live/webrtc_live_peer.dart';
import 'tags/tags.dart';
import '../multitag/tagger_secret.dart';

export '../settings/settings_providers.dart' show savePresetsProvider;

// region Injection points (overridden in tests)

/// Plain HTTP for LAN Cameras; requests to a remote Camera (`r<room>.remote`) go through the relay
/// tunnel instead, so `ViewerApi` and the downloads work unchanged over the internet.
final viewerHttpClientProvider = Provider<http.Client>((ref) {
  final client = RoutingHttpClient(http.Client(), ref.watch(tunnelRegistryProvider));
  ref.onDispose(client.close);
  return client;
});

final channelConnectorProvider =
    Provider<ChannelConnector>((ref) => routingChannelConnector(connectWebSocket, ref.watch(tunnelRegistryProvider)));

final livePeerFactoryProvider = Provider<LivePeerFactory>((_) => createWebRtcLivePeer);

/// Android saves clips into the library (SPEC §5.3); web keeps the current session in memory.
final clipStoreProvider = Provider<ClipStore>(
  (ref) => ClipStore.platform(catalog: ref.watch(libraryEnabledProvider) ? LibraryCatalog(ref) : null),
);

/// Where a clip download keeps its bytes between attempts, to resume with a Range request.
final partialDownloadFactoryProvider = Provider<PartialDownload Function(String clipId)>((_) => PartialDownload.platform);

/// The page address when the Camera serves the bundle (its origin is the Camera); null otherwise.
final pageUriProvider = Provider<Uri?>((ref) => kIsWeb && ref.watch(capabilitiesProvider).originIsCamera ? Uri.base : null);

// endregion

/// Stable id of this Viewer install (D9): the Camera sends a clip only to the viewer that asked.
final viewerIdProvider = Provider<String>((ref) {
  const key = 'viewer.id';
  final prefs = ref.watch(sharedPreferencesProvider);
  final saved = prefs.getString(key);
  if (saved != null) return saved;
  final id = const Uuid().v4();
  unawaited(prefs.setString(key, id));
  return id;
});

// region Connection setup

enum PairError { invalidAddress, wrongCode, tooManyAttempts, unreachable, sessionExpired, relayMissing, cameraNotFound }

@immutable
class ViewerSetup {
  const ViewerSetup({this.base, this.token, this.addressFixed = false, this.busy = false, this.error});

  /// `http://host:port` of the Camera; null until known.
  final Uri? base;
  final String? token;

  /// Web: the address is the page origin and cannot be changed.
  final bool addressFixed;
  final bool busy;
  final PairError? error;

  bool get paired => base != null && token != null;

  ViewerSetup copyWith({Uri? Function()? base, String? Function()? token, bool? busy, PairError? Function()? error}) =>
      ViewerSetup(
        base: base == null ? this.base : base(),
        token: token == null ? this.token : token(),
        addressFixed: addressFixed,
        busy: busy ?? this.busy,
        error: error == null ? this.error : error(),
      );
}

/// Which Camera to talk to and its token. Tokens are kept per Camera (D19).
class ViewerSetupNotifier extends Notifier<ViewerSetup> {
  static const _lastCameraKey = 'viewer.lastCamera';
  static String _tokenKey(Uri base) => 'viewer.token.${cameraKey(base)}';

  @override
  ViewerSetup build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final page = ref.watch(pageUriProvider);
    if (page != null) {
      // Normally the Camera serves the page, so its origin is the Camera.
      final link = parseCameraLink(page);
      if (link == null) return const ViewerSetup(addressFixed: true);
      final base = link.base;
      // The Camera's QR opens `http://ip:port/?k=<token>`: take the token and hide it.
      if (link.token case final fromQr?) {
        unawaited(prefs.setString(_tokenKey(base), fromQr));
        stripTokenFromPageUrl();
        return ViewerSetup(base: base, token: fromQr, addressFixed: true);
      }
      return ViewerSetup(base: base, token: prefs.getString(_tokenKey(base)), addressFixed: true);
    }
    final saved = prefs.getString(_lastCameraKey);
    final base = saved == null ? null : normalizeCameraAddress(saved);
    return ViewerSetup(base: base, token: base == null ? null : prefs.getString(_tokenKey(base)));
  }

  /// Android (no NSD yet): the typed Camera address.
  Future<bool> setAddress(String raw) async {
    final base = normalizeCameraAddress(raw);
    if (base == null) {
      state = state.copyWith(error: () => PairError.invalidAddress);
      return false;
    }
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_lastCameraKey, cameraKey(base));
    state = state.copyWith(base: () => base, token: () => prefs.getString(_tokenKey(base)), error: () => null);
    return true;
  }

  /// Android: the Camera's QR, read by the in-app scanner. With its token the Viewer is paired
  /// at once; without one it goes on to the code. A stale token is caught by the session link,
  /// which falls back to the code (see [forgetToken]).
  ///
  /// A QR from a Camera with remote access also carries its relay room: if the Camera answers on
  /// the local network that address is used (fast, no relay); otherwise the Viewer goes through the
  /// relay, so the same QR works from mobile data or another Wi-Fi.
  Future<void> connectTo(CameraLink link) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final remote = ref.read(scannedRemoteInfoProvider);
    final taggerSecret = ref.read(scannedTaggerSecretProvider);
    ref.read(scannedTaggerSecretProvider.notifier).set(null);
    ref.read(scannedRemoteInfoProvider.notifier).set(null);
    var base = link.base;
    if (remote != null) {
      await rememberRelayForRoom(ref, remote.room, remote.relay);
      final remoteBase = remoteCameraBase(remote.room);
      // Token valid on both routes: the QR is the same Camera run either way.
      if (link.token case final token?) await prefs.setString(_tokenKey(remoteBase), token);
      // A browser on HTTPS cannot reach a LAN address: the Web App goes straight to the relay.
      if (ref.read(capabilitiesProvider).connectsByRelayOnly || !await _answersLocally(link.base)) base = remoteBase;
    }
    await prefs.setString(_lastCameraKey, cameraKey(base));
    if (taggerSecret != null) {
      // The same Camera run is reachable by both routes, so both keep the secret.
      for (final b in {base, link.base, if (remote != null) remoteCameraBase(remote.room)}) {
        await prefs.setString(taggerSecretPrefsKey(b), taggerSecret);
      }
    }
    if (link.token case final token?) await prefs.setString(_tokenKey(base), token);
    if (!ref.mounted) return;
    state = state.copyWith(
      base: () => base,
      token: () => link.token ?? prefs.getString(_tokenKey(base)),
      error: () => null,
    );
  }

  /// Whether a Camera answers at [base] on the local network within a couple of seconds. Any HTTP
  /// answer counts (the token is not needed to know it is there).
  Future<bool> _answersLocally(Uri base) async {
    try {
      await ref.read(viewerHttpClientProvider).get(base.replace(path: Api.info)).timeout(const Duration(seconds: 2));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Connect over the internet with only the 6-digit code: the relay says which Camera shows it,
  /// then the usual pairing runs through the tunnel. Needs a relay address (Settings or QR).
  Future<bool> pairRemote(String code) async {
    if (state.busy) return false;
    final relay = ref.read(relayUrlProvider);
    if (relay == null) {
      state = state.copyWith(error: () => PairError.relayMissing);
      return false;
    }
    state = state.copyWith(busy: true, error: () => null);
    PairError? error;
    final client = ref.read(viewerHttpClientProvider);
    try {
      final rooms = await RelayClient(relay, client).resolve(code);
      if (rooms.isEmpty) {
        error = PairError.cameraNotFound;
      } else {
        for (final room in rooms) {
          await rememberRelayForRoom(ref, room, relay);
          final base = remoteCameraBase(room);
          try {
            final token = await ViewerApi(client: client, base: base).pair(code.trim()).timeout(const Duration(seconds: 20));
            final prefs = ref.read(sharedPreferencesProvider);
            await prefs.setString(_lastCameraKey, cameraKey(base));
            await prefs.setString(_tokenKey(base), token);
            if (!ref.mounted) return false;
            state = state.copyWith(base: () => base, token: () => token, busy: false, error: () => null);
            return true;
          } on UnauthorizedException {
            error = PairError.wrongCode;
          } on ApiException catch (e) {
            error = e.statusCode == 429 ? PairError.tooManyAttempts : PairError.wrongCode;
          }
        }
      }
    } on RelayException catch (e) {
      error = e.code == 'rate_limited' ? PairError.tooManyAttempts : PairError.unreachable;
    } catch (_) {
      error = PairError.unreachable;
    }
    if (ref.mounted) state = state.copyWith(busy: false, error: () => error);
    return false;
  }

  /// Exchanges the 6-digit code for the token (POST /pair).
  Future<bool> pair(String code) async {
    final base = state.base;
    if (base == null || state.busy) return false;
    state = state.copyWith(busy: true, error: () => null);
    PairError? error;
    try {
      final token = await ViewerApi(client: ref.read(viewerHttpClientProvider), base: base).pair(code.trim());
      if (!ref.mounted) return false;
      await ref.read(sharedPreferencesProvider).setString(_tokenKey(base), token);
      if (!ref.mounted) return false;
      state = state.copyWith(token: () => token, busy: false);
      return true;
    } on UnauthorizedException {
      error = PairError.wrongCode;
    } on ApiException catch (e) {
      error = e.statusCode == 429 ? PairError.tooManyAttempts : PairError.wrongCode;
    } catch (_) {
      error = PairError.unreachable;
    }
    if (ref.mounted) state = state.copyWith(busy: false, error: () => error);
    return false;
  }

  /// The Camera rejected the token (it restarted or regenerated it): ask for a new code.
  Future<void> forgetToken({bool expired = false}) async {
    final base = state.base;
    if (base != null) await ref.read(sharedPreferencesProvider).remove(_tokenKey(base));
    if (!ref.mounted) return;
    state = state.copyWith(token: () => null, error: () => expired ? PairError.sessionExpired : null);
  }

  /// Android: go back to the address field.
  Future<void> changeCamera() async {
    if (state.addressFixed) return;
    await ref.read(sharedPreferencesProvider).remove(_lastCameraKey);
    if (!ref.mounted) return;
    state = state.copyWith(base: () => null, token: () => null, error: () => null);
  }
}

final viewerSetupProvider = NotifierProvider.autoDispose<ViewerSetupNotifier, ViewerSetup>(ViewerSetupNotifier.new);

/// REST client for the paired Camera; null until paired.
final viewerApiProvider = Provider.autoDispose<ViewerApi?>((ref) {
  final (base, token) = ref.watch(viewerSetupProvider.select((s) => (s.base, s.token)));
  if (base == null || token == null) return null;
  return ViewerApi(client: ref.watch(viewerHttpClientProvider), base: base, token: token);
});

// endregion

// region Session

/// The WebSocket session with the paired Camera; null until paired.
final sessionLinkProvider = Provider.autoDispose<SessionLink?>((ref) {
  final api = ref.watch(viewerApiProvider);
  if (api == null) return null;
  final link = SessionLink(api: api, viewerId: ref.watch(viewerIdProvider), connect: ref.watch(channelConnectorProvider));
  ref.onDispose(link.dispose);
  link.start();
  return link;
});

class LinkStateNotifier extends Notifier<LinkState?> {
  @override
  LinkState? build() {
    final link = ref.watch(sessionLinkProvider);
    if (link == null) return null;
    final sub = link.states.listen((s) {
      state = s;
      if (s.phase == LinkPhase.unauthorized) unawaited(ref.read(viewerSetupProvider.notifier).forgetToken(expired: true));
    });
    ref.onDispose(sub.cancel);
    return link.state;
  }
}

final linkStateProvider = NotifierProvider.autoDispose<LinkStateNotifier, LinkState?>(LinkStateNotifier.new);

// endregion

// region Full-session recording

/// The Camera's full-session recording (SPEC §3.8); null when this Camera does not offer it.
/// Kept while reconnecting, like the rest of the status, so the controls do not flicker.
final sessionRecordingProvider = Provider.autoDispose<SessionRecording?>(
    (ref) => ref.watch(linkStateProvider.select((s) => s?.status?.sessionRecording)));

/// Something to tell the coach about the recording: it ended, or a command was refused.
@immutable
sealed class RecordingNotice {
  const RecordingNotice();
}

final class RecordingEnded extends RecordingNotice {
  const RecordingEnded(this.finished);

  final RecordingFinished finished;
}

final class RecordingRefused extends RecordingNotice {
  const RecordingRefused(this.code, this.message);

  /// `no_space` or `rec_failed`.
  final String code;
  final String? message;
}

/// Sends Record / Pause / Finish to the Camera and keeps the last [RecordingNotice]. The recording
/// state itself comes back in the status ([sessionRecordingProvider]).
class ViewerRecordingNotifier extends Notifier<RecordingNotice?> {
  @override
  RecordingNotice? build() {
    StreamSubscription<WsMessage>? sub;
    ref.listen(sessionLinkProvider, (_, link) {
      unawaited(sub?.cancel());
      sub = link?.messages.listen((m) {
        switch (m) {
          case RecordingFinished():
            state = RecordingEnded(m);
          case ErrorMessage(:final code, :final message) when code == 'no_space' || code == 'rec_failed':
            state = RecordingRefused(code, message);
          default:
        }
      });
    }, fireImmediately: true);
    ref.onDispose(() => sub?.cancel());
    return null;
  }

  /// Starts, or resumes when paused; [includeSeconds] > 0 keeps that much from before the press.
  /// False when not connected.
  bool record({int includeSeconds = 0}) => _send(RecStart(includeSeconds: includeSeconds));

  bool pause() => _send(const RecPause());

  bool finish() => _send(const RecStop());

  bool _send(WsMessage m) => ref.read(sessionLinkProvider)?.send(m) ?? false;
}

final viewerRecordingProvider =
    NotifierProvider.autoDispose<ViewerRecordingNotifier, RecordingNotice?>(ViewerRecordingNotifier.new);

// endregion

// region Live view

enum LivePhase {
  /// Not connected to the Camera.
  waiting,

  /// LiveStart sent; offer/answer/ICE in progress.
  negotiating,
  playing,

  /// Lost; a restart is scheduled.
  interrupted,
}

@immutable
class LiveViewState {
  const LiveViewState({required this.phase, this.peer});

  final LivePhase phase;
  final LivePeer? peer;
}

/// Receive-only live view (SPEC §4.2): LiveStart → RtcOffer → RtcAnswer, trickle ICE both ways,
/// and a restart whenever the call fails or stalls.
class LiveViewNotifier extends Notifier<LiveViewState> {
  static const negotiationTimeout = Duration(seconds: 12);
  static const disconnectGrace = Duration(seconds: 4);
  static const restartDelay = Duration(seconds: 2);

  SessionLink? _link;
  late LiveSignaling _signaling;
  LivePeer? _peer;
  Timer? _timer;
  int _generation = 0;
  LinkPhase? _linkPhase;

  @override
  LiveViewState build() {
    final link = ref.watch(sessionLinkProvider);
    _link = link;
    _signaling = LiveSignaling(send: (m) => _link?.send(m));
    _linkPhase = null;
    ref.onDispose(() {
      _generation++;
      _timer?.cancel();
      _signaling.detach();
      final peer = _peer;
      _peer = null;
      unawaited(peer?.dispose());
    });
    if (link == null) return const LiveViewState(phase: LivePhase.waiting);
    final msgSub = link.messages.listen(_onMessage);
    final stateSub = link.states.listen((s) => _onLinkPhase(s.phase));
    ref.onDispose(msgSub.cancel);
    ref.onDispose(stateSub.cancel);
    if (link.isConnected) scheduleMicrotask(() => _onLinkPhase(LinkPhase.connected));
    return const LiveViewState(phase: LivePhase.waiting);
  }

  /// Tears down the call and negotiates a new one.
  void restart() {
    if (_link?.isConnected ?? false) unawaited(_start());
  }

  void _onLinkPhase(LinkPhase phase) {
    if (!ref.mounted || phase == _linkPhase) return;
    _linkPhase = phase;
    if (phase == LinkPhase.connected) {
      unawaited(_start());
    } else {
      _generation++;
      _timer?.cancel();
      unawaited(_stopPeer());
      state = const LiveViewState(phase: LivePhase.waiting);
    }
  }

  Future<void> _start() async {
    final gen = ++_generation;
    _timer?.cancel();
    final hadPeer = _peer != null;
    await _stopPeer();
    if (hadPeer) _link?.send(const LiveStop());
    if (!ref.mounted || gen != _generation) return;
    state = const LiveViewState(phase: LivePhase.negotiating);
    // A remote Camera needs STUN/TURN to be reached through NAT/CG-NAT; a LAN one needs none.
    final room = remoteRoomOf(ref.read(viewerSetupProvider).base);
    LiveIce.servers = room == null ? const [] : await ref.read(remoteIceServersProvider)(room);
    if (!ref.mounted || gen != _generation) return;
    final LivePeer peer;
    try {
      peer = await ref.read(livePeerFactoryProvider)(
        onLocalCandidate: (c) {
          if (gen == _generation) _signaling.onLocalCandidate(c);
        },
        onState: (s) {
          if (gen == _generation) _onPeerState(s);
        },
      );
    } catch (_) {
      _scheduleRestart(gen);
      return;
    }
    if (!ref.mounted || gen != _generation) {
      await peer.dispose();
      return;
    }
    _peer = peer;
    _signaling.attach(peer);
    state = LiveViewState(phase: LivePhase.negotiating, peer: peer);
    _link?.send(const LiveStart());
    _timer = Timer(negotiationTimeout, () => _scheduleRestart(gen));
  }

  Future<void> _stopPeer() async {
    _signaling.detach();
    final peer = _peer;
    _peer = null;
    await peer?.dispose();
  }

  void _onMessage(WsMessage msg) {
    if (!ref.mounted) return;
    final gen = _generation;
    Future<void> guarded(Future<void> Function() f) async {
      try {
        await f();
      } catch (_) {
        _scheduleRestart(gen);
      }
    }

    switch (msg) {
      case RtcOffer(:final sdp):
        if (_peer != null) unawaited(guarded(() => _signaling.onOffer(sdp)));
      case RtcIce():
        unawaited(guarded(() => _signaling.onRemoteCandidate(msg)));
      // A Welcome on a live link means the Camera restarted capture (e.g. new resolution) and
      // dropped every call: negotiate again now instead of waiting for ours to time out.
      case Welcome() when _linkPhase == LinkPhase.connected && _peer != null:
        restart();
      case ErrorMessage(code: 'live_failed'):
        _scheduleRestart(gen);
      default:
    }
  }

  void _onPeerState(LivePeerState s) {
    if (!ref.mounted) return;
    final gen = _generation;
    switch (s) {
      case LivePeerState.connected:
        _timer?.cancel();
        state = LiveViewState(phase: LivePhase.playing, peer: _peer);
      case LivePeerState.connecting:
        break;
      case LivePeerState.disconnected:
        // Often recovers by itself; restart only if it does not.
        state = LiveViewState(phase: LivePhase.interrupted, peer: _peer);
        _timer?.cancel();
        _timer = Timer(disconnectGrace, () => _scheduleRestart(gen));
      case LivePeerState.failed:
      case LivePeerState.closed:
        _scheduleRestart(gen);
    }
  }

  void _scheduleRestart(int gen) {
    if (!ref.mounted || gen != _generation) return;
    _timer?.cancel();
    state = LiveViewState(phase: LivePhase.interrupted, peer: _peer);
    _timer = Timer(restartDelay, () {
      if (ref.mounted && gen == _generation) restart();
    });
  }
}

final liveViewProvider = NotifierProvider.autoDispose<LiveViewNotifier, LiveViewState>(LiveViewNotifier.new);

// endregion

// region Clips

/// Clips saved in this session, newest first. Survives reconnects; lost when the page closes (D15).
class ViewerClipsNotifier extends Notifier<List<SessionClip>> {
  ClipTransfers? _transfers;

  @override
  List<SessionClip> build() {
    final transfers = ClipTransfers(
      store: ref.watch(clipStoreProvider),
      newPartial: ref.watch(partialDownloadFactoryProvider),
      viewerId: ref.watch(viewerIdProvider),
      presets: ref.read(savePresetsProvider),
      onChanged: (clips) {
        if (ref.mounted) state = clips;
      },
    );
    _transfers = transfers;
    final deleteStored = _deleteStored = ref.watch(clipDeleterProvider);
    _pendingDeletes.clear();
    final pendingStored = _pendingStored..clear();
    // Leaving the screen while an undo is still offered: the deletion stands.
    ref.onDispose(() async {
      for (final requestId in _pendingDeletes.toList()) {
        final clipId = (await transfers.forget(requestId))?.clipId;
        if (clipId != null) await deleteStored(clipId);
      }
      _pendingDeletes.clear();
      final earlier = pendingStored.values.toList();
      pendingStored.clear();
      for (final clipId in earlier) {
        await deleteStored(clipId);
      }
      await transfers.dispose();
    });
    // Not watched: a change in Settings must not rebuild this and drop the session's clips.
    ref.listen(savePresetsProvider, (_, presets) => transfers.presets = presets);
    ref.listen(viewerApiProvider, (_, api) => transfers.api = api, fireImmediately: true);
    StreamSubscription<WsMessage>? sub;
    ref.listen(sessionLinkProvider, (_, link) {
      unawaited(sub?.cancel());
      sub = link?.messages.listen((m) {
        switch (m) {
          case ClipChanged(:final clip):
            transfers.onClipChanged(clip);
          case Welcome():
            unawaited(transfers.recover());
          default:
        }
      });
    }, fireImmediately: true);
    ref.onDispose(() => sub?.cancel());
    return const [];
  }

  /// Never waits for earlier saves or downloads. Returns the requestId of the new clip, or null when
  /// not paired.
  String? save({int? seconds, int? postSeconds}) {
    final transfers = _transfers;
    if (transfers?.api == null) return null;
    final requestId = const Uuid().v4();
    unawaited(transfers!.save(seconds: seconds, postSeconds: postSeconds, requestId: requestId));
    return requestId;
  }

  void retry(String requestId) => _transfers?.retry(requestId);

  /// Takes a finished clip off the list; [undoDelete] brings it back until [commitDelete]. False
  /// for a clip still in progress. Also works for an earlier clip of a resumed session, which
  /// only the library holds ([activeSessionStoredClipsProvider]).
  bool delete(String requestId) {
    final inMemory = state.where((c) => c.requestId == requestId).firstOrNull;
    if (_transfers?.hide(requestId) ?? false) {
      _pendingDeletes.add(requestId);
      // Its library row must not show in its place while the undo is offered.
      ref.read(pendingClipDeletesProvider.notifier).add(requestId, inMemory?.clipId);
      return true;
    }
    if (inMemory != null) return false;
    final earlier = ref.read(activeSessionStoredClipsProvider).value?.where((c) => c.requestId == requestId).firstOrNull;
    final clipId = earlier?.clipId;
    if (clipId == null) return false;
    _pendingStored[requestId] = clipId;
    ref.read(pendingClipDeletesProvider.notifier).add(requestId, clipId);
    return true;
  }

  void undoDelete(String requestId) {
    final clipId = _pendingStored.remove(requestId);
    if (clipId == null) {
      _pendingDeletes.remove(requestId);
      _transfers?.unhide(requestId);
    }
    ref.read(pendingClipDeletesProvider.notifier).remove(requestId);
  }

  /// Deletes the clip for good: its bytes, its library entry and file (Android), and its tag.
  /// It stays in [pendingClipDeletesProvider], so the library row cannot show again before the
  /// library notices it is gone.
  Future<void> commitDelete(String requestId) async {
    if (_pendingStored.remove(requestId) case final clipId?) {
      await _deleteStored(clipId);
    } else {
      if (!_pendingDeletes.remove(requestId)) return;
      final clip = await _transfers?.forget(requestId);
      final clipId = clip?.clipId;
      if (clip?.stored != null && clipId != null) await _deleteStored(clipId);
    }
    if (!ref.mounted) return;
    ref.read(clipTagsProvider.notifier).set(requestId, null);
  }

  late Future<void> Function(String clipId) _deleteStored;

  /// Deleted on screen but not yet for good (the undo is still offered).
  final _pendingDeletes = <String>{};

  /// The same for earlier clips of the session, which only the library holds: clip id by request.
  final _pendingStored = <String, String>{};
}

/// Request and clip ids of clips taken off the live list (undo offered, or deleted for good):
/// their library rows must not show in the merged list ([liveClipsProvider]).
class PendingClipDeletesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(String requestId, String? clipId) {
    _clipIds[requestId] = clipId;
    state = {...state, requestId, ?clipId};
  }

  /// Undo: the request and the clip id it was added with.
  void remove(String requestId) {
    final clipId = _clipIds.remove(requestId);
    state = {
      for (final k in state)
        if (k != requestId && k != clipId) k,
    };
  }

  final _clipIds = <String, String?>{};
}

final pendingClipDeletesProvider =
    NotifierProvider.autoDispose<PendingClipDeletesNotifier, Set<String>>(PendingClipDeletesNotifier.new);

/// Deletes a stored clip for good: the Android library row and file. Web keeps clips in memory
/// only, so releasing them is enough.
final clipDeleterProvider = Provider<Future<void> Function(String clipId)>((ref) {
  if (!ref.watch(libraryEnabledProvider)) return (_) async {};
  return (clipId) => deleteLibraryClips(ref.read, [clipId]);
});

final viewerClipsProvider = NotifierProvider.autoDispose<ViewerClipsNotifier, List<SessionClip>>(ViewerClipsNotifier.new);

/// Thumbnail of a stored clip, grabbed once per clip (web); null where unsupported.
/// Kept while a tile shows it and a few minutes after, so scrolling back doesn't decode the clip
/// again, but released clips don't pin their thumbnails for the whole session.
final clipThumbnailProvider = FutureProvider.autoDispose.family<Uint8List?, StoredClip>((ref, clip) {
  final link = ref.keepAlive();
  Timer? release;
  ref.onCancel(() => release = Timer(const Duration(minutes: 5), link.close));
  ref.onResume(() => release?.cancel());
  ref.onDispose(() => release?.cancel());
  return clip.thumbnail();
});

// endregion
