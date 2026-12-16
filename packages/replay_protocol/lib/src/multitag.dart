/// Multi-tagger mode: several devices tag the same session and the Camera (host) merges them.
///
/// Pure Dart, no I/O, so the whole merge logic runs on the test VM:
///  * [TagEvent]: one tagging action, signed by the device that made it.
///  * [TaggerSigner]: HMAC-SHA256 over a per-session secret that only travels in the Camera's QR.
///  * [TaggerHub]: host side. Verifies, orders (hostSeq), dedupes, acks and broadcasts.
///  * [TaggerOutbox]: client side. Per-device monotonic seq, persistent queue, resend until acked.
///  * [TagLedger]: turns ordered events into the final state (conflict rules).
///
/// SECURITY NOTE: the signature only proves that the sender *knows the QR secret* (it was in the
/// room, or was given the QR). It is not strong authentication: a device that has the secret can
/// claim any name. The secret is never sent to the relay (the relay only ever sees the hash of the
/// pairing code).
///
/// Known limits, without a backend:
///  * [TaggerHub.kick] bans a *deviceId*, and the deviceId is chosen by the client: whoever still
///    holds the secret can come back under a new one. The only real cut-off is to restart the
///    Camera session (new secret and epoch) so the old QR stops working. kick() is a courtesy
///    against honest devices, not a security barrier. Banning by name would also hit innocent
///    homonyms, so it is not done.
///  * The role is declared by the client. The hub ignores privileged ones ([taggerPrivilegedRoles],
///    e.g. `clubAdmin`) and stamps every event with the role it accepted at join, so a tagger
///    cannot sign events as an administrator.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'messages.dart';
import 'models.dart';

/// Minor protocol revision of the multi-tagger messages. [protocolVersion] (the major) is
/// unchanged, so old peers keep working: they ignore the new message types.
const int protocolMinor = 1;

/// A join or event timestamp further than this from the host's clock is rejected.
const Duration taggerMaxSkew = Duration(minutes: 2);

/// Longest accepted device/author name, tag name, role, event title and id/key of a tag event.
const int taggerMaxNameLength = 64;
const int taggerMaxTitleLength = 200;
const int taggerMaxIdLength = 128;

/// Events one tagger may send per second (a human taps far slower; this stops a flood).
const int taggerMaxEventsPerSecond = 20;

/// Events the host keeps in its log (and in the lookup by id). The oldest are forgotten beyond it.
const int taggerMaxLogEvents = 50000;

/// Roles a tagger can not claim over the wire: they are decided by the club, not by a device.
/// A join that declares one is accepted with an empty role.
const Set<String> taggerPrivilegedRoles = {'clubAdmin'};

enum TagEventKind {
  tagAdd('tag_add'),
  tagRemove('tag_remove'),
  clipTitle('clip_title');

  const TagEventKind(this.wire);

  final String wire;

  static TagEventKind? parse(Object? wire) {
    for (final k in values) {
      if (k.wire == wire) return k;
    }
    return null;
  }
}

/// One tagging action. [hostSeq] and [hostTs] are null until the host has ordered the event.
final class TagEvent {
  const TagEvent({
    required this.id,
    required this.kind,
    required this.ts,
    required this.authorName,
    required this.authorDeviceId,
    this.authorRole,
    this.clipId,
    this.requestId,
    this.tagId,
    this.title,
    this.tagName,
    this.tagColor,
    this.sig = '',
    this.hostSeq,
    this.hostTs,
  });

  factory TagEvent.fromJson(Json j) => TagEvent(
        id: j['id']! as String,
        kind: TagEventKind.parse(j['kind']) ?? (throw FormatException('unknown kind ${j['kind']}')),
        ts: (j['ts']! as num).toInt(),
        authorName: j['authorName'] as String? ?? '',
        authorRole: j['authorRole'] as String?,
        authorDeviceId: j['authorDeviceId'] as String? ?? deviceOfEventId(j['id']! as String),
        clipId: j['clipId'] as String?,
        requestId: j['requestId'] as String?,
        tagId: j['tagId'] as String?,
        title: j['title'] as String?,
        tagName: j['tagName'] as String?,
        tagColor: (j['tagColor'] as num?)?.toInt(),
        sig: j['sig'] as String? ?? '',
        hostSeq: (j['hostSeq'] as num?)?.toInt(),
        hostTs: (j['hostTs'] as num?)?.toInt(),
      );

