import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/library/data/library_database.dart';
import '../features/library/data/templates.dart';
import '../features/quicktag/quick_tag.dart';
import '../features/teams/team_catalog.dart';

/// First-run data, so every feature can be tried from the first second. All of it is ordinary user
/// data: editable and deletable, and never added again once the coach has removed it (a flag per
/// store remembers that the seed already ran).
///
/// Two stores are seeded:
///  * shared_preferences ([seedInitialPreferencesData], called from `main`): the sample team and the
///    quick-tag pads, only when the install has no team and no pad of its own;
///  * the library database ([seedInitialLibraryData], called when the database is first opened):
///    the handball label folder, only while the library has no session and no template of the user's.

const _prefsFlag = 'initialData.prefs.v1';
const _libraryFlag = 'initialData.library.v1';

// region Handball labels

/// Ids of the labels of [handballFolderSpec]; the quick-tag pads link to them.
abstract final class SeedTags {
  static const goal = 'seed.handball.goal';
  static const save = 'seed.handball.save';
  static const turnover = 'seed.handball.turnover';
  static const exclusion = 'seed.handball.exclusion';
  static const sevenMeters = 'seed.handball.sevenMeters';
  static const counter = 'seed.handball.counter';
  static const defense60 = 'seed.handball.defense60';
  static const positionalAttack = 'seed.handball.positionalAttack';
  static const good = 'seed.handball.good';
  static const bad = 'seed.handball.bad';

  static const folderId = 'seed.handball.folder';
}

/// The default handball label folder: the essential labels, each with its own colour.
const handballFolderSpec = TemplateSpec(
  id: SeedTags.folderId,
  name: 'Balonmano · Etiquetas básicas',
  sport: 'handball',
  tags: [
    LabelSpec(id: SeedTags.goal, name: 'Gol', color: 0xFF43A047),
    LabelSpec(id: SeedTags.save, name: 'Parada', color: 0xFFFFB300),
    LabelSpec(id: SeedTags.turnover, name: 'Pérdida', color: 0xFFE53935),
    LabelSpec(id: SeedTags.exclusion, name: "Exclusión 2'", color: 0xFFF4511E),
    LabelSpec(id: SeedTags.sevenMeters, name: '7 Metros', color: 0xFF8E24AA),
    LabelSpec(id: SeedTags.counter, name: 'Contraataque', color: 0xFF00ACC1),
    LabelSpec(id: SeedTags.defense60, name: 'Defensa 6:0', color: 0xFF1E88E5),
    LabelSpec(id: SeedTags.positionalAttack, name: 'Ataque posicional', color: 0xFFD81B60),
    LabelSpec(id: SeedTags.good, name: 'Bien', color: 0xFF7CB342),
    LabelSpec(id: SeedTags.bad, name: 'Mal', color: 0xFFB71C1C),
  ],
);

/// Adds the handball label folder to a library that is still empty. Never throws.
Future<void> seedInitialLibraryData(LibraryDatabase db, SharedPreferences prefs) async {
  try {
    if (prefs.getBool(_libraryFlag) ?? false) return;
    await db.seedTemplateIfLibraryEmpty(handballFolderSpec);
    await prefs.setBool(_libraryFlag, true);
  } catch (e) {
    debugPrint('Could not seed the initial library data: $e');
  }
}

// endregion

// region Quick-tag pads

QuickTagButton _button(String id, String label, int color, int seconds, String tagId, String key) =>
    QuickTagButton(id: id, label: label, color: color, seconds: seconds, tagId: tagId, shortcut: key);

const _green = 0xFF43A047;
const _red = 0xFFE53935;
const _amber = 0xFFFFB300;
const _blue = 0xFF1E88E5;
const _cyan = 0xFF00ACC1;
const _purple = 0xFF8E24AA;
const _orange = 0xFFF4511E;
const _pink = 0xFFD81B60;
const _lime = 0xFF7CB342;
const _darkRed = 0xFFB71C1C;

/// Attack, Defence and Transitions pads linked to the labels of [handballFolderSpec].
List<QuickTagTemplate> seedQuickTagTemplates() => [
      QuickTagTemplate(id: 'seed-pad-attack', name: 'Ataque', category: QuickTagCategory.attack, buttons: [
        _button('sa1', 'Gol', _green, 10, SeedTags.goal, '1'),
        _button('sa2', 'Pérdida', _red, 15, SeedTags.turnover, '2'),
        _button('sa3', 'Ataque posicional', _pink, 20, SeedTags.positionalAttack, '3'),
        _button('sa4', '7 Metros', _purple, 10, SeedTags.sevenMeters, '4'),
        _button('sa5', 'Bien', _lime, 8, SeedTags.good, '5'),
        _button('sa6', 'Mal', _darkRed, 8, SeedTags.bad, '6'),
      ]),
      QuickTagTemplate(id: 'seed-pad-defense', name: 'Defensa', category: QuickTagCategory.defense, buttons: [
        _button('sd1', 'Parada', _amber, 8, SeedTags.save, '1'),
        _button('sd2', 'Defensa 6:0', _blue, 20, SeedTags.defense60, '2'),
        _button('sd3', "Exclusión 2'", _orange, 10, SeedTags.exclusion, '3'),
        _button('sd4', 'Bien', _lime, 8, SeedTags.good, '4'),
        _button('sd5', 'Mal', _darkRed, 8, SeedTags.bad, '5'),
      ]),
      QuickTagTemplate(id: 'seed-pad-transitions', name: 'Transiciones', category: QuickTagCategory.counter, buttons: [
        _button('st1', 'Contraataque', _cyan, 12, SeedTags.counter, '1'),
        _button('st2', 'Pérdida', _red, 12, SeedTags.turnover, '2'),
        _button('st3', 'Gol', _green, 10, SeedTags.goal, '3'),
        _button('st4', 'Bien', _lime, 8, SeedTags.good, '4'),
        _button('st5', 'Mal', _darkRed, 8, SeedTags.bad, '5'),
      ]),
    ];

