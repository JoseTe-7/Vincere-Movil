import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/library/data/clip_meta.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/playlists/clip_filter.dart';

LibraryClip _clip(
  String id,
  String sessionId, {
  String? template,
  ClipRating? rating,
  String? title,
  String? notes,
  String? player,
  int? number,
  List<String> labels = const [],
}) {
  final at = DateTime(2026, 12, 1, 10);
  return LibraryClip(
    entry: ClipEntry(
      clip: ClipRow(
        id: id,
        sessionId: sessionId,
        requestedAt: at,
        filePath: '/c/$id.mp4',
        sizeBytes: 1,
        title: title,
        notes: notes,
        createdAt: at,
        updatedAt: at,
      ),
      tagIds: const [],
      meta: ClipMeta(rating: rating),
    ),
    session: SessionRow(id: sessionId, name: 'Sesión $sessionId', type: SessionType.match, startedAt: at, templateId: template),
    teamId: null,
    labels: labels,
    playerName: player,
    playerNumber: number,
  );
}

void main() {
  final clips = [
    _clip('a', 's1', template: 'f1', rating: ClipRating.positive, title: 'Contraataque', player: 'Ana', number: 7, labels: ['Ataque']),
    _clip('b', 's1', template: 'f1', rating: ClipRating.favorite, notes: 'Mala defensa 6:0', player: 'Luis', number: 10),
    _clip('c', 's2', template: 'f2', rating: ClipRating.negative, labels: ['Pérdida']),
    _clip('d', 's2'),
  ];
  List<String> ids(ClipFilter f) => f.apply(clips).map((c) => c.id).toList();

  test('instant search covers clip name, notes, player name and number', () {
    expect(ids(const ClipFilter(text: 'contra')), ['a']);
    expect(ids(const ClipFilter(text: 'defensa')), ['b']);
    expect(ids(const ClipFilter(text: 'luis')), ['b']);
    expect(ids(const ClipFilter(text: '7')), ['a']);
    expect(ids(const ClipFilter(text: 'pérdida')), ['c']);
  });

  test('session, folder and rating filters combine', () {
    expect(ids(const ClipFilter(sessionIds: {'s1'})), ['a', 'b']);
    expect(ids(const ClipFilter(templateIds: {'f2'})), ['c']);
    expect(ids(const ClipFilter(ratings: {ClipRating.positive, ClipRating.favorite})), ['a', 'b']);
    expect(ids(const ClipFilter(sessionIds: {'s1'}, ratings: {ClipRating.favorite})), ['b']);
    expect(ids(const ClipFilter(players: {'ana'})), ['a']);
  });

  test('activeCount and isEmpty reflect every group', () {
    expect(const ClipFilter().isEmpty, isTrue);
    const f = ClipFilter(text: 'x', ratings: {ClipRating.positive}, sessionIds: {'s1'});
    expect(f.isEmpty, isFalse);
    expect(f.activeCount, 3);
  });
}