  /// `<deviceId>:<seq>`.
  final String id;
  final TagEventKind kind;

  /// Device wall clock, milliseconds since epoch.
  final int ts;
  final String authorName;

  /// A `ClubRole` name; kept as text so this package knows nothing about the app.
  final String? authorRole;
  final String authorDeviceId;
  final String? clipId;
  final String? requestId;
  final String? tagId;

  /// For [TagEventKind.clipTitle].
  final String? title;

  /// The label as the author's device calls it, so devices with different tag templates can
  /// still show each other's tags. ARGB color.
  final String? tagName;
  final int? tagColor;
  final String sig;
  final int? hostSeq;
  final int? hostTs;

  /// The clip this event is about: the request id when there is one (it exists before the clip
  /// does), else the clip id.
  String get clipKey => requestId ?? clipId ?? '';

  bool get isSequenced => hostSeq != null;

  static String deviceOfEventId(String id) {
    final i = id.lastIndexOf(':');
    return i < 0 ? id : id.substring(0, i);
  }

  TagEvent sequenced(int seq, int ts) => TagEvent(
        id: id,
        kind: kind,
        ts: this.ts,
        authorName: authorName,
        authorRole: authorRole,
        authorDeviceId: authorDeviceId,
        clipId: clipId,
        requestId: requestId,
        tagId: tagId,
        title: title,
        tagName: tagName,
        tagColor: tagColor,
        sig: sig,
        hostSeq: seq,
        hostTs: ts,
      );

  TagEvent withSig(String sig) => TagEvent(
        id: id,
        kind: kind,
        ts: ts,
        authorName: authorName,
        authorRole: authorRole,
        authorDeviceId: authorDeviceId,
        clipId: clipId,
        requestId: requestId,
        tagId: tagId,
        title: title,
        tagName: tagName,
        tagColor: tagColor,
        sig: sig,
        hostSeq: hostSeq,
        hostTs: hostTs,
      );

  Json toJson() => {
        'id': id,
        'kind': kind.wire,
        'ts': ts,
        'authorName': authorName,
        if (authorRole != null) 'authorRole': authorRole,
        'authorDeviceId': authorDeviceId,
        if (clipId != null) 'clipId': clipId,
        if (requestId != null) 'requestId': requestId,
        if (tagId != null) 'tagId': tagId,
        if (title != null) 'title': title,
        if (tagName != null) 'tagName': tagName,
        if (tagColor != null) 'tagColor': tagColor,
        'sig': sig,
        if (hostSeq != null) 'hostSeq': hostSeq,
        if (hostTs != null) 'hostTs': hostTs,
      };

  /// What the signature covers besides id, clip and ts.
  String get payloadHash =>
      sha256.convert(utf8.encode([kind.wire, requestId ?? '', tagId ?? '', title ?? '', tagName ?? '', '${tagColor ?? ''}', authorName, authorRole ?? ''].join('\u0001'))).toString();
}

/// HMAC-SHA256 with the session secret (hex text, 128 bits).
class TaggerSigner {
  TaggerSigner(this.secret);

  final String secret;

