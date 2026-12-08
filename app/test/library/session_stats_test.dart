import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/library/data/clip_meta.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/presentation/session_stats.dart';

ClipEntry _entry(String id, List<String> tags, {ClipRating? rating, String? player}) {
  final at = DateTime(2026, 12, 1, 10);
  return ClipEntry(
    clip: ClipRow(id: id, sessionId: 's', requestedAt: at, filePath: '/$id.mp4', sizeBytes: 1, createdAt: at, updatedAt: at),
    tagIds: tags,
    meta: ClipMeta(rating: rating, playerId: player),
  );
}

void main() {
  test('counts clips per tag, per player and per rating', () {
    final stats = computeSessionStats([
      _entry('1', ['goal'], rating: ClipRating.positive, player: 'p7'),
      _entry('2', ['goal', 'counter'], rating: ClipRating.favorite, player: 'p7'),
      _entry('3', ['turnover'], rating: ClipRating.negative, player: 'p9'),
      _entry('4', const []),
    ]);
    expect(stats.total, 4);
    expect(stats.byTag, {'goal': 2, 'counter': 1, 'turnover': 1});
    expect(stats.byPlayer, {'p7': 2, 'p9': 1});
    expect(stats.positive, 1);
    expect(stats.negative, 1);
    expect(stats.favorite, 1);
    expect(stats.untagged, 1);
    expect(stats.withoutPlayer, 1);
    expect(stats.unrated, 1);
  });

  test('an empty session has empty counters', () {
    final stats = computeSessionStats(const []);
    expect(stats.total, 0);
    expect(stats.byTag, isEmpty);
    expect(stats.positive + stats.negative + stats.favorite, 0);
  });
}
