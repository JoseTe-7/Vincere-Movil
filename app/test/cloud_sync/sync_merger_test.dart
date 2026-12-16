import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_envelope.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_json.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_merger.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_record.dart';

SyncRecord rec(String id, int at, {String device = 'a', bool deleted = false, Map<String, Object?> data = const {}}) =>
    SyncRecord(id: id, deviceId: device, updatedAt: at, deletedAt: deleted ? at : null, data: data);

Map<String, SyncRecord> byId(List<SyncRecord> records) => {for (final r in records) r.id: r};

String text(Map<String, SyncRecord> m) => canonicalJson(SyncEnvelope(file: 'f', collections: {'c': m}).content);

void main() {
  group('merger', () {
    SyncRecord one(SyncRecord a, SyncRecord b) => SyncMerger.merge(byId([a]), byId([b]))[a.id]!;

    test('the newer record wins and unrelated ones are all kept', () {
      expect(one(rec('x', 1, data: {'n': 1}), rec('x', 2, data: {'n': 2})).data, {'n': 2});
      expect(SyncMerger.merge(byId([rec('a', 1)]), byId([rec('b', 1)])).keys, unorderedEquals(['a', 'b']));
    });

    test('ties: tombstone first, then the greater device id', () {
      expect(one(rec('x', 5, device: 'z'), rec('x', 5, device: 'a', deleted: true)).isDeleted, isTrue);
      expect(one(rec('x', 5, device: 'a', data: {'n': 1}), rec('x', 5, device: 'b', data: {'n': 2})).data, {'n': 2});
    });

    test('a newer edit brings back a deleted record', () {
      expect(one(rec('x', 5, deleted: true), rec('x', 6)).isDeleted, isFalse);
    });

    test('commutative and idempotent on random sets', () {
      final random = Random(7);
      Map<String, SyncRecord> set() => byId([
            for (var i = 0; i < 40; i++)
              rec('r${random.nextInt(30)}', random.nextInt(4),
                  device: 'd${random.nextInt(3)}',
                  deleted: random.nextInt(4) == 0,
                  data: {'n': random.nextInt(3), if (random.nextBool()) 'extra': 1}),
          ]);
      for (var i = 0; i < 50; i++) {
        final a = set(), b = set();
        final ab = SyncMerger.merge(a, b);
        expect(text(ab), text(SyncMerger.merge(b, a)));
        expect(text(SyncMerger.merge(ab, ab)), text(ab));
        expect(text(SyncMerger.merge(ab, b)), text(ab));
      }
    });

    test('keeps data fields only the loser knows', () {
      final merged = one(rec('x', 1, data: {'n': 1, 'future': true}), rec('x', 2, data: {'n': 2}));
      expect(merged.data, {'n': 2, 'future': true});
    });

    test('a clock running ahead is cut to server time plus five minutes', () {
      const now = 1000000;
      final clamped = SyncMerger.clampFuture(byId([rec('x', now + 86400000, deleted: true)]), now)['x']!;
      expect(clamped.updatedAt, now + 300000);
      expect(clamped.deletedAt, now + 300000);
      expect(SyncMerger.clampFuture(byId([rec('y', now)]), now)['y']!.updatedAt, now);
    });

    test('tombstones are forgotten after 180 days', () {
      final now = DateTime(2026, 12, 1).millisecondsSinceEpoch;
      final old = now - const Duration(days: 181).inMilliseconds;
      final left = SyncMerger.dropExpired(byId([rec('old', old, deleted: true), rec('new', now, deleted: true), rec('live', old)]), now);
      expect(left.keys, unorderedEquals(['new', 'live']));
    });

    test('a deleted session with a live clip comes back', () {
      final merged = reviveParents({
        'sessions': byId([rec('s', 10, deleted: true, data: {'name': 'S'})]),
        'clips': byId([rec('c', 5, data: {'sessionId': 's'})]),
      }, nowMs: 20, deviceId: 'me');
      expect(merged['sessions']!['s']!.isDeleted, isFalse);
      expect(merged['sessions']!['s']!.data, {'name': 'S'});
      final players = reviveParents({
        'teams': byId([rec('t', 10, deleted: true, data: {'name': 'T'})]),
        'players': byId([rec('p', 5, data: {'teamId': 't'})]),
      }, nowMs: 20, deviceId: 'me');
      expect(players['teams']!['t']!.isDeleted, isTrue, reason: 'older than the deletion');
    });
  });

  group('envelope', () {
    String file(Map<String, Object?> patch) => jsonEncode({
          'format': 'vincerehandball.sync',
          'file': 'tag_templates',
          'schemaVersion': 1,
          'collections': <String, Object?>{},
          ...patch,
        });

    SyncFormatProblem problem(String content) {
      try {
        SyncEnvelope.decode(content, 'tag_templates.json');
      } on SyncFormatException catch (e) {
        return e.problem;
      }
      fail('accepted $content');
    }

    test('unknown fields, records and collections survive a round trip', () {
      final source = file({
        'future': {'a': 1},
        'collections': {
          'mystery': [
            {'id': 'm', 'updatedAt': 3, 'deletedAt': null, 'deviceId': 'd', 'data': {'z': 'ñandú'}, 'flag': 9},
          ],
        },
      });
      final encoded = SyncEnvelope.decode(source, 'tag_templates.json')
          .encode(deviceId: 'me', writtenAt: DateTime.utc(2026));
      expect(encoded.codeUnits.every((c) => c < 128), isTrue);
      final back = jsonDecode(encoded) as Map<String, dynamic>;
      expect(back['future'], {'a': 1});
      final record = ((back['collections'] as Map)['mystery'] as List).single as Map;
      expect((record['flag'], (record['data'] as Map)['z']), (9, 'ñandú'));
    });

    test('corrupt, foreign and newer files are refused', () {
      for (final bad in [
        'nope',
        '[]',
        file({'format': 'other'}),
        file({'file': 'sessions_index'}),
        file({'collections': 3}),
        file({'collections': {'c': [{'updatedAt': 1}]}}),
        file({'collections': {'c': [{'id': 'x', 'updatedAt': 'soon'}]}}),
      ]) {
        expect(problem(bad), SyncFormatProblem.corrupt, reason: bad);
      }
      expect(problem(file({'schemaVersion': 2})), SyncFormatProblem.newerVersion);
    });
  });
}
