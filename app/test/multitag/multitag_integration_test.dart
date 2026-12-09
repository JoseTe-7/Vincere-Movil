import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:replay_protocol/replay_protocol.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/author_stamp.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/multitag/tagger_client.dart';
import 'package:vincere_handball/features/multitag/tagger_ports.dart';

const _secret = '00112233445566778899aabbccddeeff';

/// A client's channel to an in-memory [TaggerHub], like a SessionLink to the Camera's socket.
class _Wire implements TaggerTransport {
  _Wire(this.hub, this.connId);

  TaggerHub hub;
  final String connId;
  final _conn = StreamController<bool>.broadcast();
  final _msgs = StreamController<WsMessage>.broadcast();
  bool closed = false;
  @override
  bool isConnected = false;

  @override
  Stream<bool> get connection => _conn.stream;
  @override
  Stream<WsMessage> get messages => _msgs.stream;

  @override
  bool send(WsMessage m) {
    if (!isConnected) return false;
    switch (m) {
      case TaggerJoin():
        hub.join(connId, TaggerPeerLink(send: (r) => scheduleMicrotask(() => _msgs.add(r)), close: () => closed = true), m);
      case TagEventMsg(:final event):
        hub.ingest(connId, event);
      case TaggerLeave():
        hub.leave(connId);
      default:
    }
    return true;
  }

  Future<void> up() async {
    isConnected = true;
    _conn.add(true);
    await _settle();
  }

  Future<void> down() async {
    isConnected = false;
    hub.disconnected(connId);
    _conn.add(false);
    await _settle();
  }
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

class _DbSink implements TaggerSink {
  _DbSink(this.db, this.clipId);

  final LibraryDatabase db;
  final String clipId;
  final applied = <String>[];

  @override
  Future<void> applyRemote(TagEvent e, {required bool present, TagEvent? addedBy}) async {
    applied.add('${e.id}:${present ? '+' : '-'}');
    final by = addedBy ?? e;
    if (present) {
      await db.applyRemoteTagAdd(
        clipId,
        e.tagId!,
        author: AuthorStamp(name: by.authorName, role: ClubRole.parse(by.authorRole), deviceId: by.authorDeviceId),
        eventId: by.id,
        hostSeq: by.hostSeq!,
      );
    } else {
      await db.applyRemoteTagRemove(clipId, e.tagId!, hostSeq: e.hostSeq!);
    }
  }

  @override
  Future<void> ownAcked(TagEvent e, int hostSeq) async {}
}

class _Store implements TaggerStateStore {
  String? json;
  @override
  String? read() => json;
  @override
  Future<void> write(String json) async => this.json = json;
}

void main() {
  late TaggerHub hub;
  late List<String> discards;
  late LibraryDatabase dbA;
  late LibraryDatabase dbB;

  Future<LibraryDatabase> db() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    var n = 0;
    final d = LibraryDatabase(NativeDatabase.memory(), newId: () => 'id${n++}');
    final session = await d.createSession(name: 's', type: SessionType.training);
    addTearDown(d.close);
    await d.addClip(ClipsCompanion.insert(
      id: 'c1',
      sessionId: session.id,
      requestId: const Value('r'),
      requestedAt: DateTime(2026),
      filePath: '/c1.mp4',
      sizeBytes: 1,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ));
    return d;
  }

  (TaggerClient, _Wire, _DbSink) peer(String id, String name, LibraryDatabase d, {String secret = _secret}) {
    final wire = _Wire(hub, 'conn-$id');
    final identity = TaggerIdentity(deviceId: id, name: name, role: 'analyst');
    final store = _Store();
    final sink = _DbSink(d, 'c1');
    final client = TaggerClient(
      transport: wire,
      outbox: TaggerClient.restoreOutbox(secret: secret, identity: identity, store: store),
      sink: sink,
      store: store,
      identity: () => identity,
      resendDelay: (_) => const Duration(milliseconds: 10),
    )..start();
    addTearDown(client.dispose);
    return (client, wire, sink);
  }

  Future<List<ClipTagRow>> rows(LibraryDatabase d) => (d.select(d.clipTags)..where((t) => t.tagId.equals('t1'))).get();

  setUp(() async {
    discards = [];
    hub = TaggerHub(secret: _secret, onDiscard: (r, d) => discards.add(r));
    dbA = await db();
    dbB = await db();
  });

