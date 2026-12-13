import 'dart:async';

import 'package:drift/drift.dart' show Value;

import '../../library/data/library_database.dart';
import '../domain/club_publish_repository.dart';
import 'public_storage.dart';

/// What [ClubFolderLayout.prepareStructure] did.
class PrepareStructureResult {
  const PrepareStructureResult({this.prepared = 0, this.failed = const [], this.error});

  /// Teams whose folder (and subfolders) exist now.
  final int prepared;

  /// Names of the teams that could not be prepared.
  final List<String> failed;

  /// The first error that stopped or hit the run, if any.
  final ClubPublicException? error;
}

/// The folder tree of a club on the shared storage, under the linked club folder:
///
/// ```
/// Equipos/<NombreEquipo>/{Partidos,Entrenamientos,Documentos}
/// Compartido_Club
/// Recursos_y_Metodologia
/// published/<teamKey>      (legacy publications, untouched)
/// ```
///
/// Folder ids of teams are remembered in `Teams.driveFolderId/driveFolderName`, so finding a team's
/// folder later costs no request. Real isolation between teams is the Drive permissions of each
/// folder; the app only decides what to show.
class ClubFolderLayout {
  ClubFolderLayout({
    required LibraryDatabase db,
    required PublicStorage storage,
    required this.rootFolderId,
    this.retries = 2,
    this.retryDelay = const Duration(milliseconds: 600),
  })  : _db = db,
        _storage = storage;

  static const teamsFolder = 'Equipos';
  static const clubFolder = 'Compartido_Club';
  static const resourcesFolder = 'Recursos_y_Metodologia';
  static const teamSubfolders = ['Partidos', 'Entrenamientos', 'Documentos'];

  final LibraryDatabase _db;
  final PublicStorage _storage;
  final String rootFolderId;
  final int retries;
  final Duration retryDelay;

