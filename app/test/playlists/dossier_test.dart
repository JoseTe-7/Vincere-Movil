import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/playlists/clip_filter.dart';
import 'package:vincere_handball/features/playlists/dossier.dart';
import 'package:vincere_handball/features/playlists/dossier_export.dart';

LibraryClip _clip(String id, String sessionId, String sessionName,
    {String? team, List<String> labels = const [], String? notes, int minute = 0}) {
  final at = DateTime(2026, 12, 1, 10, minute);
  return LibraryClip(
    entry: ClipEntry(
      clip: ClipRow(
        id: id,
        sessionId: sessionId,
        requestedAt: at,
        filePath: '/clips/$id.mp4',
        sizeBytes: 1,
        notes: notes,
        createdAt: at,
        updatedAt: at,
      ),
      tagIds: const [],
    ),
    session: SessionRow(
      id: sessionId,
      name: sessionName,
      type: SessionType.values.first,
      startedAt: at,
    ),
    teamId: team,
    labels: labels,
  );
}

Future<ProviderContainer> _container() async {
  SharedPreferences.setMockInitialValues({});
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  final clips = [
    _clip('a', 's1', 'vs Barça', team: 't1', labels: ['Gol', 'Ana']),
    _clip('b', 's1', 'vs Barça', team: 't1', labels: ['Pérdida', 'Luis']),
    _clip('c', 's2', 'vs Granollers', team: 't2', labels: ['Gol', 'Luis']),
    _clip('d', 's3', 'Entrenamiento', labels: ['Defensa 6:0']),
  ];

  group('filters', () {
    test('empty filter keeps everything', () {
      expect(const ClipFilter().apply(clips).length, 4);
      expect(const ClipFilter().isEmpty, isTrue);
    });

    test('groups combine with AND, choices inside a group with OR', () {
      expect(const ClipFilter(tags: {'Gol'}).apply(clips).map((c) => c.id), ['a', 'c']);
      expect(const ClipFilter(tags: {'Gol', 'Pérdida'}).apply(clips).map((c) => c.id), ['a', 'b', 'c']);
      expect(const ClipFilter(teamIds: {'t1'}, tags: {'Gol'}).apply(clips).map((c) => c.id), ['a']);
      expect(const ClipFilter(players: {'luis'}, tags: {'Gol'}).apply(clips).map((c) => c.id), ['c']);
      expect(const ClipFilter(teamIds: {'t1', 't2'}, players: {'Luis'}).apply(clips).map((c) => c.id), ['b', 'c']);
    });

    test('rival / session text matches the session name, case-insensitive', () {
      expect(const ClipFilter(text: 'BARÇA').apply(clips).map((c) => c.id), ['a', 'b']);
      expect(const ClipFilter(text: 'zzz').apply(clips), isEmpty);
    });

    test('clips without team never match a team filter', () {
      expect(const ClipFilter(teamIds: {'t1'}).apply(clips).any((c) => c.id == 'd'), isFalse);
    });
  });

  group('dossiers', () {
    test('create, add (no duplicates), reorder, move, notes and removal persist', () async {
      final c = await _container();
      final n = c.read(dossiersProvider.notifier);
      final d = n.create('  Rival X  ');
      expect(c.read(dossiersProvider).single.name, 'Rival X');
      n.addClips(d.id, ['a', 'b', 'c', 'a']);
      expect(c.read(dossiersProvider).single.items.map((i) => i.clipId), ['a', 'b', 'c']);
      n.reorder(d.id, 2, 0);
      expect(c.read(dossiersProvider).single.items.map((i) => i.clipId), ['c', 'a', 'b']);
      n.move(d.id, 0, 1);
      expect(c.read(dossiersProvider).single.items.map((i) => i.clipId), ['a', 'c', 'b']);
      n.move(d.id, 0, -1); // out of range: ignored
      expect(c.read(dossiersProvider).single.items.first.clipId, 'a');
      n.setNote(d.id, 'c', '  Bloqueo y continuación  ');
      n.removeClip(d.id, 'b');
      n.setSectionIntros(d.id, false);

      final next = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(c.read(sharedPreferencesProvider)),
      ]);
      addTearDown(next.dispose);
      final restored = next.read(dossiersProvider).single;
      expect(restored.items.map((i) => i.clipId), ['a', 'c']);
      expect(restored.items.last.note, 'Bloqueo y continuación');
      expect(restored.sectionIntros, isFalse);

      next.read(dossiersProvider.notifier).delete(restored.id);
      expect(next.read(dossiersProvider), isEmpty);
    });
  });

  group('export plan', () {
    final byId = {for (final c in clips) c.id: c};
    Map<String, Object?> slide(String t) => {'title': t};

    DossierPlan plan(Dossier d) => planDossier(
          d,
          byId,
          titleOf: (c, i) => 'Clip ${c.id}',
          tagsOf: (_) => const [],
          slideFor: slide,
        );

    test('keeps the dossier order and puts the cover and one slide per session run', () {
      final d = Dossier(
        id: 'x',
        name: 'Rival',
        createdAt: DateTime(2026),
        items: const [
          DossierItem(clipId: 'a'),
          DossierItem(clipId: 'b'),
          DossierItem(clipId: 'c', note: 'Ojo al pivote'),
          DossierItem(clipId: 'gone'),
          DossierItem(clipId: 'd'),
        ],
      );
      final p = plan(d);
      expect(p.clips.map((c) => c.path), ['/clips/a.mp4', '/clips/b.mp4', '/clips/c.mp4', '/clips/d.mp4']);
      expect(p.clips.map((c) => c.name), ['1 - Clip a.mp4', '2 - Clip b.mp4', '3 - Clip c.mp4', '4 - Clip d.mp4']);
      expect([for (final s in p.slides['/clips/a.mp4']!) s['title']], ['RECOPILACIÓN\nRival', 'vs Barça']);
      expect(p.slides.containsKey('/clips/b.mp4'), isFalse);
      expect([for (final s in p.slides['/clips/c.mp4']!) s['title']], ['vs Granollers']);
      expect([for (final s in p.slides['/clips/d.mp4']!) s['title']], ['Entrenamiento']);
      expect(p.clips[2].notes, 'Ojo al pivote');
      expect(p.hasNotes, isTrue);
    });

    test('without section intros only the cover remains; clip notes are the fallback', () {
      final withNotes = {
        ...byId,
        'n': _clip('n', 's1', 'vs Barça', notes: 'Nota del clip'),
      };
      final d = Dossier(
        id: 'x',
        name: 'R',
        createdAt: DateTime(2026),
        sectionIntros: false,
        items: const [DossierItem(clipId: 'n'), DossierItem(clipId: 'c')],
      );
      final p = planDossier(d, withNotes,
          titleOf: (c, i) => c.id, tagsOf: (_) => const [], slideFor: slide);
      expect(p.slides.keys, ['/clips/n.mp4']);
      expect(p.slides['/clips/n.mp4']!.length, 1);
      expect(p.clips.first.notes, 'Nota del clip');
    });
  });
}
