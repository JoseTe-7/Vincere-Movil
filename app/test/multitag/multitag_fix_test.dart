import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:replay_protocol/replay_protocol.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/multitag/multitag_adapters.dart';
import 'package:vincere_handball/features/multitag/tagger_client.dart';
import 'package:vincere_handball/features/multitag/tagger_ports.dart';

const _secretA = '00112233445566778899aabbccddeeff';
const _secretB = 'ffeeddccbbaa99887766554433221100';

class _Store implements TaggerStateStore {
  String? json;
  @override
  String? read() => json;
  @override
  Future<void> write(String json) async => this.json = json;
}

class _NoSink implements TaggerSink {
  @override
  Future<void> applyRemote(TagEvent event, {required bool present, TagEvent? addedBy}) async {}
  @override
  Future<void> ownAcked(TagEvent event, int hostSeq) async {}
}

class _NoTransport implements TaggerTransport {
  @override
  bool get isConnected => false;
  @override
  Stream<bool> get connection => const Stream.empty();
  @override
  Stream<WsMessage> get messages => const Stream.empty();
  @override
  bool send(WsMessage message) => false;
}

void main() {
  const me = TaggerIdentity(deviceId: 'dA', name: 'Ana', role: 'headCoach');

  group('outbox per camera (M1)', () {
    TaggerClient clientFor(String secret, _Store store) => TaggerClient(
          transport: _NoTransport(),
          outbox: TaggerClient.restoreOutbox(secret: secret, identity: me, store: store),
          sink: _NoSink(),
          store: store,
          identity: () => me,
        );

    test('scanning another camera keeps the first camera pending events and restores them', () {
      final store = _Store();
      final a = clientFor(_secretA, store)..emitTag(add: true, clipKey: 'r1', tagId: 't1');
      expect(a.outbox.pending, hasLength(1));

      final b = clientFor(_secretB, store);
      expect(b.outbox.pending, isEmpty);
      b.emitTag(add: true, clipKey: 'r2', tagId: 't2');
      expect(b.outbox.pending.single.id, isNot(a.outbox.pending.single.id), reason: 'the sequence keeps counting');

      final json = jsonDecode(store.json!) as Map<String, Object?>;
      expect(json['fp'], TaggerClient.fingerprint(_secretB));
      expect((json['others']! as Map).keys, [TaggerClient.fingerprint(_secretA)]);

      // Back to the first camera: its queue is there; the second one is kept in turn.
      final a2 = clientFor(_secretA, store);
      expect(a2.outbox.pending.map((e) => e.requestId), ['r1']);
      a2.emitTag(add: true, clipKey: 'r1', tagId: 't3');
      final b2 = clientFor(_secretB, store);
      expect(b2.outbox.pending.map((e) => e.requestId), ['r2']);
    });

    test('a queue with nothing pending is not kept, and the legacy format still loads', () {
      final store = _Store();
      final a = clientFor(_secretA, store)..emitTag(add: true, clipKey: 'r1', tagId: 't1');
      final id = a.outbox.pending.single.id;
      a.outbox.ack(id, 1);
      store.json = jsonEncode({'fp': TaggerClient.fingerprint(_secretA), 'outbox': a.outbox.toJson()});
      clientFor(_secretB, store).emitTag(add: true, clipKey: 'r2', tagId: 't2');
      expect(jsonDecode(store.json!), isNot(contains('others')));

      final legacy = _Store()
        ..json = jsonEncode({'fp': TaggerClient.fingerprint(_secretA), 'outbox': a.outbox.toJson()});
      expect(TaggerClient.restoreOutbox(secret: _secretA, identity: me, store: legacy).nextSeq, a.outbox.nextSeq);
    });
  });

  group('unsaved remote writes (M2)', () {
    late LibraryDatabase db;
    late ProviderContainer container;
    late AppTaggerSink sink;

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      var n = 0;
      db = LibraryDatabase(NativeDatabase.memory(), newId: () => 'id${n++}');
      addTearDown(db.close);
      final sinkProvider = Provider<AppTaggerSink>((ref) => AppTaggerSink(ref, retryDelays: const [Duration(milliseconds: 1)]));
      container = ProviderContainer(overrides: [
        libraryEnabledProvider.overrideWithValue(true),
        libraryDatabaseProvider.overrideWithValue(db),
      ]);
      addTearDown(container.dispose);
      sink = container.read(sinkProvider);
    });

    TagEvent add(String requestId) => TagEvent(
          id: 'dB:1',
          kind: TagEventKind.tagAdd,
          ts: 1,
          authorName: 'Biel',
          authorRole: 'analyst',
          authorDeviceId: 'dB',
          requestId: requestId,
          tagId: 't',
        ).sequenced(1, 1);

    test('a tag whose clip never arrives is flagged, then saved by retryUnsaved once the clip exists', () async {
      await sink.applyRemote(add('r9'), present: true);
      expect(container.read(taggerUnsavedProvider), {'r9'});
      expect(sink.unsavedCount, 1);

      final s = await db.createSession(name: 's', type: SessionType.training);
      await db.addClip(ClipsCompanion.insert(
        id: 'c9',
        sessionId: s.id,
        requestId: const Value('r9'),
        requestedAt: DateTime(2026),
        filePath: '/c9.mp4',
        sizeBytes: 1,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ));
      await sink.retryUnsaved();
      expect(container.read(taggerUnsavedProvider), isEmpty);
      expect((await db.select(db.clipTags).get()).single.tagId, 't');
    });

    test('a retry that still finds no clip keeps it flagged', () async {
      await sink.applyRemote(add('r9'), present: true);
      await sink.retryUnsaved();
      expect(container.read(taggerUnsavedProvider), {'r9'});
    });
  });
}
