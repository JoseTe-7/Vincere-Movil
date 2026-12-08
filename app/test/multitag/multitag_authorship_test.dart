import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:replay_protocol/replay_protocol.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/author_stamp.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/multitag/tagger_client.dart';
import 'package:vincere_handball/features/multitag/tagger_ports.dart';

const secret = '00112233445566778899aabbccddeeff';

LibraryDatabase _db() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  var n = 0;
  final db = LibraryDatabase(NativeDatabase.memory(), newId: () => 'id${n++}');
  addTearDown(db.close);
  return db;
}

Future<void> _clip(LibraryDatabase db, String id, String sessionId, {String? requestId}) => db.addClip(
      ClipsCompanion.insert(
        id: id,
        sessionId: sessionId,
        requestId: Value(requestId),
        requestedAt: DateTime(2026, 10, 30, 12),
        filePath: '/files/$id.mp4',
        sizeBytes: 100,
        createdAt: DateTime(2026, 10, 30),
        updatedAt: DateTime(2026, 10, 30),
      ),
    );

const ana = AuthorStamp(name: 'Ana', role: ClubRole.headCoach, deviceId: 'dA');
const biel = AuthorStamp(name: 'Biel', role: ClubRole.analyst, deviceId: 'dB');

class _Sink implements TaggerSink {
  final applied = <String>[];
  final acked = <String>[];

  @override
  Future<void> applyRemote(TagEvent event, {required bool present, TagEvent? addedBy}) async =>
      applied.add('${event.id}:${event.tagId}:$present');

  @override
  Future<void> ownAcked(TagEvent event, int hostSeq) async => acked.add('${event.id}@$hostSeq');
}

class _Store implements TaggerStateStore {
  String? json;

  @override
  String? read() => json;

  @override
  Future<void> write(String json) async => this.json = json;
}

class _Transport implements TaggerTransport {
  final sent = <WsMessage>[];
  final _conn = StreamController<bool>.broadcast();
  final _msgs = StreamController<WsMessage>.broadcast();
  @override
  bool isConnected = false;

  @override
  Stream<bool> get connection => _conn.stream;

  @override
  Stream<WsMessage> get messages => _msgs.stream;

  @override
  bool send(WsMessage message) {
    sent.add(message);
    return true;
  }

  Future<void> up() async {
    isConnected = true;
    _conn.add(true);
    await pump();
  }

  Future<void> down() async {
    isConnected = false;
    _conn.add(false);
    await pump();
  }

  Future<void> receive(WsMessage m) async {
    _msgs.add(m);
    await pump();
  }

  static Future<void> pump() => Future<void>.delayed(Duration.zero);
}

