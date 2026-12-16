import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../library/data/library_database.dart';
import '../../playlists/dossier.dart';
import '../../profile/analyst_profile.dart';
import '../../quicktag/quick_tag.dart';
import '../../teams/team_catalog.dart';
import '../domain/sync_json.dart';
import 'drift_sync_stores.dart';
import 'local_sync_store.dart';

// The preference adapters edit the stored JSON maps in place, so fields they do not know survive.
// Unreadable JSON throws: it must never be taken as "everything was deleted".

abstract class _PrefsStore extends LocalSyncStore {
  _PrefsStore(this.prefs);

  final SharedPreferences prefs;

  String get key;

  @override
  Future<bool> get available async => prefs.containsKey(key);

  @override
  Set<String> get preferenceKeys => {key};

  dynamic decoded() {
    final raw = prefs.getString(key);
    return raw == null ? null : jsonDecode(raw);
  }

  List<Map<String, dynamic>> maps(Object? list) =>
      [for (final v in (list as List<dynamic>? ?? const [])) v as Map<String, dynamic>];

  Future<void> save(Object? value) => prefs.setString(key, jsonEncode(value));
}

/// Players, player categories, exercises and exercise categories: lists inside each team of the
/// team catalogue. The sync id is `teamId|itemId`.
class TeamItemSyncStore extends _PrefsStore {
  TeamItemSyncStore(super.prefs, this.db, {required this.collection, required this.field});

  final LibraryDatabase db;

  @override
  final String collection;

  /// Key of the list inside the team map.
  final String field;

  @override
  String get file => profileAndTeamsFile;
  @override
  String get key => TeamCatalog.teamsKey;

  static List<TeamItemSyncStore> all(SharedPreferences prefs, LibraryDatabase db) => [
        TeamItemSyncStore(prefs, db, collection: 'playerCategories', field: 'categories'),
        TeamItemSyncStore(prefs, db, collection: 'players', field: 'players'),
        TeamItemSyncStore(prefs, db, collection: 'exerciseCategories', field: 'exerciseCategories'),
        TeamItemSyncStore(prefs, db, collection: 'exercises', field: 'exercises'),
      ];

  /// Drops a team, with all its lists, from the catalogue.
  static Future<void> removeTeam(SharedPreferences prefs, String teamId) async {
    final raw = prefs.getString(TeamCatalog.teamsKey);
    if (raw == null) return;
    final teams = jsonDecode(raw) as List<dynamic>;
    final kept = [
      for (final t in teams)
        if ((t as Map)['id'] != teamId) t,
    ];
    if (kept.length != teams.length) await prefs.setString(TeamCatalog.teamsKey, jsonEncode(kept));
  }

  @override
  Future<Map<String, Map<String, Object?>>> readAll() async => {
        for (final team in maps(decoded()))
          for (final item in maps(team[field]))
            '${team['id']}|${item['id']}': {
              for (final e in item.entries)
                if (e.key != 'id') e.key: e.value,
              'teamId': team['id'],
            },
      };

  @override
  Future<void> apply(Map<String, Map<String, Object?>> upserts, Set<String> deletes) async {
    if (upserts.isEmpty && deletes.isEmpty) return;
    final teams = maps(decoded());
    Map<String, dynamic>? teamOf(String id) => teams.where((t) => t['id'] == id).firstOrNull;
    for (final MapEntry(key: id, value: data) in upserts.entries) {
      final split = id.indexOf('|');
      final teamId = id.substring(0, split), itemId = id.substring(split + 1);
      if (data['name'] is! String || (field == 'players' && data['number'] is! int)) {
        throw FormatException('Bad record $id in $collection');
      }
      var team = teamOf(teamId);
      if (team == null) {
        final row = await (db.select(db.teams)..where((t) => t.id.equals(teamId))).getSingleOrNull();
        if (row == null) continue;
        team = {
          'id': teamId,
          'name': row.name,
          'category': ?row.category,
          'categories': <dynamic>[],
          'players': <dynamic>[],
          'exerciseCategories': <dynamic>[],
          'exercises': <dynamic>[],
        };
        teams.add(team);
      }
      final items = maps(team[field]);
      final index = items.indexWhere((i) => i['id'] == itemId);
      final item = {
        if (index >= 0) ...items[index],
        ...data,
        'id': itemId,
      }..remove('teamId');
      if (index < 0) {
        items.add(item);
      } else {
        items[index] = item;
      }
      team[field] = items;
    }
    for (final id in deletes) {
      final split = id.indexOf('|');
      final team = teamOf(id.substring(0, split));
      if (team == null) continue;
      team[field] = [
        for (final i in maps(team[field]))
          if (i['id'] != id.substring(split + 1)) i,
      ];
    }
    await save(teams);
  }
}

/// Recopilaciones.
class DossierSyncStore extends _PrefsStore {
  DossierSyncStore(super.prefs);

