import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/initial_data.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/quicktag/quick_tag.dart';
import 'package:vincere_handball/features/teams/team_catalog.dart';

LibraryDatabase _db() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = LibraryDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

void main() {
  test('a fresh install gets the sample team and the three pads, linked to the handball labels', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await seedInitialPreferencesData(prefs);

    final teams = jsonDecode(prefs.getString(TeamCatalog.teamsKey)!) as List<dynamic>;
    expect(teams, hasLength(1));
    final team = teams.single as Map<String, dynamic>;
    expect(team['name'], 'Primer Equipo Masculino');
    expect((team['players'] as List<dynamic>).length, inInclusiveRange(7, 10));
    final categories = {for (final c in team['categories'] as List<dynamic>) (c as Map)['id']: c['name']};
    final positions = {for (final p in team['players'] as List<dynamic>) categories[(p as Map)['categoryId']]};
    expect(positions, containsAll(['Portero', 'Central', 'Lateral izquierdo', 'Extremo derecho', 'Pivote']));

    final rosters = await TeamCatalog.loadRosters();
    expect(rosters.single.players.first.number, lessThan(rosters.single.players.last.number));
    expect(rosters.single.players.every((p) => p.position != null), isTrue);

    final pads = QuickTagState(
      templates: seedQuickTagTemplates(),
      activePads: const ['seed-pad-attack', 'seed-pad-defense'],
    );
    expect(pads.pads.map((p) => p.name), ['Ataque', 'Defensa']);
    final labelIds = {for (final t in handballFolderSpec.tags) t.id};
    for (final t in seedQuickTagTemplates()) {
      for (final b in t.buttons) {
        expect(labelIds, contains(b.tagId), reason: '${t.name} / ${b.label}');
      }
    }
    final stored = jsonDecode(prefs.getString(QuickTagNotifier.storageKey)!) as Map<String, dynamic>;
    expect(stored['activePads'], ['seed-pad-attack', 'seed-pad-defense']);
    expect((stored['templates'] as List<dynamic>).map((t) => (t as Map)['name']), ['Ataque', 'Defensa', 'Transiciones']);
  });

  test('is not repeated, and never overwrites what the coach already has', () async {
    SharedPreferences.setMockInitialValues({TeamCatalog.teamsKey: '[]'});
    final prefs = await SharedPreferences.getInstance();
    await seedInitialPreferencesData(prefs);
    expect(prefs.getString(TeamCatalog.teamsKey), '[]');
    expect(prefs.containsKey(QuickTagNotifier.storageKey), isFalse);

    SharedPreferences.setMockInitialValues({});
    final fresh = await SharedPreferences.getInstance();
    await seedInitialPreferencesData(fresh);
    await fresh.remove(TeamCatalog.teamsKey);
    await seedInitialPreferencesData(fresh);
    expect(fresh.containsKey(TeamCatalog.teamsKey), isFalse, reason: 'a deleted sample team stays deleted');
  });

  test('the handball label folder is added to an empty library as an ordinary, editable template', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = _db();
    await seedInitialLibraryData(db, prefs);

    final content = (await db.templateContent(SeedTags.folderId))!;
    expect(content.template.builtIn, isFalse);
    expect(content.tags.map((t) => t.name), [
      'Gol', 'Parada', 'Pérdida', "Exclusión 2'", '7 Metros', 'Contraataque', 'Defensa 6:0', 'Ataque posicional', 'Bien', 'Mal',
    ]);
    expect({for (final t in content.tags) t.color}, hasLength(content.tags.length), reason: 'one colour per label');

    await db.updateTemplateName(SeedTags.folderId, 'Mi carpeta');
    await db.deleteTemplate(SeedTags.folderId);
    expect(await db.templateContent(SeedTags.folderId), isNull);
    await seedInitialLibraryData(db, prefs);
    expect(await db.templateContent(SeedTags.folderId), isNull, reason: 'the seed runs once');
  });

  test('a library that already has sessions is left alone', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = _db();
    await db.createSession(name: 'Mi sesión', type: SessionType.match);
    await seedInitialLibraryData(db, prefs);
    expect(await db.templateContent(SeedTags.folderId), isNull);
  });
}
