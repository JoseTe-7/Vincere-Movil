import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/preferences.dart';

/// Categories a saved pad template can belong to.
enum QuickTagCategory {
  attack('Ataque'),
  defense('Defensa'),
  counter('Contraataque'),
  goalkeeper('Portería');

  const QuickTagCategory(this.label);

  final String label;
}

/// One button of the quick-tag pad: saves a clip of [seconds] and tags it with [tagId].
@immutable
class QuickTagButton {
  const QuickTagButton({
    required this.id,
    required this.label,
    required this.color,
    required this.seconds,
    this.tagId,
    this.shortcut,
  });

  factory QuickTagButton.fromJson(Map<String, dynamic> j) => QuickTagButton(
        id: j['id'] as String,
        label: j['label'] as String,
        color: j['color'] as int,
        seconds: (j['seconds'] as num).toInt().clamp(quickTagMinSeconds, quickTagMaxSeconds),
        tagId: j['tagId'] as String?,
        shortcut: j['shortcut'] as String?,
      );

  final String id;
  final String label;

  /// ARGB.
  final int color;

  /// Length of the clip saved by this button.
  final int seconds;

  /// Library tag given to the clip, if any.
  final String? tagId;

  /// Physical key: a single character ("1", "q") or [spaceShortcut]; null for none.
  final String? shortcut;

  QuickTagButton copyWith({
    String? label,
    int? color,
    int? seconds,
    String? tagId,
    bool clearTag = false,
    String? shortcut,
    bool clearShortcut = false,
  }) =>
      QuickTagButton(
        id: id,
        label: label ?? this.label,
        color: color ?? this.color,
        seconds: seconds ?? this.seconds,
        tagId: clearTag ? null : (tagId ?? this.tagId),
        shortcut: clearShortcut ? null : (shortcut ?? this.shortcut),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'color': color,
        'seconds': seconds,
        if (tagId != null) 'tagId': tagId,
        if (shortcut != null) 'shortcut': shortcut,
      };

  @override
  bool operator ==(Object other) =>
      other is QuickTagButton &&
      other.id == id &&
      other.label == label &&
      other.color == color &&
      other.seconds == seconds &&
      other.tagId == tagId &&
      other.shortcut == shortcut;

  @override
  int get hashCode => Object.hash(id, label, color, seconds, tagId, shortcut);
}

const quickTagMinSeconds = 3;
const quickTagMaxSeconds = 60;
const spaceShortcut = 'space';

/// Keys that can be bound to a button, in the order the editor offers them.
const quickTagShortcutKeys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'q', 'w', 'e', 'r', 't', 'a', 's', 'd', 'f'];

/// A named set of buttons for a play category, built in or saved by the coach.
@immutable
class QuickTagTemplate {
  const QuickTagTemplate({required this.id, required this.name, required this.category, required this.buttons});

  factory QuickTagTemplate.fromJson(Map<String, dynamic> j) => QuickTagTemplate(
        id: j['id'] as String,
        name: j['name'] as String,
        category: QuickTagCategory.values.firstWhere(
          (c) => c.name == j['category'],
          orElse: () => QuickTagCategory.attack,
        ),
        buttons: [for (final b in j['buttons'] as List<dynamic>) QuickTagButton.fromJson(b as Map<String, dynamic>)],
      );

  final String id;
  final String name;
  final QuickTagCategory category;
  final List<QuickTagButton> buttons;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'buttons': [for (final b in buttons) b.toJson()],
      };
}

QuickTagButton _b(String id, String label, int color, int seconds, String key) =>
    QuickTagButton(id: id, label: label, color: color, seconds: seconds, shortcut: key);

/// What the pad shows before the coach changes anything.
final defaultQuickTagButtons = <QuickTagButton>[
  _b('goal', 'Gol', 0xFF43A047, 10, '1'),
  _b('turnover', 'Pérdida', 0xFFE53935, 15, '2'),
  _b('def60', 'Defensa 6:0', 0xFF1E88E5, 20, '3'),
  _b('save', 'Parada', 0xFFFFB300, 8, '4'),
];

/// Templates shipped with the app, one per category. They cannot be deleted.
final builtInQuickTagTemplates = <QuickTagTemplate>[
  QuickTagTemplate(id: 'builtin-attack', name: 'Ataque posicional', category: QuickTagCategory.attack, buttons: [
    _b('a1', 'Gol', 0xFF43A047, 10, '1'),
    _b('a2', 'Fallo', 0xFFE53935, 10, '2'),
    _b('a3', 'Pase clave', 0xFF00ACC1, 8, '3'),
    _b('a4', 'Penetración', 0xFFF4511E, 12, '4'),
    _b('a5', 'Pérdida', 0xFF8E24AA, 15, '5'),
  ]),
  QuickTagTemplate(id: 'builtin-defense', name: 'Defensa', category: QuickTagCategory.defense, buttons: [
    _b('d1', 'Defensa 6:0', 0xFF1E88E5, 20, '1'),
    _b('d2', 'Defensa 5:1', 0xFF00ACC1, 20, '2'),
    _b('d3', 'Defensa 3:2:1', 0xFF8E24AA, 20, '3'),
    _b('d4', 'Robo', 0xFF43A047, 8, '4'),
    _b('d5', 'Gol encajado', 0xFFE53935, 12, '5'),
  ]),
  QuickTagTemplate(id: 'builtin-counter', name: 'Contraataque', category: QuickTagCategory.counter, buttons: [
    _b('c1', 'Contraataque', 0xFF43A047, 12, '1'),
    _b('c2', 'Contra fallado', 0xFFE53935, 12, '2'),
    _b('c3', 'Pérdida en transición', 0xFFFFB300, 12, '3'),
    _b('c4', 'Repliegue', 0xFF1E88E5, 15, '4'),
  ]),
  QuickTagTemplate(id: 'builtin-keeper', name: 'Portería', category: QuickTagCategory.goalkeeper, buttons: [
    _b('g1', 'Parada', 0xFF43A047, 8, '1'),
    _b('g2', 'Gol encajado', 0xFFE53935, 10, '2'),
    _b('g3', 'Penalti', 0xFFFFB300, 10, '3'),
    _b('g4', 'Saque de portero', 0xFF1E88E5, 8, '4'),
  ]),
];