  /// Folder-safe form of a team name (Drive allows almost anything; `/` and control characters are
  /// kept out so the name is also a valid path segment).
  static String folderNameOf(String teamName) {
    final cleaned = teamName.replaceAll(RegExp(r'[\\/\u0000-\u001f]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned.isEmpty ? 'Equipo' : cleaned;
  }

  static const _accents = {
    'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', //
    'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', 'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
    'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', 'ñ': 'n', 'ç': 'c',
  };

  /// Lower case, no accents, only letters and digits: how folder names are matched to teams and
  /// to the well-known folders ("Compartido Club" == "compartido_club").
  static String norm(String? v) {
    final lower = (v ?? '').toLowerCase();
    final b = StringBuffer();
    for (final r in lower.runes) {
      final ch = String.fromCharCode(r);
      final c = _accents[ch] ?? ch;
      if (RegExp(r'[a-z0-9]').hasMatch(c)) b.write(c);
    }
    return b.toString();
  }

  static final normTeams = norm(teamsFolder);
  static final normClub = norm(clubFolder);
  static final normResources = norm(resourcesFolder);

  Future<T> _retrying<T>(Future<T> Function() op) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await op();
      } on ClubPublicException catch (e) {
        if (!e.transient || attempt >= retries) rethrow;
        await Future<void>.delayed(retryDelay * (attempt + 1));
      }
    }
  }

  Future<PublicFile> _ensure(String parentId, String name, {String? team}) async {
    try {
      return await _retrying(() => _storage.ensureFolder(parentId, name));
    } on ClubPublicException catch (e) {
      if (team != null && e.kind == ClubPublicErrorKind.noPermission) {
        throw ClubPublicException(ClubPublicErrorKind.noPermission, e.detail, team);
      }
      rethrow;
    }
  }

  PublicFile? _teamsRoot;

  Future<PublicFile> ensureTeamsRoot() async => _teamsRoot ??= await _ensure(rootFolderId, teamsFolder);

  Future<PublicFile> ensureClubFolder() => _ensure(rootFolderId, clubFolder);

  Future<PublicFile> ensureResourcesFolder() => _ensure(rootFolderId, resourcesFolder);

  /// The folder of [team] under `Equipos/`, created when missing, and remembered in the team row.
  /// With a remembered id and without [verify] no request is made. [folderName] overrides the name
  /// (used to tell apart two teams with the same name). [subfolders] also creates
  /// Partidos/Entrenamientos/Documentos.
  Future<PublicFile> ensureTeamFolder(
    TeamRow team, {
    bool subfolders = false,
    bool verify = false,
    String? folderName,
  }) async {
    final knownId = team.driveFolderId;
    final knownName = team.driveFolderName;
    PublicFile folder;
    if (knownId != null && knownId.isNotEmpty && !verify) {
      folder = PublicFile(id: knownId, name: knownName ?? folderNameOf(team.name), isFolder: true);
    } else {
      final root = await ensureTeamsRoot();
      final name = folderName ?? (knownName?.isNotEmpty ?? false ? knownName! : folderNameOf(team.name));
      folder = await _ensure(root.id, name, team: team.name);
      if (folder.id != knownId || folder.name != knownName) {
        await (_db.update(_db.teams)..where((t) => t.id.equals(team.id))).write(
          TeamsCompanion(driveFolderId: Value(folder.id), driveFolderName: Value(folder.name)),
        );
      }
    }
    if (subfolders) {
      for (final sub in teamSubfolders) {
        await _ensure(folder.id, sub, team: team.name);
      }
    }
    return folder;
  }

  /// The "Preparar estructura" action (club administrator): Equipos, Compartido_Club,
  /// Recursos_y_Metodologia and one folder with subfolders per team, [batchSize] teams at a time
  /// (a club with 30 teams does not fire 120 requests at once). Safe to repeat. A team that fails
  /// is reported and the others go on; losing the connection or the permission stops the run.
  Future<PrepareStructureResult> prepareStructure(
    Iterable<TeamRow> teams, {
    int batchSize = 4,
    void Function(int done, int total)? onProgress,
  }) async {
    final list = teams.toList();
    final failed = <String>[];
    ClubPublicException? firstError;
    var prepared = 0;
    try {
      await ensureClubFolder();
      await ensureResourcesFolder();
      await ensureTeamsRoot();
    } on ClubPublicException catch (e) {
      return PrepareStructureResult(error: e, failed: [for (final t in list) t.name]);
    }
    // Two teams called the same would share a folder: tell them apart by category, then by id.
    final used = <String, int>{};
    final names = <String, String>{};
    for (final t in list) {
      final known = t.driveFolderName;
      var name = known != null && known.isNotEmpty ? known : folderNameOf(t.name);
      if (known == null || known.isEmpty) {
        if (used.containsKey(norm(name))) {
          final cat = t.category?.trim() ?? '';
          name = cat.isNotEmpty ? '$name ($cat)' : name;
          if (used.containsKey(norm(name))) name = '$name ${t.id.length > 4 ? t.id.substring(0, 4) : t.id}';
        }
      }
      used[norm(name)] = 1;
      names[t.id] = name;
    }
    var done = 0;
    for (var i = 0; i < list.length; i += batchSize) {
      final batch = list.skip(i).take(batchSize).toList();
      final results = await Future.wait([
        for (final t in batch)
          ensureTeamFolder(t, subfolders: true, folderName: names[t.id]).then<ClubPublicException?>(
            (_) => null,
            onError: (Object e) => e is ClubPublicException ? e : ClubPublicException(ClubPublicErrorKind.unknown, '$e'),
          ),
      ]);
      for (final (j, e) in results.indexed) {
        if (e == null) {
          prepared++;
        } else {
          failed.add(batch[j].name);
          firstError ??= e;
        }
      }
      done += batch.length;
      onProgress?.call(done, list.length);
      final stop = firstError;
      if (stop != null && (stop.kind == ClubPublicErrorKind.notConnected || stop.kind == ClubPublicErrorKind.offline)) {
        failed.addAll([for (final t in list.skip(i + batchSize)) t.name]);
        break;
      }
    }
    return PrepareStructureResult(prepared: prepared, failed: failed, error: firstError);
  }
}