/// The pad state a fresh install starts with: Attack and Defence on screen, Transitions one tap
/// away, and the classic four-button pad kept as «Mi botonera».
QuickTagState seedQuickTagState() => QuickTagState(
      buttons: [
        _button('sm1', 'Gol', _green, 10, SeedTags.goal, '1'),
        _button('sm2', 'Pérdida', _red, 15, SeedTags.turnover, '2'),
        _button('sm3', 'Defensa 6:0', _blue, 20, SeedTags.defense60, '3'),
        _button('sm4', 'Parada', _amber, 8, SeedTags.save, '4'),
      ],
      templates: seedQuickTagTemplates(),
      activePads: const ['seed-pad-attack', 'seed-pad-defense'],
    );

// endregion

// region Sample team

const seedTeamId = 'seed-team-primer-equipo';

/// «Primer Equipo Masculino», in the JSON format of TeamsPage. The categories are the positions.
Map<String, dynamic> seedTeamJson() {
  const positions = <(String, String)>[
    ('seed-pos-portero', 'Portero'),
    ('seed-pos-lateral-izquierdo', 'Lateral izquierdo'),
    ('seed-pos-central', 'Central'),
    ('seed-pos-lateral-derecho', 'Lateral derecho'),
    ('seed-pos-extremo-izquierdo', 'Extremo izquierdo'),
    ('seed-pos-extremo-derecho', 'Extremo derecho'),
    ('seed-pos-pivote', 'Pivote'),
  ];
  const players = <(int, String, String)>[
    (1, 'Carlos Méndez', 'seed-pos-portero'),
    (16, 'Iván Ríos', 'seed-pos-portero'),
    (4, 'Pablo Herrera', 'seed-pos-lateral-izquierdo'),
    (6, 'Marcos Vidal', 'seed-pos-central'),
    (10, 'Álvaro Núñez', 'seed-pos-central'),
    (9, 'Sergio Navarro', 'seed-pos-lateral-derecho'),
    (11, 'Hugo Castillo', 'seed-pos-extremo-izquierdo'),
    (3, 'Adrián Soto', 'seed-pos-extremo-derecho'),
    (8, 'Rubén Gil', 'seed-pos-pivote'),
    (14, 'Jorge Peña', 'seed-pos-pivote'),
  ];
  const exercises = [
    'Lanzamiento en apoyo',
    'Lanzamiento en suspensión',
    'Finta y lanzamiento',
    'Contraataque',
    'Siete metros',
  ];
  return {
    'id': seedTeamId,
    'name': 'Primer Equipo Masculino',
    'categories': [
      for (final (id, name) in positions) {'id': id, 'name': name},
    ],
    'players': [
      for (final (number, name, category) in players)
        {'id': 'seed-player-$number', 'name': name, 'number': number, 'categoryId': category},
    ],
    'exerciseCategories': <Map<String, dynamic>>[],
    'exercises': [
      for (final (i, name) in exercises.indexed) {'id': '${seedTeamId}_exercise_$i', 'name': name, 'categoryId': null},
    ],
  };
}

// endregion

/// Adds the sample team and the quick-tag pads to an install that has neither. Never throws.
/// [cancelled] is asked before every write.
Future<void> seedInitialPreferencesData(SharedPreferences prefs, {bool Function()? cancelled}) async {
  bool stop() => cancelled?.call() ?? false;
  try {
    if (prefs.getBool(_prefsFlag) ?? false) return;
    final hasOwnData = prefs.containsKey(TeamCatalog.teamsKey) || prefs.containsKey(QuickTagNotifier.storageKey);
    if (!hasOwnData) {
      if (stop()) return;
      await prefs.setString(TeamCatalog.teamsKey, jsonEncode([seedTeamJson()]));
      if (stop()) return;
      await prefs.setString(QuickTagNotifier.storageKey, encodeQuickTagState(seedQuickTagState()));
    }
    if (stop()) return;
    await prefs.setBool(_prefsFlag, true);
  } catch (e) {
    debugPrint('Could not seed the initial data: $e');
  }
}