  test('a tag from A reaches B with A as author; the event repeated 3 times stays one row', () async {
    final (a, wa, _) = peer('dA', 'Ana', dbA);
    final (_, wb, sinkB) = peer('dB', 'Biel', dbB);
    await wa.up();
    await wb.up();
    final e = a.emitTag(add: true, clipKey: 'r', tagId: 't1');
    await _settle();
    for (var i = 0; i < 2; i++) {
      wa.send(TagEventMsg(event: a.outbox.pending.isEmpty ? e : a.outbox.pending.first));
    }
    await _settle();
    expect(hub.log, hasLength(1));
    expect(a.state.pending, 0);
    expect(sinkB.applied, ['dA:1:+']);
    final r = await rows(dbB);
    expect(r, hasLength(1));
    expect((r.single.authorName, r.single.authorRole, r.single.authorDeviceId, r.single.hostSeq), ('Ana', ClubRole.analyst, 'dA', 1));
    expect(hub.roster.map((i) => i.name), ['Ana', 'Biel']);
  });

  test('both add the same tag: the lowest hostSeq is the author on every device; a later remove wins', () async {
    final (a, wa, sinkA) = peer('dA', 'Ana', dbA);
    final (b, wb, _) = peer('dB', 'Biel', dbB);
    await wa.up();
    await wb.up();
    a.emitTag(add: true, clipKey: 'r', tagId: 't1');
    b.emitTag(add: true, clipKey: 'r', tagId: 't1');
    await _settle();
    expect(hub.log.map((e) => e.hostSeq), [1, 2]);
    // A saw B's add after its own: its row keeps the first writer.
    expect(sinkA.applied, ['dB:1:+']);
    b.emitTag(add: false, clipKey: 'r', tagId: 't1');
    await _settle();
    expect(await rows(dbA), isEmpty);
  });

  test('a wrong secret is rejected and logged; a kicked tagger is closed and refused', () async {
    final (bad, wbad, _) = peer('dX', 'Eve', dbA, secret: 'ff' * 16);
    await wbad.up();
    expect(bad.state.phase, TaggerPhase.rejected);
    expect(discards, contains('join_bad_signature'));
    final (b, wb, _) = peer('dB', 'Biel', dbB);
    await wb.up();
    expect(b.state.phase, TaggerPhase.joined);
    hub.kick('dB');
    await _settle();
    expect(wb.closed, isTrue);
    expect(b.state.phase, TaggerPhase.kicked);
    expect(hub.isBanned('dB'), isTrue);
  });

  test('B reconnects after missing events: it gets only the delta, ordered by hostSeq', () async {
    final (a, wa, _) = peer('dA', 'Ana', dbA);
    final (b, wb, sinkB) = peer('dB', 'Biel', dbB);
    await wa.up();
    await wb.up();
    a.emitTag(add: true, clipKey: 'r', tagId: 't1');
    await _settle();
    await wb.down();
    expect(b.state.phase, TaggerPhase.offline);
    a.emitTag(add: true, clipKey: 'r', tagId: 't2');
    a.emitTag(add: false, clipKey: 'r', tagId: 't2');
    await _settle();
    // B queued its own tag while offline: it is sent after the rejoin.
    b.emitTag(add: true, clipKey: 'r', tagId: 't3');
    expect(b.state.pending, 1);
    await wb.up();
    await _settle();
    expect(sinkB.applied, ['dA:1:+', 'dA:2:+', 'dA:3:-']);
    expect(b.state.pending, 0);
    expect(hub.log.map((e) => e.id), ['dA:1', 'dA:2', 'dA:3', 'dB:1']);
    expect(hub.log.map((e) => e.hostSeq), [1, 2, 3, 4]);
  });

