part of 'messages.dart';

/// Decodes the multi-tagger messages; null for any other type (unknown types stay ignorable).
WsMessage? decodeMultitag(Json j) => switch (j['type']) {
      TaggerJoin.typeName => TaggerJoin(
          deviceId: j['deviceId']! as String,
          name: j['name'] as String? ?? '',
          role: j['role'] as String? ?? '',
          ts: (j['ts']! as num).toInt(),
          nonce: j['nonce']! as String,
          sig: j['sig']! as String,
          protocolMinor: (j['protocolMinor'] as num?)?.toInt() ?? 0,
          lastEpoch: j['lastEpoch'] as String?,
          lastHostSeq: (j['lastHostSeq'] as num?)?.toInt() ?? 0,
        ),
      TaggerJoinAck.typeName => TaggerJoinAck(
          accepted: j['accepted'] as bool? ?? false,
          reason: j['reason'] as String?,
          epoch: j['epoch'] as String? ?? '',
          hostSeq: (j['hostSeq'] as num?)?.toInt() ?? 0,
        ),
      TagSnapshot.typeName => TagSnapshot(
          epoch: j['epoch'] as String? ?? '',
          hostSeq: (j['hostSeq'] as num?)?.toInt() ?? 0,
          delta: j['delta'] as bool? ?? false,
          page: (j['page'] as num?)?.toInt() ?? 0,
          pages: (j['pages'] as num?)?.toInt() ?? 1,
          events: [for (final e in (j['events'] as List<Object?>? ?? const [])) TagEvent.fromJson(e! as Json)],
        ),
      TagEventMsg.typeName => TagEventMsg(event: TagEvent.fromJson(j['event']! as Json)),
      TagAck.typeName => TagAck(
          id: j['id']! as String,
          hostSeq: (j['hostSeq']! as num).toInt(),
          duplicate: j['duplicate'] as bool? ?? false,
        ),
      TagBroadcast.typeName => TagBroadcast(event: TagEvent.fromJson(j['event']! as Json)),
      TaggerRoster.typeName => TaggerRoster(
          taggers: [for (final t in (j['taggers'] as List<Object?>? ?? const [])) TaggerInfo.fromJson(t! as Json)],
        ),
      TaggerLeave.typeName => TaggerLeave(reason: j['reason'] as String?),
      _ => null,
    };

/// Tagger → Camera, right after [Welcome]: joins the multi-tagger session. [sig] is an
/// HMAC-SHA256 of `join|deviceId|name|role|ts|nonce` with the secret from the Camera's QR.
final class TaggerJoin extends WsMessage {
  const TaggerJoin({
    required this.deviceId,
    required this.name,
    required this.role,
    required this.ts,
    required this.nonce,
    required this.sig,
    this.protocolMinor = 1,
    this.lastEpoch,
    this.lastHostSeq = 0,
  });

  static const typeName = 'tagger_join';
  final String deviceId;
  final String name;
  final String role;
  final int ts;
  final String nonce;
  final String sig;
  final int protocolMinor;

  /// Host run and order the client has seen, to get a delta instead of everything.
  final String? lastEpoch;
  final int lastHostSeq;

  @override
  String get type => typeName;

  @override
  Json fields() => {
        'deviceId': deviceId,
        'name': name,
        'role': role,
        'ts': ts,
        'nonce': nonce,
        'sig': sig,
        'protocolMinor': protocolMinor,
        if (lastEpoch != null) 'lastEpoch': lastEpoch,
        'lastHostSeq': lastHostSeq,
      };
}

/// Camera → tagger: the join was accepted or refused (`bad_signature`, `stale_ts`, `replayed`, `kicked`).
final class TaggerJoinAck extends WsMessage {
  const TaggerJoinAck({required this.accepted, this.reason, this.epoch = '', this.hostSeq = 0});

  static const typeName = 'tagger_join_ack';
  final bool accepted;
  final String? reason;
  final String epoch;
  final int hostSeq;

  @override
  String get type => typeName;

  @override
  Json fields() => {'accepted': accepted, if (reason != null) 'reason': reason, 'epoch': epoch, 'hostSeq': hostSeq};
}

/// Camera → tagger: one page of the event log. [delta] pages only hold what the client lacks.
final class TagSnapshot extends WsMessage {
  const TagSnapshot({
    required this.epoch,
    required this.hostSeq,
    required this.delta,
    required this.page,
    required this.pages,
    required this.events,
  });

  static const typeName = 'tag_snapshot';
  final String epoch;
  final int hostSeq;
  final bool delta;
  final int page;
  final int pages;
  final List<TagEvent> events;

  @override
  String get type => typeName;

  @override
  Json fields() => {
        'epoch': epoch,
        'hostSeq': hostSeq,
        'delta': delta,
        'page': page,
        'pages': pages,
        'events': [for (final e in events) e.toJson()],
      };
}

/// Tagger → Camera: one tagging action.
final class TagEventMsg extends WsMessage {
  const TagEventMsg({required this.event});

  static const typeName = 'tag_event';
  final TagEvent event;

  @override
  String get type => typeName;

  @override
  Json fields() => {'event': event.toJson()};
}

/// Camera → tagger: the event was ordered. Sent again (with [duplicate]) for a repeated id.
final class TagAck extends WsMessage {
  const TagAck({required this.id, required this.hostSeq, this.duplicate = false});

  static const typeName = 'tag_ack';
  final String id;
  final int hostSeq;
  final bool duplicate;

  @override
  String get type => typeName;

  @override
  Json fields() => {'id': id, 'hostSeq': hostSeq, if (duplicate) 'duplicate': true};
}

/// Camera → the other taggers: an ordered event.
final class TagBroadcast extends WsMessage {
  const TagBroadcast({required this.event});

  static const typeName = 'tag_broadcast';
  final TagEvent event;

  @override
  String get type => typeName;

  @override
  Json fields() => {'event': event.toJson()};
}

/// Camera → taggers: who is in the session.
final class TaggerRoster extends WsMessage {
  const TaggerRoster({required this.taggers});

  static const typeName = 'tagger_roster';
  final List<TaggerInfo> taggers;

  @override
  String get type => typeName;

  @override
  Json fields() => {'taggers': [for (final t in taggers) t.toJson()]};
}

/// Either direction: leaves the session (tagger) or is removed from it (Camera, reason `kicked`).
final class TaggerLeave extends WsMessage {
  const TaggerLeave({this.reason});

  static const typeName = 'tagger_leave';
  final String? reason;

  @override
  String get type => typeName;

  @override
  Json fields() => {if (reason != null) 'reason': reason};
}
