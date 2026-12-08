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

/// Id of the pad the coach edits by hand ([QuickTagState.buttons]); the others are templates.
const mainPadId = 'main';

/// Most pads the console can show at once, in the widest view.
const maxActivePads = 4;

/// One pad ready to draw: its name and buttons.
@immutable
class QuickTagPadData {
  const QuickTagPadData({required this.id, required this.name, required this.buttons, this.category});

  final String id;
  final String name;
  final List<QuickTagButton> buttons;
  final QuickTagCategory? category;
}

@immutable
class QuickTagState {
  const QuickTagState({
    this.buttons = const [],
    this.templates = const [],
    this.defaultKey = spaceShortcut,
    this.keyboardEnabled = true,
    this.activePads = const [mainPadId],
    this.ratingEnabled = true,
    this.playersEnabled = true,
  });

  final List<QuickTagButton> buttons;

  /// Pads switched on, in order: [mainPadId] or the id of a template (built-in or saved). The
  /// console shows the first few of them, as many as the view mode has room for.
  final List<String> activePads;

  /// Offers the Positive / Negative / Favourite selector on the console.
  final bool ratingEnabled;

  /// Offers the row of the team's players on the console.
  final bool playersEnabled;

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
    List<String>? activePads,
    bool? ratingEnabled,
    bool? playersEnabled,
  }) =>
      QuickTagState(
        buttons: buttons ?? this.buttons,
        templates: templates ?? this.templates,
        defaultKey: clearDefaultKey ? null : (defaultKey ?? this.defaultKey),
        keyboardEnabled: keyboardEnabled ?? this.keyboardEnabled,
        activePads: activePads ?? this.activePads,
        ratingEnabled: ratingEnabled ?? this.ratingEnabled,
        playersEnabled: playersEnabled ?? this.playersEnabled,
      );

  /// Every pad that can be switched on: the hand-made one, the built-in templates and the saved ones.
  List<QuickTagPadData> get allPads => [
        QuickTagPadData(id: mainPadId, name: 'Mi botonera', buttons: buttons),
        for (final t in [...builtInQuickTagTemplates, ...templates])
          QuickTagPadData(id: t.id, name: t.name, buttons: t.buttons, category: t.category),
      ];

  /// The pads switched on, in order, skipping ids that no longer exist. Never empty while there
  /// is a pad at all, so the console is not left blank when a template was deleted.
  List<QuickTagPadData> get pads {
    final all = {for (final p in allPads) p.id: p};
    final chosen = <QuickTagPadData>[
      for (final id in activePads.toSet())
        if (all[id] case final pad?) pad,
    ];
    return chosen.isEmpty ? [all[mainPadId]!] : chosen;
  }
}

/// The JSON kept in shared_preferences for [state] (also used to seed first-run data).
String encodeQuickTagState(QuickTagState state) => jsonEncode({
      'buttons': [for (final b in state.buttons) b.toJson()],
      'templates': [for (final t in state.templates) t.toJson()],
      'defaultKey': state.defaultKey,
      'keyboard': state.keyboardEnabled,
      'activePads': state.activePads,
      'rating': state.ratingEnabled,
      'players': state.playersEnabled,
    });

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
        activePads: [
          for (final id in (j['activePads'] as List<dynamic>? ?? const [mainPadId]))
            if (id is String) id,
        ],
        ratingEnabled: j['rating'] as bool? ?? true,
        playersEnabled: j['players'] as bool? ?? true,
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

  /// Saves the hand-made pad as a template. A saved template with the same name (and category)
  /// is replaced, which is how a template is edited: load it, change it, save it under its name.
  void saveTemplate(String name, QuickTagCategory category) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final existing = state.templates
        .where((t) => t.category == category && t.name.toLowerCase() == trimmed.toLowerCase())
        .firstOrNull;
    final template = QuickTagTemplate(
      id: existing?.id ?? const Uuid().v4(),
      name: trimmed,
      category: category,
      buttons: state.buttons,
    );
    _set(state.copyWith(
      templates: existing == null
          ? [...state.templates, template]
          : [for (final t in state.templates) t.id == existing.id ? template : t],
    ));
  }

  void deleteTemplate(String id) => _set(state.copyWith(
        templates: [
          for (final t in state.templates)
            if (t.id != id) t,
        ],
        activePads: [
          for (final p in state.activePads)
            if (p != id) p,
        ],
      ));

  /// Switches a pad on or off. At most [maxActivePads] can be on, and one always stays on.
  /// Returns false when nothing changed.
  bool togglePad(String id) {
    final active = [...state.activePads];
    if (active.contains(id)) {
      if (active.length == 1) return false;
      active.remove(id);
    } else {
      if (active.length >= maxActivePads) return false;
      active.add(id);
    }
    _set(state.copyWith(activePads: active));
    return true;
  }

  void setRatingEnabled(bool value) => _set(state.copyWith(ratingEnabled: value));

  void setPlayersEnabled(bool value) => _set(state.copyWith(playersEnabled: value));

  void _set(QuickTagState next) {
    state = next;
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(
            storageKey,
            encodeQuickTagState(next),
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
