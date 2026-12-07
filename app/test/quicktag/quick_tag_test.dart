import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/quicktag/quick_tag.dart';

Future<ProviderContainer> _container([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
  addTearDown(c.dispose);
  return c;
}

ProviderContainer _restart(ProviderContainer c) {
  final next = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(c.read(sharedPreferencesProvider))]);
  addTearDown(next.dispose);
  return next;
}

void main() {
  test('starts with Gol 10s, Pérdida 15s, Defensa 6:0 20s and keys 1-4', () async {
    final c = await _container();
    final buttons = c.read(quickTagProvider).buttons;
    expect([for (final b in buttons) '${b.label} ${b.seconds}s'], ['Gol 10s', 'Pérdida 15s', 'Defensa 6:0 20s', 'Parada 8s']);
    expect([for (final b in buttons) b.shortcut], ['1', '2', '3', '4']);
    expect(c.read(quickTagProvider).defaultKey, spaceShortcut);
  });

  test('edits persist across restarts', () async {
    final c = await _container();
    final n = c.read(quickTagProvider.notifier);
    final first = c.read(quickTagProvider).buttons.first;
    n.update(first.copyWith(label: 'Gol 7m', seconds: 14, tagId: 'good', color: 0xFF1E88E5));
    n.setDefaultKey(null);
    final created = n.create();
    expect(created.shortcut, '5');

    final again = _restart(c).read(quickTagProvider);
    expect(again.buttons.first.label, 'Gol 7m');
    expect(again.buttons.first.seconds, 14);
    expect(again.buttons.first.tagId, 'good');
    expect(again.defaultKey, isNull);
    expect(again.buttons.length, 5);
  });

  test('durations are clamped to the allowed range when loading', () {
    final b = QuickTagButton.fromJson({'id': 'x', 'label': 'x', 'color': 1, 'seconds': 999});
    expect(b.seconds, quickTagMaxSeconds);
  });

  test('loading a template copies it with fresh ids; saved templates persist', () async {
    final c = await _container();
    final n = c.read(quickTagProvider.notifier);
    final builtin = builtInQuickTagTemplates.firstWhere((t) => t.category == QuickTagCategory.defense);
    n.load(builtin);
    final loaded = c.read(quickTagProvider).buttons;
    expect(loaded.map((b) => b.label), builtin.buttons.map((b) => b.label));
    expect(loaded.map((b) => b.id).toSet().intersection(builtin.buttons.map((b) => b.id).toSet()), isEmpty);

    n.saveTemplate('  Mi 5:1  ', QuickTagCategory.defense);
    n.saveTemplate('   ', QuickTagCategory.attack);
    final restored = _restart(c).read(quickTagProvider);
    expect(restored.templates.map((t) => t.name), ['Mi 5:1']);
    expect(restored.templates.single.category, QuickTagCategory.defense);
    expect(restored.templates.single.buttons.length, builtin.buttons.length);
  });

  test('shortcut lookup understands space, digits and letters', () {
    expect(shortcutOfKey(character: ' ', keyLabel: ' '), spaceShortcut);
    expect(shortcutOfKey(character: '3', keyLabel: '3'), '3');
    expect(shortcutOfKey(character: null, keyLabel: 'Q'), 'q');
    expect(shortcutOfKey(character: null, keyLabel: 'Arrow Left'), isNull);
    final b = buttonForShortcut(defaultQuickTagButtons, '2');
    expect(b?.id, 'turnover');
  });
}