  /// A fresh 128-bit secret as 32 lowercase hex characters.
  static String newSecret([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  static String newNonce([Random? random]) => newSecret(random).substring(0, 16);

  String _mac(String message) => Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(message)).toString();

  String signJoin({required String deviceId, required String name, required String role, required int ts, required String nonce}) =>
      _mac('join|$deviceId|$name|$role|$ts|$nonce');

  bool verifyJoin(TaggerJoin j) => _equal(
        signJoin(deviceId: j.deviceId, name: j.name, role: j.role, ts: j.ts, nonce: j.nonce),
        j.sig,
      );

  String signEvent(TagEvent e) => _mac('event|${e.id}|${e.clipId ?? e.requestId ?? ''}|${e.ts}|${e.payloadHash}');

  bool verifyEvent(TagEvent e) => _equal(signEvent(e), e.sig);

  static bool _equal(String a, String b) {
    var diff = a.length ^ b.length;
    for (var i = 0; i < a.length && i < b.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

/// A tagger as the host lists it (live panel, roster message).
final class TaggerInfo {
  const TaggerInfo({
    required this.deviceId,
    required this.name,
    required this.role,
    required this.online,
    this.joinedAtMs = 0,
  });

  factory TaggerInfo.fromJson(Json j) => TaggerInfo(
        deviceId: j['deviceId']! as String,
        name: j['name'] as String? ?? '',
        role: j['role'] as String? ?? '',
        online: j['online'] as bool? ?? false,
        joinedAtMs: (j['joinedAtMs'] as num?)?.toInt() ?? 0,
      );

  final String deviceId;
  final String name;

  /// A `ClubRole` name.
  final String role;
  final bool online;
  final int joinedAtMs;

  TaggerInfo copyWith({bool? online}) =>
      TaggerInfo(deviceId: deviceId, name: name, role: role, online: online ?? this.online, joinedAtMs: joinedAtMs);

  Json toJson() => {'deviceId': deviceId, 'name': name, 'role': role, 'online': online, 'joinedAtMs': joinedAtMs};
}

// region Ledger

/// Who applied a tag and in which event, as the ledger resolved it.
final class TagStamp {
  const TagStamp({required this.event});

  final TagEvent event;

  String get tagId => event.tagId!;
  String get authorName => event.authorName;
  String? get authorRole => event.authorRole;
  String get authorDeviceId => event.authorDeviceId;
  String get eventId => event.id;
  int get hostSeq => event.hostSeq!;
}

/// Final state of ordered events. Rules, all decided by hostSeq (the host's total order):
///  * the same event id applied twice changes nothing;
///  * `tag_add` is idempotent: one row per clip+tag, authored by the lowest-hostSeq add of the
///    current run of adds;
///  * `tag_remove` removes the tag when its hostSeq is higher than the add's; a later add brings it back;
///  * the title is last-writer-wins.
class TagLedger {
  final _byId = <String, TagEvent>{};
  final _byClip = <String, List<TagEvent>>{};
  final _alias = <String, String>{};

  int get length => _byId.length;

  bool has(String eventId) => _byId.containsKey(eventId);

  /// Highest hostSeq applied.
  int get lastHostSeq => _byId.values.fold(0, (m, e) => max(m, e.hostSeq!));

  String _key(TagEvent e) {
    final rid = e.requestId;
    final cid = e.clipId;
    if (rid != null && cid != null && rid != cid && _alias[cid] != rid) {
      _alias[cid] = rid;
      // Events that only knew the clip id were filed under it: they belong to the request now.
      final early = _byClip.remove(cid);
      if (early != null) _byClip.putIfAbsent(rid, () => []).addAll(early);
    }
    return rid ?? (cid == null ? '' : (_alias[cid] ?? cid));
  }

  /// Applies [event]; returns the clip key it changed, or null when it was already known.
  String? apply(TagEvent event) {
    if (event.hostSeq == null) throw ArgumentError('event ${event.id} has no hostSeq');
    if (_byId.containsKey(event.id)) return null;
    _byId[event.id] = event;
    final key = _key(event);
    final list = _byClip.putIfAbsent(key, () => []);
    list.add(event);
    list.sort((a, b) => a.hostSeq!.compareTo(b.hostSeq!));
    return key;
  }

  /// Clip keys, after clips were seen under both of their ids.
  Iterable<String> get clipKeys => _byClip.keys;

  /// The tags the clip has, with who put each one there.
  Map<String, TagStamp> tagsOf(String clipKey) {
    final out = <String, TagStamp>{};
    for (final e in _byClip[clipKey] ?? const <TagEvent>[]) {
      final tag = e.tagId;
      if (tag == null) continue;
      if (e.kind == TagEventKind.tagAdd) {
        out.putIfAbsent(tag, () => TagStamp(event: e));
      } else if (e.kind == TagEventKind.tagRemove) {
        out.remove(tag);
      }
    }
    return out;
  }

  bool hasTag(String clipKey, String tagId) => tagsOf(clipKey).containsKey(tagId);

  /// Latest title, or null when nobody set one.
  TagEvent? titleOf(String clipKey) {
    TagEvent? last;
    for (final e in _byClip[clipKey] ?? const <TagEvent>[]) {
      if (e.kind == TagEventKind.clipTitle) last = e;
    }
    return last;
  }
}

// endregion

// region Host

/// A connection the hub can talk to.
class TaggerPeerLink {
  const TaggerPeerLink({required this.send, this.close, this.replace});

  final void Function(WsMessage message) send;

  /// Closes the underlying socket (kick).
  final void Function()? close;

  /// Closes the socket of a device that reconnected on a new one (not a kick). Falls back to [close].
  final void Function()? replace;
}

class _Peer {
  _Peer(this.connId, this.link, this.info);

  final String connId;
  final TaggerPeerLink link;
  TaggerInfo info;
  int windowStartMs = 0;
  int windowCount = 0;
}

typedef TaggerDiscard = void Function(String reason, String detail);

/// Host side of the multi-tagger mode. One per Camera run; the epoch changes with it, so clients
/// that remember an older run ask for a full snapshot.
class TaggerHub {
  TaggerHub({
    required String secret,
    String? epoch,
    int Function()? nowMs,
    this.pageSize = 200,
    this.maxLogEvents = taggerMaxLogEvents,
    this.onDiscard,
    this.onEvent,
    this.onRosterChanged,
    int startSeq = 0,
    this.privilegedRoles = taggerPrivilegedRoles,
  })  : signer = TaggerSigner(secret),
        epoch = epoch ?? TaggerSigner.newNonce(),
        _now = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
        _seq = startSeq;

  final TaggerSigner signer;
  final String epoch;
  final int pageSize;
  final int maxLogEvents;
  final int Function() _now;

  /// Roles a joining device may not declare (see [taggerPrivilegedRoles]).
  final Set<String> privilegedRoles;

  /// Called for every rejected join or event (also the place to log it).
  final TaggerDiscard? onDiscard;

  /// Called once per newly ordered event (the host applies it to its own library here).
  final void Function(TagEvent event)? onEvent;
  final void Function(List<TaggerInfo> roster)? onRosterChanged;

  final _peers = <String, _Peer>{};
  final _known = <String, TaggerInfo>{};
  final _banned = <String>{};
  final _nonces = <String, int>{};
  final _log = <TagEvent>[];
  final _byId = <String, TagEvent>{};
  int _seq;

  int get hostSeq => _seq;
  List<TagEvent> get log => List.unmodifiable(_log);

  /// Every tagger that joined, online or not, ordered by name.
  List<TaggerInfo> get roster => (_known.values.toList()..sort((a, b) => a.name.compareTo(b.name)));

  bool isBanned(String deviceId) => _banned.contains(deviceId);

  /// Handles [TaggerJoin]. True when accepted.
  bool join(String connId, TaggerPeerLink link, TaggerJoin j) {
    String? reason;
    final now = _now();
    if (_banned.contains(j.deviceId)) {
      reason = 'kicked';
    } else if (j.deviceId.length > taggerMaxIdLength ||
        j.name.length > taggerMaxNameLength ||
        j.role.length > taggerMaxNameLength) {
      reason = 'invalid';
    } else if (!signer.verifyJoin(j)) {
      reason = 'bad_signature';
    } else if ((j.ts - now).abs() > taggerMaxSkew.inMilliseconds) {
      reason = 'stale_ts';
    } else if (_nonces.containsKey('${j.deviceId}:${j.nonce}')) {
      reason = 'replayed';
    }
    if (reason != null) {
      onDiscard?.call('join_$reason', '${j.deviceId} ${j.name}');
      link.send(TaggerJoinAck(accepted: false, reason: reason, epoch: epoch, hostSeq: _seq));
      return false;
    }
    _nonces.removeWhere((_, t) => now - t > taggerMaxSkew.inMilliseconds * 2);
    _nonces['${j.deviceId}:${j.nonce}'] = now;

    // The socket was already joined as another device: that identity is gone with this join.
    final sameSocket = _peers.remove(connId);
    if (sameSocket != null && sameSocket.info.deviceId != j.deviceId) _markOffline(sameSocket.info.deviceId);
    // A device reconnecting replaces its older socket.
    final previous = _peers.values.where((p) => p.info.deviceId == j.deviceId).toList();
    for (final p in previous) {
      _peers.remove(p.connId);
      (p.link.replace ?? p.link.close)?.call();
    }
    final role = privilegedRoles.contains(j.role) ? '' : j.role;
    if (role != j.role) onDiscard?.call('join_role_ignored', '${j.deviceId} ${j.role}');
    final info = TaggerInfo(deviceId: j.deviceId, name: j.name, role: role, online: true, joinedAtMs: now);
    final peer = _Peer(connId, link, info);
    // Rejoining must not reset the flood limit (a join also costs a full snapshot).
    final before = sameSocket ?? (previous.isEmpty ? null : previous.first);
    if (before != null && before.info.deviceId == j.deviceId) {
      peer.windowStartMs = before.windowStartMs;
      peer.windowCount = before.windowCount;
    }
    _peers[connId] = peer;
    _known[j.deviceId] = info;

    link.send(TaggerJoinAck(accepted: true, epoch: epoch, hostSeq: _seq));
    _catchUp(link, j);
    _rosterChanged();
    return true;
  }

  void _catchUp(TaggerPeerLink link, TaggerJoin j) {
    final delta = j.lastEpoch == epoch && j.lastHostSeq <= _seq && j.lastHostSeq > 0;
    final events = delta ? _log.where((e) => e.hostSeq! > j.lastHostSeq).toList() : List<TagEvent>.of(_log);
    final pages = max(1, (events.length / pageSize).ceil());
    for (var p = 0; p < pages; p++) {
      link.send(TagSnapshot(
        epoch: epoch,
        hostSeq: _seq,
        delta: delta,
        page: p,
        pages: pages,
        events: events.skip(p * pageSize).take(pageSize).toList(),
      ));
    }
  }

  /// Handles a [TagEventMsg] from [connId].
  void ingest(String connId, TagEvent event) {
    final peer = _peers[connId];
    if (peer == null) {
      onDiscard?.call('event_not_joined', event.id);
      return;
    }
    final nowMs = _now();
    if (nowMs - peer.windowStartMs >= 1000 || nowMs < peer.windowStartMs) {
      peer.windowStartMs = nowMs;
      peer.windowCount = 0;
    }
    if (++peer.windowCount > taggerMaxEventsPerSecond) {
      onDiscard?.call('event_rate_limited', event.id);
      return;
    }
    if (_tooLong(event)) {
      onDiscard?.call('event_too_long', event.id);
      return;
    }
    if (!_wellFormed(event)) {
      onDiscard?.call('event_invalid', event.id);
      return;
    }
    if (TagEvent.deviceOfEventId(event.id) != peer.info.deviceId || event.authorDeviceId != peer.info.deviceId) {
      onDiscard?.call('event_wrong_device', event.id);
      return;
    }
    if (!signer.verifyEvent(event)) {
      onDiscard?.call('event_bad_signature', event.id);
      return;
    }
    final existing = _byId[event.id];
    if (existing != null) {
      peer.link.send(TagAck(id: event.id, hostSeq: existing.hostSeq!, duplicate: true));
      return;
    }
    // The author's role is the one accepted at join, whatever the event claims.
    final accepted = peer.info.role.isEmpty ? null : peer.info.role;
    var checked = event;
    if (event.authorRole != accepted) {
      checked = TagEvent(
        id: event.id,
        kind: event.kind,
        ts: event.ts,
        authorName: event.authorName,
        authorRole: accepted,
        authorDeviceId: event.authorDeviceId,
        clipId: event.clipId,
        requestId: event.requestId,
        tagId: event.tagId,
        title: event.title,
        tagName: event.tagName,
        tagColor: event.tagColor,
      );
      checked = checked.withSig(signer.signEvent(checked));
    }
    final sequenced = _order(checked);
    peer.link.send(TagAck(id: event.id, hostSeq: sequenced.hostSeq!));
    for (final other in _peers.values) {
      if (other.connId != connId) other.link.send(TagBroadcast(event: sequenced));
    }
  }

  /// An event must say which clip it is about and carry what its kind needs; anything else would
  /// take a slot in the order without changing any state.
  static bool _wellFormed(TagEvent e) {
    if (e.clipKey.isEmpty) return false;
    return switch (e.kind) {
      TagEventKind.tagAdd || TagEventKind.tagRemove => (e.tagId ?? '').isNotEmpty,
      TagEventKind.clipTitle => e.title != null,
    };
  }

  static bool _tooLong(TagEvent e) =>
      e.id.length > taggerMaxIdLength ||
      e.authorName.length > taggerMaxNameLength ||
      (e.authorRole?.length ?? 0) > taggerMaxNameLength ||
      (e.tagName?.length ?? 0) > taggerMaxNameLength ||
      (e.title?.length ?? 0) > taggerMaxTitleLength ||
      (e.clipId?.length ?? 0) > taggerMaxIdLength ||
      (e.requestId?.length ?? 0) > taggerMaxIdLength ||
      (e.tagId?.length ?? 0) > taggerMaxIdLength;

  /// An event of the host's own device: no signature or peer needed.
  TagEvent addLocal(TagEvent event) {
    final existing = _byId[event.id];
    if (existing != null) return existing;
    final sequenced = _order(event);
    for (final p in _peers.values) {
      p.link.send(TagBroadcast(event: sequenced));
    }
    return sequenced;
  }

  TagEvent _order(TagEvent event) {
    final sequenced = event.sequenced(++_seq, _now());
    _log.add(sequenced);
    _byId[sequenced.id] = sequenced;
    if (_log.length > maxLogEvents) {
      // Bounded memory: forget the oldest events (a late duplicate of one would be ordered again).
      final drop = _log.length - maxLogEvents;
      for (final old in _log.take(drop)) {
        _byId.remove(old.id);
      }
      _log.removeRange(0, drop);
    }
    onEvent?.call(sequenced);
    return sequenced;
  }

  /// The socket of [connId] closed.
  void disconnected(String connId) {
    final peer = _peers.remove(connId);
    if (peer == null) return;
    _markOffline(peer.info.deviceId);
  }

  /// A clean [TaggerLeave].
  void leave(String connId) => disconnected(connId);

  void _markOffline(String deviceId) {
    if (_peers.values.any((p) => p.info.deviceId == deviceId)) return; // Already back on a new socket.
    final k = _known[deviceId];
    if (k != null) _known[deviceId] = k.copyWith(online: false);
    _rosterChanged();
  }

  /// Removes [deviceId] and refuses it from now on. It only stops that deviceId: a device that
  /// still has the secret can rejoin under another one (see the SECURITY NOTE); restart the
  /// Camera session to rotate the secret and really cut it off.
  void kick(String deviceId) {
    _banned.add(deviceId);
    for (final p in _peers.values.where((p) => p.info.deviceId == deviceId).toList()) {
      p.link.send(const TaggerLeave(reason: 'kicked'));
      _peers.remove(p.connId);
      p.link.close?.call();
    }
    _known.remove(deviceId);
    _rosterChanged();
  }

  /// Lets a kicked device join again.
  void forgive(String deviceId) => _banned.remove(deviceId);

  void _rosterChanged() {
    final r = roster;
    for (final p in _peers.values) {
      p.link.send(TaggerRoster(taggers: r));
    }
    onRosterChanged?.call(r);
  }

  void closeAll() {
    for (final p in _peers.values.toList()) {
      p.link.close?.call();
    }
    _peers.clear();
  }
}

// endregion

// region Client

/// Client side queue of unacked events, persisted by the app as JSON so it survives a restart.
class TaggerOutbox {
  TaggerOutbox({
    required this.deviceId,
    required this.name,
    required this.role,
    required String secret,
    int Function()? nowMs,
    int nextSeq = 1,
    List<TagEvent> pending = const [],
    this.epoch,
    this.lastHostSeq = 0,
  })  : signer = TaggerSigner(secret),
        _now = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
        // ignore: prefer_initializing_formals
        _nextSeq = nextSeq,
        _pending = [...pending];

  factory TaggerOutbox.fromJson(Json j, {required String secret, int Function()? nowMs}) => TaggerOutbox(
        deviceId: j['deviceId']! as String,
        name: j['name'] as String? ?? '',
        role: j['role'] as String? ?? '',
        secret: secret,
        nowMs: nowMs,
        nextSeq: (j['nextSeq'] as num?)?.toInt() ?? 1,
        epoch: j['epoch'] as String?,
        lastHostSeq: (j['lastHostSeq'] as num?)?.toInt() ?? 0,
        pending: [
          for (final e in (j['pending'] as List<Object?>? ?? const []))
            TagEvent.fromJson(e! as Json),
        ],
      );

  final String deviceId;

  /// Identity of this device, used for events and the join. Update with [identify].
  String name;
  String role;
  final TaggerSigner signer;
  final int Function() _now;
  int _nextSeq;
  final List<TagEvent> _pending;

  /// Host run and last host order seen: sent on reconnect to get a delta.
  String? epoch;
  int lastHostSeq;

  List<TagEvent> get pending => List.unmodifiable(_pending);
  int get nextSeq => _nextSeq;

  void identify({required String name, required String role}) {
    this.name = name;
    this.role = role;
  }

  /// A signed event with the next per-device sequence number, queued until the host acks it.
  TagEvent create(
    TagEventKind kind, {
    String? clipId,
    String? requestId,
    String? tagId,
    String? title,
    String? tagName,
    int? tagColor,
  }) {
    assert(clipId != null || requestId != null);
    final unsigned = TagEvent(
      id: '$deviceId:${_nextSeq++}',
      kind: kind,
      ts: _now(),
      authorName: name,
      authorRole: role.isEmpty ? null : role,
      authorDeviceId: deviceId,
      clipId: clipId,
      requestId: requestId,
      tagId: tagId,
      title: title,
      tagName: tagName,
      tagColor: tagColor,
    );
    final event = unsigned.withSig(signer.signEvent(unsigned));
    _pending.add(event);
    return event;
  }

  /// The host ordered [id]. True when it was pending.
  bool ack(String id, int hostSeq) {
    final before = _pending.length;
    _pending.removeWhere((e) => e.id == id);
    return _pending.length != before;
  }

  /// Records what the host run and order the client has caught up to.
  void advance(String hostEpoch, int hostSeq) {
    if (epoch != hostEpoch) {
      epoch = hostEpoch;
      lastHostSeq = hostSeq;
    } else if (hostSeq > lastHostSeq) {
      lastHostSeq = hostSeq;
    }
  }

  TaggerJoin buildJoin() {
    final ts = _now();
    final nonce = TaggerSigner.newNonce();
    return TaggerJoin(
      deviceId: deviceId,
      name: name,
      role: role,
      ts: ts,
      nonce: nonce,
      sig: signer.signJoin(deviceId: deviceId, name: name, role: role, ts: ts, nonce: nonce),
      lastEpoch: epoch,
      lastHostSeq: lastHostSeq,
    );
  }

  Json toJson() => {
        'deviceId': deviceId,
        'name': name,
        'role': role,
        'nextSeq': _nextSeq,
        if (epoch != null) 'epoch': epoch,
        'lastHostSeq': lastHostSeq,
        'pending': [for (final e in _pending) e.toJson()],
      };
}

// endregion