  group('three taggers', () {
    late LibraryDatabase dbC;
    setUp(() async => dbC = await db());

    test('everyone converges: same authors, same rows, no duplicates, whoever tagged first', () async {
      final (a, wa, sinkA) = peer('dA', 'Ana', dbA);
      final (b, wb, sinkB) = peer('dB', 'Biel', dbB);
      final (c, wc, sinkC) = peer('dC', 'Carla', dbC);
      await wa.up();
      await wb.up();
      await wc.up();
      a.emitTag(add: true, clipKey: 'r', tagId: 't1');
      b.emitTag(add: true, clipKey: 'r', tagId: 't1');
      c.emitTag(add: true, clipKey: 'r', tagId: 't1');
      await _settle();
      expect(hub.log.map((e) => e.id), ['dA:1', 'dB:1', 'dC:1']);
      // The author of the shared tag is the first writer in the host's order, on every device.
      for (final d in [dbB, dbC]) {
        final r = await rows(d);
        expect(r, hasLength(1));
        expect((r.single.authorName, r.single.authorDeviceId, r.single.hostSeq), ('Ana', 'dA', 1));
      }
      expect(sinkA.applied, ['dB:1:+', 'dC:1:+']);
      expect(sinkB.applied, ['dA:1:+', 'dC:1:+']);
      expect(sinkC.applied, ['dA:1:+', 'dB:1:+']);
      c.emitTag(add: false, clipKey: 'r', tagId: 't1');
      await _settle();
      for (final d in [dbA, dbB]) {
        // C removed it on its own device (the real app does that locally).

        expect(await rows(d), isEmpty);
      }
      expect([a, b, c].map((x) => x.state.pending), [0, 0, 0]);
    });

    test('a tagger offline for a while loses nothing: queued events go out once, others catch up', () async {
      final (a, wa, _) = peer('dA', 'Ana', dbA);
      final (b, wb, sinkB) = peer('dB', 'Biel', dbB);
      final (c, wc, sinkC) = peer('dC', 'Carla', dbC);
      await wa.up();
      await wb.up();
      await wc.up();
      await wc.down();
      for (var i = 0; i < 5; i++) {
        a.emitTag(add: true, clipKey: 'r', tagId: 'a$i');
      }
      c.emitTag(add: true, clipKey: 'r', tagId: 'c1');
      c.emitTag(add: true, clipKey: 'r', tagId: 'c2');
      expect(c.state.pending, 2);
      await _settle();
      await wc.up();
      await _settle();
      await _settle();
      expect(hub.log.where((e) => e.authorDeviceId == 'dC').map((e) => e.id), ['dC:1', 'dC:2']);
      expect(hub.log, hasLength(7));
      expect(c.state.pending, 0);
      expect(sinkC.applied.where((x) => x.startsWith('dA')), hasLength(5));
      expect(sinkB.applied.where((x) => x.startsWith('dC')), ['dC:1:+', 'dC:2:+']);
      expect(b.state.phase, TaggerPhase.joined);
      expect(a.state.pending, 0);
    });

    test('the host restarts (new run): clients rejoin the new epoch and their queued tags are delivered', () async {
      final (a, wa, _) = peer('dA', 'Ana', dbA);
      final (b, wb, sinkB) = peer('dB', 'Biel', dbB);
      await wa.up();
      await wb.up();
      a.emitTag(add: true, clipKey: 'r', tagId: 't1');
      await _settle();
      // Camera process restarts with the same QR secret but an empty log.
      await wa.down();
      await wb.down();
      final fresh = TaggerHub(secret: _secret, onDiscard: (r, d) => discards.add(r));
      wa.hub = fresh;
      wb.hub = fresh;
      a.emitTag(add: true, clipKey: 'r', tagId: 't2');
      await wa.up();
      await wb.up();
      await _settle();
      await _settle();
      expect(fresh.log.map((e) => e.id), ['dA:2']);
      expect(fresh.log.single.hostSeq, 1);
      expect(sinkB.applied, ['dA:1:+', 'dA:2:+']);
      expect(a.state.pending, 0);
    });

    test('the queue survives an app restart and is sent with the same ids', () async {
      final identity = const TaggerIdentity(deviceId: 'dA', name: 'Ana', role: 'analyst');
      final store = _Store();
      final wire = _Wire(hub, 'conn-restart');
      final first = TaggerClient(
        transport: wire,
        outbox: TaggerClient.restoreOutbox(secret: _secret, identity: identity, store: store),
        sink: _DbSink(dbA, 'c1'),
        store: store,
        identity: () => identity,
        resendDelay: (_) => const Duration(milliseconds: 10),
      )..start();
      first.emitTag(add: true, clipKey: 'r', tagId: 't1'); // Offline: queued and saved.
      await _settle();
      await first.dispose();
      final wire2 = _Wire(hub, 'conn-restart-2');
      final second = TaggerClient(
        transport: wire2,
        outbox: TaggerClient.restoreOutbox(secret: _secret, identity: identity, store: store),
        sink: _DbSink(dbA, 'c1'),
        store: store,
        identity: () => identity,
        resendDelay: (_) => const Duration(milliseconds: 10),
      )..start();
      addTearDown(second.dispose);
      expect(second.state.pending, 1);
      await wire2.up();
      await _settle();
      expect(hub.log.map((e) => e.id), ['dA:1']);
      second.emitTag(add: true, clipKey: 'r', tagId: 't2');
      await _settle();
      expect(hub.log.map((e) => e.id), ['dA:1', 'dA:2']);
    });

    test('a client with the wrong key never gets events or lands anything in the log', () async {
      final (a, wa, _) = peer('dA', 'Ana', dbA);
      final (eve, weve, sinkEve) = peer('dX', 'Eve', dbC, secret: 'ee' * 16);
      await wa.up();
      await weve.up();
      expect(eve.state.phase, TaggerPhase.rejected);
      eve.emitTag(add: true, clipKey: 'r', tagId: 'evil');
      a.emitTag(add: true, clipKey: 'r', tagId: 't1');
      await _settle();
      expect(hub.log.map((e) => e.id), ['dA:1']);
      expect(sinkEve.applied, isEmpty);
      expect(hub.roster.map((t) => t.deviceId), ['dA']);
    });
  });
}
