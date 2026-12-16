import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:replay_protocol/replay_protocol.dart';

import 'tagger_ports.dart';

enum TaggerPhase {
  /// Not connected to the host; tagging goes on locally and events queue up.
  offline,
  joining,
  joined,

  /// The host refused the join ([TaggerClientState.reason]): wrong key, clock off, replay.
  rejected,

  /// The host removed this device.
  kicked,
}

@immutable
class TaggerClientState {
  const TaggerClientState({
    this.phase = TaggerPhase.offline,
    this.reason,
    this.roster = const [],
    this.pending = 0,
    this.lastRemote,
    this.remoteCount = 0,
  });

  final TaggerPhase phase;
  final String? reason;
  final List<TaggerInfo> roster;

  /// Own events not acked yet.
  final int pending;

  /// Latest event from another tagger (drives the fade-in notice); [remoteCount] changes with it.
  final TagEvent? lastRemote;
  final int remoteCount;

  TaggerClientState copyWith({
    TaggerPhase? phase,
    String? Function()? reason,
    List<TaggerInfo>? roster,
    int? pending,
    TagEvent? lastRemote,
    int? remoteCount,
  }) =>
      TaggerClientState(
        phase: phase ?? this.phase,
        reason: reason == null ? this.reason : reason(),
        roster: roster ?? this.roster,
        pending: pending ?? this.pending,
        lastRemote: lastRemote ?? this.lastRemote,
        remoteCount: remoteCount ?? this.remoteCount,
      );
}

/// Backoff of the resend of unacked events: 1 s doubling up to 30 s.
Duration taggerResendDelay(int attempt) => Duration(seconds: [1, 2, 4, 8, 16, 30][attempt.clamp(0, 5)]);

const _maxJoinRetries = 3;

/// Client side of the multi-tagger mode. Joins the host after every (re)connect, sends events
/// with a persistent queue, and applies what the host broadcasts. Without a host nothing blocks:
/// [emit] queues, local tagging is the app's own business.
class TaggerClient {
  TaggerClient({
    required this.transport,
    required this.outbox,
    required this.sink,
    required this.store,
    required this.identity,
    this.resendDelay = taggerResendDelay,
  });

  final TaggerTransport transport;
  final TaggerOutbox outbox;
  final TaggerSink sink;
  final TaggerStateStore store;
  final TaggerIdentity Function() identity;
  final Duration Function(int attempt) resendDelay;

  final _states = StreamController<TaggerClientState>.broadcast();
  TaggerClientState _state = const TaggerClientState();
  TagLedger _ledger = TagLedger();
  StreamSubscription<WsMessage>? _msgSub;
  StreamSubscription<bool>? _connSub;
  Timer? _resend;

  /// Retry of a join the host refused as `stale_ts` (a clock skew or a delayed frame).
  Timer? _joinRetry;
  int _joinAttempts = 0;
  int _attempt = 0;
  bool _disposed = false;

  TaggerClientState get state => _state;
  Stream<TaggerClientState> get states => _states.stream;

  /// Fingerprint of the secret, stored with the outbox: a new QR means old signatures are void.
  static String fingerprint(String secret) => sha256.convert(utf8.encode('fp:$secret')).toString().substring(0, 12);

