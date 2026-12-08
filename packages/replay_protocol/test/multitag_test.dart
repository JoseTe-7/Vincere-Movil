import 'dart:convert';

import 'package:replay_protocol/replay_protocol.dart';
import 'package:test/test.dart';

const secret = '00112233445566778899aabbccddeeff';

class Wire {
  final sent = <WsMessage>[];
  bool closed = false;
  TaggerPeerLink get link => TaggerPeerLink(send: sent.add, close: () => closed = true);
  List<T> of<T extends WsMessage>() => sent.whereType<T>().toList();
}

TaggerOutbox outbox(String id, {String name = 'Ana', String role = 'headCoach', int Function()? now, String sec = secret}) =>
    TaggerOutbox(deviceId: id, name: name, role: role, secret: sec, nowMs: now);

void main() {
  var clock = 1700000000000;
  int now() => clock;
  late TaggerHub hub;
  final discards = <String>[];

  setUp(() {
    clock = 1700000000000;
    discards.clear();
    hub = TaggerHub(secret: secret, epoch: 'e1', nowMs: now, pageSize: 2, onDiscard: (r, d) => discards.add(r));
  });

  group('protocol', () {
    test('unknown types decode to null and new ones round-trip', () {
      expect(WsMessage.decode('{"type":"something_new","x":1}'), isNull);
      final o = outbox('d1', now: now);
      final join = o.buildJoin();
      final back = WsMessage.decode(join.encode())! as TaggerJoin;
      expect(back.deviceId, 'd1');
      expect(back.sig, join.sig);
      final ev = o.create(TagEventKind.tagAdd, requestId: 'r1', tagId: 't1');
      final msg = WsMessage.decode(TagEventMsg(event: ev).encode())! as TagEventMsg;
      expect(msg.event.id, 'd1:1');
      expect(msg.event.sig, ev.sig);
      expect(protocolVersion, 1);
      expect(protocolMinor, greaterThanOrEqualTo(1));
    });
  });

  group('join', () {
    test('valid signature joins; wrong secret and stale ts are discarded and logged', () {
      final ok = Wire();
      expect(hub.join('c1', ok.link, outbox('d1', now: now).buildJoin()), isTrue);
      expect(ok.of<TaggerJoinAck>().single.accepted, isTrue);

      final bad = Wire();
      expect(hub.join('c2', bad.link, outbox('d2', now: now, sec: 'ff' * 16).buildJoin()), isFalse);
      expect(bad.of<TaggerJoinAck>().single.reason, 'bad_signature');

      clock += 3 * 60 * 1000;
      final late = outbox('d3', now: () => clock - 3 * 60 * 1000 - 1000).buildJoin();
      final w = Wire();
      expect(hub.join('c3', w.link, late), isFalse);
      expect(w.of<TaggerJoinAck>().single.reason, 'stale_ts');
      expect(discards, ['join_bad_signature', 'join_stale_ts']);
    });

    test('a replayed join is refused', () {
      final j = outbox('d1', now: now).buildJoin();
      expect(hub.join('c1', Wire().link, j), isTrue);
      final w = Wire();
      expect(hub.join('c2', w.link, j), isFalse);
      expect(w.of<TaggerJoinAck>().single.reason, 'replayed');
    });

    test('kick closes the socket and refuses the device', () {
      final w = Wire();
      hub.join('c1', w.link, outbox('d1', now: now).buildJoin());
      hub.kick('d1');
      expect(w.closed, isTrue);
      expect(w.of<TaggerLeave>().single.reason, 'kicked');
      final again = Wire();
      expect(hub.join('c2', again.link, outbox('d1', now: now).buildJoin()), isFalse);
      expect(again.of<TaggerJoinAck>().single.reason, 'kicked');
    });
  });

  group('events', () {
    test('the same event sent 3 times is ordered once and acked every time', () {
      final a = Wire(), b = Wire();
      final oa = outbox('d1', now: now), ob = outbox('d2', name: 'Biel', now: now);
      hub.join('c1', a.link, oa.buildJoin());
      hub.join('c2', b.link, ob.buildJoin());
      final ev = oa.create(TagEventKind.tagAdd, requestId: 'r1', tagId: 't1');
      for (var i = 0; i < 3; i++) {
        hub.ingest('c1', ev);
      }
      expect(hub.log, hasLength(1));
      expect(hub.hostSeq, 1);
      final acks = a.of<TagAck>();
      expect(acks, hasLength(3));
      expect(acks.map((x) => x.hostSeq).toSet(), {1});
      expect(acks.where((x) => x.duplicate), hasLength(2));
      expect(b.of<TagBroadcast>(), hasLength(1));
      expect(a.of<TagBroadcast>(), isEmpty);
    });

    test('hostSeq orders events across devices in arrival order', () {
      final oa = outbox('d1', now: now), ob = outbox('d2', now: now);
      hub.join('c1', Wire().link, oa.buildJoin());
      hub.join('c2', Wire().link, ob.buildJoin());
      final e1 = ob.create(TagEventKind.tagAdd, requestId: 'r', tagId: 'x');
      final e2 = oa.create(TagEventKind.tagAdd, requestId: 'r', tagId: 'y');
      hub.ingest('c2', e1);
      hub.ingest('c1', e2);
      expect(hub.log.map((e) => e.id), ['d2:1', 'd1:1']);
      expect(hub.log.map((e) => e.hostSeq), [1, 2]);
    });

    test('bad signature, tampered payload and spoofed device are discarded', () {
      final oa = outbox('d1', now: now);
      hub.join('c1', Wire().link, oa.buildJoin());
      final ev = oa.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't');
      final tampered = TagEvent.fromJson({...ev.toJson(), 'tagId': 'other'});
      hub.ingest('c1', tampered);
      final forged = outbox('d1', now: now, sec: 'aa' * 16).create(TagEventKind.tagAdd, requestId: 'r', tagId: 't');
      hub.ingest('c1', forged);
      final spoof = outbox('d9', now: now).create(TagEventKind.tagAdd, requestId: 'r', tagId: 't');
      hub.ingest('c1', spoof);
      hub.ingest('nobody', ev);
      expect(hub.log, isEmpty);
      expect(discards, ['event_bad_signature', 'event_bad_signature', 'event_wrong_device', 'event_not_joined']);
    });
  });

  group('ledger', () {
    TagEvent seq(TagEvent e, int n) => e.sequenced(n, 0);

    test('add is idempotent, first writer (lowest hostSeq) keeps authorship', () {
      final a = outbox('d1', name: 'Ana', now: now), b = outbox('d2', name: 'Biel', now: now);
      final ledger = TagLedger();
      ledger.apply(seq(b.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't'), 2));
      ledger.apply(seq(a.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't'), 1)); // arrives late
      final tags = ledger.tagsOf('r');
      expect(tags, hasLength(1));
      expect(tags['t']!.authorName, 'Ana');
      expect(tags['t']!.hostSeq, 1);
    });

    test('remove wins only with a higher hostSeq; a later add brings it back', () {
      final a = outbox('d1', now: now), b = outbox('d2', now: now);
      final ledger = TagLedger();
      ledger.apply(seq(a.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't'), 1));
      ledger.apply(seq(b.create(TagEventKind.tagRemove, requestId: 'r', tagId: 't'), 2));
      expect(ledger.hasTag('r', 't'), isFalse);
      ledger.apply(seq(a.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't'), 3));
      expect(ledger.hasTag('r', 't'), isTrue);
      // A remove ordered before the add does not remove it.
      final l2 = TagLedger();
      l2.apply(seq(b.create(TagEventKind.tagRemove, requestId: 'r', tagId: 't'), 1));
      l2.apply(seq(a.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't'), 2));
      expect(l2.hasTag('r', 't'), isTrue);
    });

    test('title is last-writer-wins by hostSeq and repeated events change nothing', () {
      final a = outbox('d1', now: now);
      final ledger = TagLedger();
      final t2 = seq(a.create(TagEventKind.clipTitle, requestId: 'r', title: 'second'), 2);
      expect(ledger.apply(t2), 'r');
      expect(ledger.apply(t2), isNull);
      ledger.apply(seq(a.create(TagEventKind.clipTitle, requestId: 'r', title: 'first'), 1));
      expect(ledger.titleOf('r')!.title, 'second');
      expect(ledger.length, 2);
    });

    test('clip id and request id of the same clip share state', () {
      final a = outbox('d1', now: now);
      final ledger = TagLedger();
      ledger.apply(seq(a.create(TagEventKind.tagAdd, requestId: 'r', clipId: 'c', tagId: 't'), 1));
      ledger.apply(seq(a.create(TagEventKind.tagRemove, clipId: 'c', tagId: 't'), 2));
      expect(ledger.hasTag('r', 't'), isFalse);
    });
  });

  group('reconnect', () {
    test('a client that saw hostSeq 2 gets only the delta; a different epoch gets everything', () {
      final oa = outbox('d1', now: now);
      hub.join('c1', Wire().link, oa.buildJoin());
      for (var i = 0; i < 5; i++) {
        hub.ingest('c1', oa.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't$i'));
      }
      expect(hub.hostSeq, 5);

      final ob = outbox('d2', now: now)..advance('e1', 2);
      final w = Wire();
      hub.join('c2', w.link, ob.buildJoin());
      final pages = w.of<TagSnapshot>();
      expect(pages.every((p) => p.delta), isTrue);
      expect(pages.expand((p) => p.events).map((e) => e.hostSeq), [3, 4, 5]);
      expect(pages, hasLength(2)); // pageSize 2
      expect(pages.map((p) => p.page), [0, 1]);

      final oc = outbox('d3', now: now)..advance('old-run', 4);
      final w2 = Wire();
      hub.join('c3', w2.link, oc.buildJoin());
      final full = w2.of<TagSnapshot>();
      expect(full.any((p) => p.delta), isFalse);
      expect(full.expand((p) => p.events), hasLength(5));
    });

    test('unacked events survive a restart (JSON) and resend is idempotent on the host', () {
      final o = outbox('d1', now: now);
      final ev = o.create(TagEventKind.tagAdd, requestId: 'r', tagId: 't');
      final restored = TaggerOutbox.fromJson(jsonDecode(jsonEncode(o.toJson())) as Json, secret: secret, nowMs: now);
      expect(restored.pending.single.id, ev.id);
      expect(restored.create(TagEventKind.tagAdd, requestId: 'r', tagId: 'u').id, 'd1:2');
      final w = Wire();
      hub.join('c1', w.link, restored.buildJoin());
      for (final e in restored.pending) {
        hub.ingest('c1', e);
        hub.ingest('c1', e);
      }
      expect(hub.log, hasLength(2));
      for (final a in w.of<TagAck>()) {
        restored.ack(a.id, a.hostSeq);
      }
      expect(restored.pending, isEmpty);
    });

    test('roster shows a dropped tagger as offline', () {
      hub.join('c1', Wire().link, outbox('d1', now: now).buildJoin());
      hub.disconnected('c1');
      expect(hub.roster.single.online, isFalse);
    });
  });
}
