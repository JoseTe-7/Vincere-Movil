import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/library/data/clip_meta.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

LibraryDatabase _db() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = LibraryDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

Future<void> _clip(LibraryDatabase db, String id, String sessionId) => db.addClip(
      ClipsCompanion.insert(
        id: id,
        sessionId: sessionId,
        requestedAt: DateTime(2026, 12, 1, 12),
        filePath: '/files/$id.mp4',
        sizeBytes: 1,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
    );

void main() {
  group('ClipMeta', () {
    test('round-trips through the link ids and ignores plain tags', () {
      const meta = ClipMeta(rating: ClipRating.favorite, playerId: 'p7');
      expect(meta.toLinkIds(), ['meta:rating:favorite', 'meta:player:p7']);
      expect(ClipMeta.fromLinkIds(['goal', ...meta.toLinkIds()]), meta);
      expect(ClipMeta.fromLinkIds(const ['goal']).isEmpty, isTrue);
      expect(ClipMeta.fromLinkIds(const ['meta:rating:nonsense']).rating, isNull);
    });

    test('merge lays the new fields over the old and keeps the rest', () {
      const a = ClipMeta(playerId: 'p1');
      expect(a.merge(const ClipMeta(rating: ClipRating.positive)), const ClipMeta(rating: ClipRating.positive, playerId: 'p1'));
      expect(a.merge(const ClipMeta(playerId: 'p2')).playerId, 'p2');
    });
  });

  group('in the library', () {
    test('rating and player are kept apart from the tags and survive a tag change', () async {
      final db = _db();
      final s = await db.createSession(name: 'S', type: SessionType.other);
      await _clip(db, 'a', s.id);
      await db.setClipTags('a', ['goal']);
      await db.setClipMeta('a', const ClipMeta(rating: ClipRating.positive, playerId: 'p7'));

      var entry = (await db.watchSessionClips(s.id).first).single;
      expect(entry.tagIds, ['goal']);
      expect(entry.meta, const ClipMeta(rating: ClipRating.positive, playerId: 'p7'));

      await db.setClipTags('a', ['save', 'meta:rating:negative']);
      entry = (await db.watchSessionClips(s.id).first).single;
      expect(entry.tagIds, ['save'], reason: 'a meta id passed as a tag is ignored');
      expect(entry.meta.rating, ClipRating.positive, reason: 'tags never touch the rating');

      await db.setClipMeta('a', ClipMeta.none);
      entry = (await db.allClipEntries()).single;
      expect(entry.meta.isEmpty, isTrue);
      expect(entry.tagIds, ['save']);
    });
  });
}
