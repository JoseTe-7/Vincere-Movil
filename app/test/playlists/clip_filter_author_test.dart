import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/clip_meta.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/playlists/clip_filter.dart';

LibraryClip _clip(String id, {String? author, ClubRole? role, String? sessionAuthor}) {
  final at = DateTime(2026, 12, 1, 10);
  return LibraryClip(
    entry: ClipEntry(
      clip: ClipRow(
        id: id,
        sessionId: 's',
        requestedAt: at,
        filePath: '/c/$id.mp4',
        sizeBytes: 1,
        authorName: author,
        authorRole: role,
        createdAt: at,
        updatedAt: at,
      ),
      tagIds: const [],
      meta: ClipMeta.none,
    ),
    session: SessionRow(id: 's', name: 'S', type: SessionType.match, startedAt: at, author: sessionAuthor),
    teamId: null,
    labels: const [],
  );
}

void main() {
  final clips = [
    _clip('a', author: 'Ana Ruiz', role: ClubRole.headCoach, sessionAuthor: 'Luis'),
    _clip('b', sessionAuthor: 'Luis Gil · Analista táctico'),
    _clip('c'),
  ];
  List<String> ids(ClipFilter f) => f.apply(clips).map((c) => c.id).toList();

  test('author falls back to the session author, without its role suffix', () {
    expect(clips.map((c) => c.authorName), ['Ana Ruiz', 'Luis Gil', null]);
  });

  test('the author filter matches by name, case-insensitively, and combines with others', () {
    expect(ids(const ClipFilter(authors: {'ana ruiz'})), ['a']);
    expect(ids(const ClipFilter(authors: {'Luis Gil', 'Ana Ruiz'})), ['a', 'b']);
    expect(ids(const ClipFilter(authors: {'Nadie'})), isEmpty);
    expect(ids(const ClipFilter(authors: {'Ana Ruiz'}, sessionIds: {'x'})), isEmpty);
  });

  test('the author group counts as an active filter', () {
    const f = ClipFilter(authors: {'Ana Ruiz'});
    expect(f.isEmpty, isFalse);
    expect(f.activeCount, 1);
    expect(f.copyWith(authors: const {}).isEmpty, isTrue);
  });
}
