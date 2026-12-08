import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/data/clip_meta.dart';
import 'package:vincere_handball/features/quicktag/quick_tag.dart';
import 'package:vincere_handball/features/quicktag/quick_tag_pad.dart';
import 'package:vincere_handball/features/quicktag/quick_tag_selection.dart';
import 'package:vincere_handball/features/viewer/tags/tags.dart';
import 'package:vincere_handball/features/viewer/ui/live_console.dart';

Future<ProviderContainer> _container([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('how many pads each view shows', () {
    expect(maxPadsFor(LiveViewMode.standard), 2);
    expect(maxPadsFor(LiveViewMode.compact), 3);
    expect(maxPadsFor(LiveViewMode.tagOnly), 4);
  });

  group('active pads', () {
    test('start with only the hand-made pad and persist', () async {
      final c = await _container();
      expect(c.read(quickTagProvider).pads.map((p) => p.id), [mainPadId]);

      final n = c.read(quickTagProvider.notifier);
      expect(n.togglePad('builtin-defense'), isTrue);
      expect(c.read(quickTagProvider).pads.map((p) => p.id), [mainPadId, 'builtin-defense']);

      final again = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(c.read(sharedPreferencesProvider))]);
      addTearDown(again.dispose);
      expect(again.read(quickTagProvider).activePads, [mainPadId, 'builtin-defense']);
    });

    test('at most four are on and one always stays on', () async {
      final c = await _container();
      final n = c.read(quickTagProvider.notifier);
      expect(n.togglePad('builtin-attack'), isTrue);
      expect(n.togglePad('builtin-defense'), isTrue);
      expect(n.togglePad('builtin-counter'), isTrue);
      expect(c.read(quickTagProvider).activePads, hasLength(maxActivePads));
      expect(n.togglePad('builtin-keeper'), isFalse);

      for (final id in ['builtin-attack', 'builtin-defense', 'builtin-counter']) {
        n.togglePad(id);
      }
      expect(n.togglePad(mainPadId), isFalse, reason: 'the last pad cannot be switched off');
      expect(c.read(quickTagProvider).pads, hasLength(1));
    });

    test('deleting a saved template also switches it off', () async {
      final c = await _container();
      final n = c.read(quickTagProvider.notifier);
      n.saveTemplate('Mi pad', QuickTagCategory.attack);
      final id = c.read(quickTagProvider).templates.single.id;
      n.togglePad(id);
      expect(c.read(quickTagProvider).pads.map((p) => p.id), contains(id));
      n.deleteTemplate(id);
      expect(c.read(quickTagProvider).activePads, isNot(contains(id)));
      expect(c.read(quickTagProvider).pads.map((p) => p.id), [mainPadId]);
    });

    test('saving a template under the same name replaces it instead of duplicating it', () async {
      final c = await _container();
      final n = c.read(quickTagProvider.notifier);
      n.saveTemplate('Ataque', QuickTagCategory.attack);
      final id = c.read(quickTagProvider).templates.single.id;
      n.add(const QuickTagButton(id: 'extra', label: 'Extra', color: 0xFF000000, seconds: 5));
      n.saveTemplate('ataque', QuickTagCategory.attack);
      final saved = c.read(quickTagProvider).templates;
      expect(saved, hasLength(1));
      expect(saved.single.id, id);
      expect(saved.single.buttons.last.label, 'Extra');
    });
  });

  group('player and rating selection', () {
    test('a tapped player is used once; a pinned one stays', () async {
      final c = await _container();
      final n = c.read(quickTagSelectionProvider.notifier);
      n.togglePlayer('p7');
      n.toggleRating(ClipRating.positive);
      expect(n.consume(), const ClipMeta(rating: ClipRating.positive, playerId: 'p7'));
      expect(c.read(quickTagSelectionProvider).meta.isEmpty, isTrue);

      n.pinPlayer('p9');
      n.toggleRating(ClipRating.favorite);
      expect(n.consume(), const ClipMeta(rating: ClipRating.favorite, playerId: 'p9'));
      expect(c.read(quickTagSelectionProvider).playerId, 'p9', reason: 'pinned players stay for the next clip');
      expect(c.read(quickTagSelectionProvider).rating, isNull, reason: 'the rating is for one clip only');
    });

    test('touching the selected player or rating again clears it', () async {
      final c = await _container();
      final n = c.read(quickTagSelectionProvider.notifier);
      n.pinPlayer('p7');
      n.togglePlayer('p7');
      expect(c.read(quickTagSelectionProvider).playerId, isNull);
      expect(c.read(quickTagSelectionProvider).pinned, isFalse);
      n.toggleRating(ClipRating.negative);
      n.toggleRating(ClipRating.negative);
      expect(c.read(quickTagSelectionProvider).rating, isNull);
    });
  });

  test('clip meta keeps a key even when empty so the library can be cleared', () async {
    final c = await _container();
    c.read(clipMetaProvider.notifier).set('r1', ClipMeta.none);
    expect(c.read(clipMetaProvider).containsKey('r1'), isTrue);
  });
}
