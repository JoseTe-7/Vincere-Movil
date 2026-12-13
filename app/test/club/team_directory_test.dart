import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/team_directory.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

TeamRow team(String id, String name, {String? category, String? gender, String? season}) =>
    TeamRow(id: id, name: name, category: category, gender: gender, season: season, createdAt: DateTime(2025));

void main() {
  test('normalizeSearch removes accents, case and extra spaces', () {
    expect(normalizeSearch('  Alevín   FEMENINO '), 'alevin femenino');
    expect(normalizeSearch('Peña Ñoño'), 'pena nono');
  });

  test('groups by category then gender, teams sorted by name, no category last', () {
    final groups = groupTeams([
      team('1', 'B', category: 'Juvenil', gender: 'female'),
      team('2', 'A', category: 'Juvenil', gender: 'male'),
      team('3', 'C', category: 'Juvenil', gender: 'male'),
      team('4', 'Sin', category: null),
      team('5', 'Alevín A', category: 'Alevín', gender: 'mixed'),
    ]);
    expect([for (final g in groups) (g.category, g.gender)], [
      ('Alevín', 'mixed'),
      ('Juvenil', 'male'),
      ('Juvenil', 'female'),
      ('', null),
    ]);
    expect([for (final t in groups[1].teams) t.name], ['A', 'C']);
  });

  test('search ignores accents and matches every word across name and category', () {
    final teams = [
      team('1', 'Alcobendas A', category: 'Alevín', gender: 'female'),
      team('2', 'Alcobendas B', category: 'Infantil', gender: 'male'),
    ];
    expect(groupTeams(teams, query: 'alevin').expand((g) => g.teams).map((t) => t.id), ['1']);
    expect(groupTeams(teams, query: 'ALCOBENDAS infantil').expand((g) => g.teams).map((t) => t.id), ['2']);
    expect(groupTeams(teams, query: 'zzz'), isEmpty);
    expect(groupTeams(teams, query: '   ').expand((g) => g.teams), hasLength(2));
  });

  test('unknown gender values fall back to unset', () {
    final groups = groupTeams([team('1', 'X', category: 'Sénior', gender: 'robot')]);
    expect(groups.single.gender, isNull);
  });

  test('30 teams group fully and filter fast', () {
    final cats = ['Benjamín', 'Alevín', 'Infantil', 'Cadete', 'Juvenil', 'Sénior'];
    final teams = [
      for (var i = 0; i < 30; i++)
        team('t$i', 'Equipo ${i.toString().padLeft(2, '0')}',
            category: cats[i % cats.length], gender: TeamGender.values[i % 3]),
    ];
    final all = groupTeams(teams);
    expect(all.fold<int>(0, (n, g) => n + g.teams.length), 30);
    expect(all.map((g) => g.category).toSet(), hasLength(cats.length));
    final one = groupTeams(teams, query: 'equipo 07');
    expect(one.single.teams.single.id, 't7');
  });
}