@immutable
class QuickTagState {
  const QuickTagState({
    this.buttons = const [],
    this.templates = const [],
    this.defaultKey = spaceShortcut,
    this.keyboardEnabled = true,
  });

  final List<QuickTagButton> buttons;

  /// Templates the coach saved (the built-in ones are not stored).
  final List<QuickTagTemplate> templates;

  /// Key that performs the normal Save (default length); null for none.
  final String? defaultKey;
  final bool keyboardEnabled;

  QuickTagState copyWith({
    List<QuickTagButton>? buttons,
    List<QuickTagTemplate>? templates,
    String? defaultKey,
    bool clearDefaultKey = false,
    bool? keyboardEnabled,
  }) =>
      QuickTagState(
        buttons: buttons ?? this.buttons,
        templates: templates ?? this.templates,
        defaultKey: clearDefaultKey ? null : (defaultKey ?? this.defaultKey),
        keyboardEnabled: keyboardEnabled ?? this.keyboardEnabled,
      );
}

/// The configurable quick-tag pad, persisted in shared_preferences (device-local, like the tag set
/// on web). Never touches the library database.
class QuickTagNotifier extends Notifier<QuickTagState> {
  static const storageKey = 'quicktag.v1';

  @override
  QuickTagState build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(storageKey);
    if (raw == null) return QuickTagState(buttons: defaultQuickTagButtons);
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return QuickTagState(
        buttons: [for (final b in j['buttons'] as List<dynamic>) QuickTagButton.fromJson(b as Map<String, dynamic>)],
        templates: [
          for (final t in (j['templates'] as List<dynamic>? ?? const []))
            QuickTagTemplate.fromJson(t as Map<String, dynamic>),
        ],
        defaultKey: j.containsKey('defaultKey') ? j['defaultKey'] as String? : spaceShortcut,
        keyboardEnabled: j['keyboard'] as bool? ?? true,
      );
    } catch (_) {
      return QuickTagState(buttons: defaultQuickTagButtons);
    }
  }

  void add(QuickTagButton button) => _set(state.copyWith(buttons: [...state.buttons, button]));

  QuickTagButton create() {
    final used = {for (final b in state.buttons) b.shortcut};
    final key = quickTagShortcutKeys.where((k) => !used.contains(k)).firstOrNull;
    final button = QuickTagButton(
      id: const Uuid().v4(),
      label: 'Nuevo',
      color: 0xFF1E88E5,
      seconds: 10,
      shortcut: key,
    );
    add(button);
    return button;
  }

  void update(QuickTagButton button) => _set(state.copyWith(buttons: [
        for (final b in state.buttons)
          if (b.id == button.id) button else b,
      ]));

  void remove(String id) => _set(state.copyWith(buttons: [
        for (final b in state.buttons)
          if (b.id != id) b,
      ]));

  void reorder(int oldIndex, int newIndex) {
    final list = [...state.buttons];
    list.insert(newIndex, list.removeAt(oldIndex));
    _set(state.copyWith(buttons: list));
  }

  void setDefaultKey(String? key) =>
      _set(key == null ? state.copyWith(clearDefaultKey: true) : state.copyWith(defaultKey: key));

  void setKeyboardEnabled(bool value) => _set(state.copyWith(keyboardEnabled: value));

  /// Replaces the pad with a template's buttons (fresh ids, so editing never alters the template).
  void load(QuickTagTemplate template) => _set(state.copyWith(buttons: [
        for (final b in template.buttons)
          QuickTagButton(
            id: const Uuid().v4(),
            label: b.label,
            color: b.color,
            seconds: b.seconds,
            tagId: b.tagId,
            shortcut: b.shortcut,
          ),
      ]));

  void saveTemplate(String name, QuickTagCategory category) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final template = QuickTagTemplate(
      id: const Uuid().v4(),
      name: trimmed,
      category: category,
      buttons: state.buttons,
    );
    _set(state.copyWith(templates: [...state.templates, template]));
  }

  void deleteTemplate(String id) => _set(state.copyWith(templates: [
        for (final t in state.templates)
          if (t.id != id) t,
      ]));

  void _set(QuickTagState next) {
    state = next;
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(
            storageKey,
            jsonEncode({
              'buttons': [for (final b in next.buttons) b.toJson()],
              'templates': [for (final t in next.templates) t.toJson()],
              'defaultKey': next.defaultKey,
              'keyboard': next.keyboardEnabled,
            }),
          )
          .catchError((Object e) {
        debugPrint('Could not save the quick-tag pad: $e');
        return false;
      }),
    );
  }
}

final quickTagProvider = NotifierProvider<QuickTagNotifier, QuickTagState>(QuickTagNotifier.new);

/// Maps a pressed key to its shortcut name: "space" or the lower-case character.
String? shortcutOfKey({required String? character, required String keyLabel}) {
  final label = keyLabel.toLowerCase();
  if (label == ' ' || label == 'space') return spaceShortcut;
  final c = (character ?? label).toLowerCase();
  return c.length == 1 ? c : null;
}

/// First button bound to [shortcut], or null.
QuickTagButton? buttonForShortcut(List<QuickTagButton> buttons, String shortcut) =>
    buttons.where((b) => b.shortcut == shortcut).firstOrNull;
