import '../library/data/library_database.dart';
import '../teams/team_catalog.dart';

/// Gender of a team as stored in `Teams.gender`.
abstract final class TeamGender {
  static const male = 'male';
  static const female = 'female';
  static const mixed = 'mixed';
  static const values = [male, female, mixed];

  /// Null for anything that is not one of [values].
  static String? parse(String? raw) => values.contains(raw) ? raw : null;

  static int _order(String? g) {
    final i = values.indexOf(g ?? '');
    return i < 0 ? values.length : i;
  }
}

/// Lowercase text without accents or extra spaces, to match searches the way a person types them.
String normalizeSearch(String input) {
  final b = StringBuffer();
  for (final r in input.trim().toLowerCase().runes) {
    final c = String.fromCharCode(r);
    b.write(_folded[c] ?? c);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ');
}

const _folded = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', 'å': 'a',
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
  'ñ': 'n', 'ç': 'c',
};

/// Teams of one category and gender, for a grouped, collapsible list of a big club.
class TeamGroup {
  const TeamGroup({required this.category, this.gender, required this.teams});

  /// Empty when the teams have no category.
  final String category;
  final String? gender;
  final List<TeamRow> teams;
}

/// Same as [TeamGroup] for the light [TeamSummary] the catalogue providers expose.
class TeamSummaryGroup {
  const TeamSummaryGroup({required this.category, this.gender, required this.teams});

  final String category;
  final String? gender;
  final List<TeamSummary> teams;
}

/// Groups [teams] by category then gender (male, female, mixed, unset) and sorts the teams by name.
/// A non-empty [query] keeps the teams whose name, category or season contain every word of it,
/// ignoring case and accents. Pure: no providers, no widgets.
List<TeamGroup> groupTeams(Iterable<TeamRow> teams, {String query = ''}) {
  final grouped = _group<TeamRow>(
    teams,
    query: query,
    name: (t) => t.name,
    category: (t) => t.category,
    gender: (t) => t.gender,
    season: (t) => t.season,
  );
  return [for (final g in grouped) TeamGroup(category: g.$1, gender: g.$2, teams: g.$3)];
}

/// [groupTeams] for [TeamSummary] lists.
List<TeamSummaryGroup> groupTeamSummaries(Iterable<TeamSummary> teams, {String query = ''}) {
  final grouped = _group<TeamSummary>(
    teams,
    query: query,
    name: (t) => t.name,
    category: (t) => t.category,
    gender: (t) => t.gender,
    season: (t) => t.season,
  );
  return [for (final g in grouped) TeamSummaryGroup(category: g.$1, gender: g.$2, teams: g.$3)];
}

List<(String, String?, List<T>)> _group<T>(
  Iterable<T> items, {
  required String query,
  required String Function(T) name,
  required String? Function(T) category,
  required String? Function(T) gender,
  required String? Function(T) season,
}) {
  final words = normalizeSearch(query).split(' ').where((w) => w.isNotEmpty).toList();
  final buckets = <(String, String?), List<T>>{};
  for (final t in items) {
    final cat = (category(t) ?? '').trim();
    final g = TeamGender.parse(gender(t));
    if (words.isNotEmpty) {
      final haystack = normalizeSearch('${name(t)} $cat ${season(t) ?? ''}');
      if (!words.every(haystack.contains)) continue;
    }
    buckets.putIfAbsent((cat, g), () => []).add(t);
  }
  final keys = buckets.keys.toList()
    ..sort((a, b) {
      // Teams without a category go last.
      if (a.$1.isEmpty != b.$1.isEmpty) return a.$1.isEmpty ? 1 : -1;
      final c = normalizeSearch(a.$1).compareTo(normalizeSearch(b.$1));
      return c != 0 ? c : TeamGender._order(a.$2).compareTo(TeamGender._order(b.$2));
    });
  return [
    for (final k in keys)
      (k.$1, k.$2, buckets[k]!..sort((a, b) => normalizeSearch(name(a)).compareTo(normalizeSearch(name(b))))),
  ];
}
