import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:replay_protocol/replay_protocol.dart';

import '../../core/preferences.dart';
import 'relay_client.dart';
import 'remote_link.dart';
import 'tunnel_client.dart';

/// Relay compiled into the build (`--dart-define=RELAY_URL=https://…`).
/// A previously saved per-device address is still read for backwards compatibility, but trainers
/// no longer configure infrastructure endpoints from the app UI.
const _compiledRelayUrl = String.fromEnvironment('RELAY_URL');

const _relayUrlKey = 'remote.relayUrl';
const _remoteEnabledKey = 'remote.cameraEnabled';
const _roomKey = 'remote.roomId';
const _roomSecretKey = 'remote.roomSecret';
String _viewerRelayKey(String room) => 'viewer.relay.$room';

/// The relay server this install uses, Camera and Viewer alike. Null until one is configured.
class RelayUrlNotifier extends Notifier<Uri?> {
  @override
  Uri? build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_relayUrlKey);
    return normalizeRelayUrl(saved ?? '') ?? normalizeRelayUrl(_compiledRelayUrl);
  }

  /// Kept for migration/admin tooling; there is deliberately no trainer-facing URL editor.
  /// False when [raw] is not a valid relay address.
  Future<bool> set(String raw) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (raw.trim().isEmpty) {
      await prefs.remove(_relayUrlKey);
      if (ref.mounted) state = normalizeRelayUrl(_compiledRelayUrl);
      return true;
    }
    final url = normalizeRelayUrl(raw);
    if (url == null) return false;
    await prefs.setString(_relayUrlKey, url.toString());
    if (ref.mounted) state = url;
    return true;
  }
}

final relayUrlProvider = NotifierProvider<RelayUrlNotifier, Uri?>(RelayUrlNotifier.new);

/// Whether this Camera accepts viewers from the internet. Off by default: opt-in, because the
/// traffic then goes through the relay.
class RemoteAccessEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_remoteEnabledKey) ?? false;

  Future<void> set(bool value) async {
    await ref.read(sharedPreferencesProvider).setBool(_remoteEnabledKey, value);
    if (ref.mounted) state = value;
  }
}

final remoteAccessEnabledProvider = NotifierProvider<RemoteAccessEnabledNotifier, bool>(RemoteAccessEnabledNotifier.new);

/// This Camera's room on the relay: a stable random id (goes in the QR) and the secret that proves
/// later connections to that room are from the same Camera (never leaves the device except to the relay).
final cameraRoomProvider = Provider<({String id, String secret})>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  var id = prefs.getString(_roomKey);
  var secret = prefs.getString(_roomSecretKey);
  if (id == null || secret == null || id.length != 32 || secret.length != 32) {
    final random = Random.secure();
    String hex(int bytes) => List.generate(bytes, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    id = hex(16);
    secret = hex(16);
    unawaited(prefs.setString(_roomKey, id));
    unawaited(prefs.setString(_roomSecretKey, secret));
  }
  return (id: id, secret: secret);
});

// region Viewer side

/// Relay to use for a remote Camera's room, remembered when its QR or code was used.
final tunnelRegistryProvider = Provider<TunnelRegistry>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final registry = TunnelRegistry(
    relayFor: (room) => normalizeRelayUrl(prefs.getString(_viewerRelayKey(room)) ?? '') ?? ref.read(relayUrlProvider),
  );
  ref.onDispose(registry.dispose);
  return registry;
});

Future<void> rememberRelayForRoom(Ref ref, String room, Uri relay) =>
    ref.read(sharedPreferencesProvider).setString(_viewerRelayKey(room), relay.toString());

/// STUN/TURN servers for a remote Camera's live video; empty when they cannot be fetched (the live
/// view then only works if both ends can reach each other directly).
final remoteIceServersProvider = Provider<Future<IceServers> Function(String room)>((ref) {
  return (room) async {
    final relay = ref.read(tunnelRegistryProvider).relayFor(room);
    if (relay == null) return const [];
    final client = http.Client();
    try {
      return await RelayClient(relay, client).iceServers(room);
    } catch (e) {
      debugPrint('ICE servers unavailable: $e');
      return const [];
    } finally {
      client.close();
    }
  };
});

/// Remote part of the QR just scanned, handed from the scan page to the connection setup (the scan
/// page returns only the plain Camera link).
class ScannedRemoteInfo extends Notifier<RemoteLinkInfo?> {
  @override
  RemoteLinkInfo? build() => null;

  void set(RemoteLinkInfo? info) => state = info;
}

final scannedRemoteInfoProvider = NotifierProvider<ScannedRemoteInfo, RemoteLinkInfo?>(ScannedRemoteInfo.new);

// endregion

/// Room id behind a Viewer's Camera base address, or null for a LAN Camera.
String? remoteRoomOf(Uri? base) => base == null ? null : RelayApi.roomFromHost(base.host);