  @override
  String get collection => 'dossiers';
  @override
  String get file => sessionsIndexFile;
  @override
  String get key => DossiersNotifier.storageKey;

  @override
  Future<Map<String, Map<String, Object?>>> readAll() async => {
        for (final d in maps(decoded()))
          d['id'] as String: {
            for (final e in d.entries)
              if (e.key != 'id') e.key: e.value,
          },
      };

  @override
  Future<void> apply(Map<String, Map<String, Object?>> upserts, Set<String> deletes) async {
    if (upserts.isEmpty && deletes.isEmpty) return;
    final list = maps(decoded());
    for (final MapEntry(key: id, value: data) in upserts.entries) {
      final index = list.indexWhere((d) => d['id'] == id);
      final next = <String, dynamic>{if (index >= 0) ...list[index], ...data, 'id': id};
      Dossier.fromJson(next); // Throws on a record the app could not read back.
      if (index < 0) {
        list.insert(0, next);
      } else {
        list[index] = next;
      }
    }
    await save([
      for (final d in list)
        if (!deletes.contains(d['id'])) d,
    ]);
  }
}

/// The quick-tag pads: each saved template, plus the hand-made pad as `main`. Keyboard and view
/// options stay on each device.
class QuickTagSyncStore extends _PrefsStore {
  QuickTagSyncStore(super.prefs);

  @override
  String get collection => 'quickTagPads';
  @override
  String get file => tagTemplatesFile;
  @override
  String get key => QuickTagNotifier.storageKey;

  @override
  bool tracksDelete(String id) => id != mainPadId;

  @override
  Future<Map<String, Map<String, Object?>>> readAll() async {
    final state = decoded() as Map<String, dynamic>?;
    if (state == null) return const {};
    final buttons = state['buttons'] as List<dynamic>? ?? const [];
    return {
      // An untouched pad is not a record, so it never replaces one edited elsewhere.
      if (!jsonEquals(buttons, [for (final b in defaultQuickTagButtons) b.toJson()])) mainPadId: {'buttons': buttons},
      for (final t in maps(state['templates']))
        t['id'] as String: {
          for (final e in t.entries)
            if (e.key != 'id') e.key: e.value,
        },
    };
  }

  @override
  Future<void> apply(Map<String, Map<String, Object?>> upserts, Set<String> deletes) async {
    if (upserts.isEmpty && deletes.isEmpty) return;
    final state = (decoded() ?? jsonDecode(encodeQuickTagState(QuickTagState(buttons: defaultQuickTagButtons))))
        as Map<String, dynamic>;
    final templates = maps(state['templates']);
    for (final MapEntry(key: id, value: data) in upserts.entries) {
      if (id == mainPadId) {
        final buttons = data['buttons'] as List<dynamic>;
        for (final b in buttons) {
          QuickTagButton.fromJson(b as Map<String, dynamic>);
        }
        state['buttons'] = buttons;
        continue;
      }
      final index = templates.indexWhere((t) => t['id'] == id);
      final next = <String, dynamic>{if (index >= 0) ...templates[index], ...data, 'id': id};
      QuickTagTemplate.fromJson(next);
      if (index < 0) {
        templates.add(next);
      } else {
        templates[index] = next;
      }
    }
    state['templates'] = [
      for (final t in templates)
        if (!deletes.contains(t['id'])) t,
    ];
    await save(state);
  }
}

/// Name, club and role of the coach. The analyst id and the photo stay on each device.
class ProfileSyncStore extends LocalSyncStore {
  ProfileSyncStore(this.prefs);

  final SharedPreferences prefs;

  static const id = 'profile';

  @override
  String get collection => 'profile';
  @override
  String get file => profileAndTeamsFile;
  @override
  bool tracksDelete(String id) => false;
  @override
  Set<String> get preferenceKeys =>
      const {AnalystProfileNotifier.nameKey, AnalystProfileNotifier.clubKey, AnalystProfileNotifier.roleKey};

  @override
  Future<Map<String, Map<String, Object?>>> readAll() async {
    final name = prefs.getString(AnalystProfileNotifier.nameKey) ?? '';
    final club = prefs.getString(AnalystProfileNotifier.clubKey) ?? '';
    final role = prefs.getString(AnalystProfileNotifier.roleKey);
    if (name.isEmpty && club.isEmpty && role == null) return const {};
    return {
      id: {'fullName': name, 'club': club, 'role': role},
    };
  }

  @override
  Future<void> apply(Map<String, Map<String, Object?>> upserts, Set<String> deletes) async {
    final data = upserts[id];
    if (data == null) return;
    await prefs.setString(AnalystProfileNotifier.nameKey, data['fullName'] as String? ?? '');
    await prefs.setString(AnalystProfileNotifier.clubKey, data['club'] as String? ?? '');
    final role = data['role'] as String?;
    if (role == null) {
      await prefs.remove(AnalystProfileNotifier.roleKey);
    } else {
      await prefs.setString(AnalystProfileNotifier.roleKey, role);
    }
  }
}