  /// Rebuilds the outbox saved by [store], or a fresh one when there is none or it was signed
  /// with another secret (the per-device sequence number keeps counting either way).
  static TaggerOutbox restoreOutbox({
    required String secret,
    required TaggerIdentity identity,
    required TaggerStateStore store,
    int Function()? nowMs,
  }) {
    int nextSeq = 1;
    final fp = fingerprint(secret);
    final raw = store.read();
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, Object?>;
        final box = j['outbox'] as Map<String, Object?>?;
        // Queues of the other cameras this device tagged for, kept apart by secret fingerprint.
        final others = (j['others'] as Map<String, Object?>?) ?? const {};
        final mine = j['fp'] == fp ? box : others[fp] as Map<String, Object?>?;
        if (mine != null && mine['deviceId'] == identity.deviceId) {
          return TaggerOutbox.fromJson(mine, secret: secret, nowMs: nowMs)
            ..identify(name: identity.name, role: identity.role);
        }
        for (final b in [box, ...others.values.cast<Map<String, Object?>?>()]) {
          if (b != null && b['deviceId'] == identity.deviceId) {
            final n = (b['nextSeq'] as num?)?.toInt() ?? 1;
            if (n > nextSeq) nextSeq = n;
          }
        }
      } catch (_) {
        // Corrupt state: start clean.
      }
    }
    return TaggerOutbox(
      deviceId: identity.deviceId,
      name: identity.name,
      role: identity.role,
      secret: secret,
      nowMs: nowMs,
      nextSeq: nextSeq,
    );
  }

  void start() {
    _msgSub = transport.messages.listen(_onMessage);
    _connSub = transport.connection.listen((up) {
      if (up) {
        _joinAttempts = 0;
        _join();
      } else {
        _resend?.cancel();
        _joinRetry?.cancel();
        _set(_state.copyWith(phase: TaggerPhase.offline));
      }
    });
    _set(_state.copyWith(pending: outbox.pending.length));
    if (transport.isConnected) _join();
  }

  Future<void> dispose() async {
    _disposed = true;
    _resend?.cancel();
    _joinRetry?.cancel();
    if (_state.phase == TaggerPhase.joined) transport.send(const TaggerLeave());
    await _msgSub?.cancel();
    await _connSub?.cancel();
    await _states.close();
  }

  void _set(TaggerClientState s) {
    if (_disposed) return;
    _state = s;
    _states.add(s);
  }

  void _join() {
    final me = identity();
    outbox.identify(name: me.name, role: me.role);
    _set(_state.copyWith(phase: TaggerPhase.joining, reason: () => null));
    transport.send(outbox.buildJoin());
  }

  // region Sending

  /// Queues and sends a tag change of [clipKey] (the request id; a clip id also works).
  TagEvent emitTag({
    required bool add,
    required String clipKey,
    String? clipId,
    required String tagId,
    String? tagName,
    int? tagColor,
  }) =>
      _emit(
        add ? TagEventKind.tagAdd : TagEventKind.tagRemove,
        clipKey: clipKey,
        clipId: clipId,
        tagId: tagId,
        tagName: tagName,
        tagColor: tagColor,
      );

  TagEvent emitTitle({required String clipKey, String? clipId, required String title}) =>
      _emit(TagEventKind.clipTitle, clipKey: clipKey, clipId: clipId, title: title);

  TagEvent _emit(
    TagEventKind kind, {
    required String clipKey,
    String? clipId,
    String? tagId,
    String? title,
    String? tagName,
    int? tagColor,
  }) {
    final event = outbox.create(
      kind,
      requestId: clipKey,
      clipId: clipId,
      tagId: tagId,
      title: title,
      tagName: tagName,
      tagColor: tagColor,
    );
    _persist();
    _set(_state.copyWith(pending: outbox.pending.length));
    if (_state.phase == TaggerPhase.joined) {
      transport.send(TagEventMsg(event: event));
      _scheduleResend();
    }
    return event;
  }

  void _flush() {
    for (final e in outbox.pending) {
      transport.send(TagEventMsg(event: e));
    }
    _scheduleResend();
  }

  void _scheduleResend() {
    _resend?.cancel();
    if (outbox.pending.isEmpty || _disposed) return;
    _resend = Timer(resendDelay(_attempt++), () {
      if (_state.phase == TaggerPhase.joined && outbox.pending.isNotEmpty) _flush();
    });
  }

  /// Most queues of other cameras kept besides the active one.
  static const _maxOtherQueues = 5;

  /// Saves the active queue. The queue of a previous camera (another secret) that still has
  /// unacked events moves to `others` instead of being overwritten, so scanning a second camera
  /// never loses what the first one has not received yet.
  void _persist() {
    final fp = fingerprint(outbox.signer.secret);
    final others = <String, Object?>{};
    final raw = store.read();
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, Object?>;
        void keep(String? key, Object? box) {
          if (key == null || key == fp || box is! Map<String, Object?>) return;
          if (box['deviceId'] != outbox.deviceId) return;
          if ((box['pending'] as List<Object?>? ?? const []).isEmpty) return;
          others[key] = box;
        }

        for (final e in ((j['others'] as Map<String, Object?>?) ?? const {}).entries) {
          keep(e.key, e.value);
        }
        keep(j['fp'] as String?, j['outbox']);
      } catch (_) {
        // Corrupt state: it is replaced.
      }
    }
    while (others.length > _maxOtherQueues) {
      others.remove(others.keys.first);
    }
    unawaited(store
        .write(jsonEncode({'fp': fp, 'outbox': outbox.toJson(), if (others.isNotEmpty) 'others': others}))
        .catchError((Object e) => debugPrint('Could not save the tagger queue: $e')));
  }

  // endregion

  // region Receiving

  void _onMessage(WsMessage m) {
    switch (m) {
      case TaggerJoinAck(:final accepted, :final reason, :final epoch):
        if (!accepted) {
          _resend?.cancel();
          if (reason == 'stale_ts' && _joinAttempts < _maxJoinRetries && !_disposed) {
            // A fresh join carries a new timestamp; back off 1 s, 2 s, 4 s before giving up.
            _joinRetry?.cancel();
            _joinRetry = Timer(Duration(seconds: 1 << _joinAttempts++), () {
              if (!_disposed && _state.phase == TaggerPhase.joining) _join();
            });
            return;
          }
          _set(_state.copyWith(
            phase: reason == 'kicked' ? TaggerPhase.kicked : TaggerPhase.rejected,
            reason: () => reason,
          ));
          return;
        }
        if (outbox.epoch != epoch) {
          // Another host run: its order starts over, so does what we remember of it.
          _ledger = TagLedger();
          outbox
            ..epoch = epoch
            ..lastHostSeq = 0;
        }
        _attempt = 0;
        _joinAttempts = 0;
        _set(_state.copyWith(phase: TaggerPhase.joined, reason: () => null));
        _flush();
      case TagSnapshot(:final events, :final epoch, :final hostSeq, :final page, :final pages):
        for (final e in events) {
          _apply(e);
        }
        if (page >= pages - 1) outbox.advance(epoch, hostSeq);
        _persist();
      case TagBroadcast(:final event):
        _apply(event);
        outbox.advance(outbox.epoch ?? '', event.hostSeq ?? 0);
        _persist();
      case TagAck(:final id, :final hostSeq):
        final own = outbox.pending.where((e) => e.id == id).firstOrNull;
        if (own != null) {
          outbox.ack(id, hostSeq);
          // Everything before this event was already delivered on this ordered socket.
          if (outbox.epoch != null) outbox.advance(outbox.epoch!, hostSeq);
          _ledger.apply(own.sequenced(hostSeq, 0));
          unawaited(sink.ownAcked(own, hostSeq).catchError((Object e) => debugPrint('ownAcked: $e')));
          _attempt = 0;
          _persist();
          _scheduleResend();
          _set(_state.copyWith(pending: outbox.pending.length));
        }
      case TaggerRoster(:final taggers):
        _set(_state.copyWith(roster: taggers));
      case TaggerLeave(:final reason):
        _resend?.cancel();
        _set(_state.copyWith(phase: reason == 'kicked' ? TaggerPhase.kicked : TaggerPhase.offline, reason: () => reason));
      default:
    }
  }

  void _apply(TagEvent e) {
    if (e.hostSeq == null) return;
    final key = _ledger.apply(e);
    if (key == null) return; // Already known: nothing changes.
    if (e.authorDeviceId == outbox.deviceId) return; // Our own tap is already on this device.
    final tagId = e.tagId;
    final present = tagId != null && _ledger.hasTag(key, tagId);
    final addedBy = present ? _ledger.tagsOf(key)[tagId]?.event : null;
    if (e.kind == TagEventKind.clipTitle && _ledger.titleOf(key)?.id != e.id) {
      return; // An older title that arrived late loses (last writer wins).
    }
    unawaited(sink
        .applyRemote(e, present: present, addedBy: addedBy)
        .catchError((Object err) => debugPrint('Could not apply tag event ${e.id}: $err')));
    _set(_state.copyWith(lastRemote: e, remoteCount: _state.remoteCount + 1));
  }

  // endregion
}