void main() {
  group('library authorship', () {
    test('own tags are stamped, existing ones keep their author', () async {
      final db = _db();
      final s = await db.createSession(name: 's', type: SessionType.training);
      await _clip(db, 'c1', s.id, requestId: 'r1');
      await db.setClipTags('c1', ['t1'], author: ana);
      await db.setClipTags('c1', ['t1', 't2'], author: biel);
      final rows = {for (final r in await db.select(db.clipTags).get()) r.tagId: r};
      expect(rows['t1']!.authorName, 'Ana');
      expect(rows['t1']!.authorRole, ClubRole.headCoach);
      expect(rows['t1']!.authorDeviceId, 'dA');
      expect(rows['t2']!.authorName, 'Biel');
    });

    test('a remote add replayed 3 times is one row, the lowest hostSeq is the author', () async {
      final db = _db();
      final s = await db.createSession(name: 's', type: SessionType.training);
      await _clip(db, 'c1', s.id, requestId: 'r1');
      for (var i = 0; i < 3; i++) {
        await db.applyRemoteTagAdd('c1', 't', author: biel, eventId: 'dB:1', hostSeq: 5);
      }
      await db.applyRemoteTagAdd('c1', 't', author: ana, eventId: 'dA:1', hostSeq: 2);
      await db.applyRemoteTagAdd('c1', 't', author: biel, eventId: 'dB:9', hostSeq: 9);
      final rows = await db.select(db.clipTags).get();
      expect(rows, hasLength(1));
      expect(rows.single.authorName, 'Ana');
      expect(rows.single.eventId, 'dA:1');
      expect(rows.single.hostSeq, 2);
    });

    test('a remote add replaces the stamp of an untracked local row; a remove needs a higher hostSeq', () async {
      final db = _db();
      final s = await db.createSession(name: 's', type: SessionType.training);
      await _clip(db, 'c1', s.id, requestId: 'r1');
      await db.setClipTags('c1', ['t'], author: ana); // local row without hostSeq
      await db.applyRemoteTagAdd('c1', 't', author: biel, eventId: 'dB:1', hostSeq: 4);
      expect((await db.select(db.clipTags).get()).single.authorName, 'Biel');
      await db.applyRemoteTagRemove('c1', 't', hostSeq: 3);
      expect(await db.select(db.clipTags).get(), hasLength(1));
      await db.applyRemoteTagRemove('c1', 't', hostSeq: 6);
      expect(await db.select(db.clipTags).get(), isEmpty);
    });

    test('stampTagEvent records the id and order of an own tag once', () async {
      final db = _db();
      final s = await db.createSession(name: 's', type: SessionType.training);
      await _clip(db, 'c1', s.id);
      await db.setClipTags('c1', ['t'], author: ana);
      await db.stampTagEvent('c1', 't', eventId: 'dA:1', hostSeq: 7);
      await db.stampTagEvent('c1', 't', eventId: 'dA:2', hostSeq: 8);
      final row = (await db.select(db.clipTags).get()).single;
      expect((row.eventId, row.hostSeq), ('dA:1', 7));
    });
  });

  group('TaggerClient', () {
    late _Transport transport;
    late _Sink sink;
    late _Store store;
    late TaggerClient client;
    const me = TaggerIdentity(deviceId: 'dA', name: 'Ana', role: 'headCoach');

    TaggerClient make() => TaggerClient(
          transport: transport,
          outbox: TaggerClient.restoreOutbox(secret: secret, identity: me, store: store),
          sink: sink,
          store: store,
          identity: () => me,
          resendDelay: (_) => const Duration(milliseconds: 5),
        )..start();

    setUp(() {
      transport = _Transport();
      sink = _Sink();
      store = _Store();
      client = make();
      addTearDown(client.dispose);
    });

    TagEvent remote(String id, int seq, String tag, {bool add = true}) =>
        TagEvent(
          id: id,
          kind: add ? TagEventKind.tagAdd : TagEventKind.tagRemove,
          ts: 1,
          authorName: 'Biel',
          authorDeviceId: TagEvent.deviceOfEventId(id),
          requestId: 'r',
          tagId: tag,
        ).sequenced(seq, 1);

    test('joins on connect, queues while offline and sends after the join is accepted', () async {
      client.emitTag(add: true, clipKey: 'r', tagId: 't1'); // no host yet
      expect(client.state.pending, 1);
      await transport.up();
      expect(transport.sent.whereType<TaggerJoin>(), hasLength(1));
      expect(transport.sent.whereType<TagEventMsg>(), isEmpty);
      await transport.receive(const TaggerJoinAck(accepted: true, epoch: 'e1', hostSeq: 0));
      expect(client.state.phase, TaggerPhase.joined);
      final sent = transport.sent.whereType<TagEventMsg>().single.event;
      expect(sent.id, 'dA:1');
      await transport.receive(const TagAck(id: 'dA:1', hostSeq: 1));
      expect(client.state.pending, 0);
      expect(sink.acked, ['dA:1@1']);
    });

    test('unacked events are resent until the ack arrives', () async {
      await transport.up();
      await transport.receive(const TaggerJoinAck(accepted: true, epoch: 'e1'));
      client.emitTag(add: true, clipKey: 'r', tagId: 't1');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(transport.sent.whereType<TagEventMsg>().length, greaterThan(1));
      await transport.receive(const TagAck(id: 'dA:1', hostSeq: 1));
      final n = transport.sent.whereType<TagEventMsg>().length;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(transport.sent.whereType<TagEventMsg>().length, n);
    });

    test('a broadcast repeated 3 times is applied once; own events are never applied back', () async {
      await transport.up();
      await transport.receive(const TaggerJoinAck(accepted: true, epoch: 'e1'));
      final b = remote('dB:1', 1, 't');
      for (var i = 0; i < 3; i++) {
        await transport.receive(TagBroadcast(event: b));
      }
      await transport.receive(TagBroadcast(event: remote('dA:5', 2, 'mine')));
      expect(sink.applied, ['dB:1:t:true']);
    });

    test('reconnect sends lastEpoch and lastHostSeq; the delta is applied; a title loses to a newer one', () async {
      await transport.up();
      await transport.receive(const TaggerJoinAck(accepted: true, epoch: 'e1'));
      await transport.receive(TagBroadcast(event: remote('dB:1', 3, 't')));
      await transport.down();
      expect(client.state.phase, TaggerPhase.offline);
      await transport.up();
      final join = transport.sent.whereType<TaggerJoin>().last;
      expect((join.lastEpoch, join.lastHostSeq), ('e1', 3));
      await transport.receive(const TaggerJoinAck(accepted: true, epoch: 'e1', hostSeq: 5));
      await transport.receive(TagSnapshot(
        epoch: 'e1',
        hostSeq: 5,
        delta: true,
        page: 0,
        pages: 1,
        events: [remote('dB:2', 4, 'u'), remote('dB:3', 5, 'u', add: false)],
      ));
      expect(sink.applied, ['dB:1:t:true', 'dB:2:u:true', 'dB:3:u:false']);
      expect(jsonDecode(store.json!)['outbox']['lastHostSeq'], 5);
    });

    test('a rejected join stops with the reason; a kick is reported', () async {
      await transport.up();
      await transport.receive(const TaggerJoinAck(accepted: false, reason: 'bad_signature'));
      expect((client.state.phase, client.state.reason), (TaggerPhase.rejected, 'bad_signature'));
      await transport.receive(const TaggerLeave(reason: 'kicked'));
      expect(client.state.phase, TaggerPhase.kicked);
    });

    test('a new secret drops the queued events but keeps counting the sequence', () async {
      client.emitTag(add: true, clipKey: 'r', tagId: 't1');
      final other = TaggerClient.restoreOutbox(secret: 'ff' * 16, identity: me, store: store);
      expect(other.pending, isEmpty);
      expect(other.nextSeq, 2);
    });
  });
}
