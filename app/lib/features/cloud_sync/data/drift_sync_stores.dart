import 'package:drift/drift.dart';

import '../../library/data/library_database.dart';
import 'local_sync_store.dart';

const profileAndTeamsFile = 'profile_and_teams.json';
const tagTemplatesFile = 'tag_templates.json';
const sessionsIndexFile = 'sessions_index.json';

/// One synced table. Rows travel as Drift's JSON (all columns except the key and [localColumns]).
class TableSyncStore<T extends Table, R extends DataClass> extends LocalSyncStore {
  TableSyncStore({
    required this.db,
    required this.table,
    required this.collection,
    required this.file,
    required this.fromJson,
    this.idColumns = const ['id'],
    this.localColumns = const {},
    this.newRowDefaults = const {},
    this.addedColumns = const {},
    this.omitWhenNull = const {},
    this.stampOf,
    this.canDelete,
    this.beforeUpsert,
    this.afterUpsert,
    this.afterDelete,
  });

  final LibraryDatabase db;
  final TableInfo<T, R> table;
  @override
  final String collection;
  @override
  final String file;
  final R Function(Map<String, dynamic> json) fromJson;

  /// Dart names of the key columns; the sync id joins their values with `|`.
  final List<String> idColumns;

  /// Columns that only mean something on this device: never sent, never overwritten.
  final Set<String> localColumns;

  /// Nullable columns added by a later schema: while null they do not count as a change, or every
  /// row would be stamped anew by the upgrade and win over edits made on other devices.
  final Set<String> addedColumns;

  /// Columns that are not even sent while null: a received row without them keeps its values.
  /// Only for columns that never go back to null once written.
  final Set<String> omitWhenNull;

  @override
  Map<String, Object?> hashedData(Map<String, Object?> data) => addedColumns.isEmpty
      ? data
      : {
          for (final e in data.entries)
            if (e.value != null || !addedColumns.contains(e.key)) e.key: e.value,
        };

  /// Values of [localColumns] for a row received from another device.
  final Map<String, Object?> newRowDefaults;
  final int Function(R row)? stampOf;

  /// Null return: delete. False keeps the row (it would take other data with it).
  final Future<bool> Function(R row)? canDelete;

  /// Adjusts a received row; null skips it (its parent is missing).
  final Future<Map<String, dynamic>?> Function(Map<String, dynamic> json)? beforeUpsert;
  final Future<void> Function(R row)? afterUpsert;
  final Future<void> Function(R row)? afterDelete;

  String _id(Map<String, dynamic> json) => [for (final c in idColumns) '${json[c]}'].join('|');

  Future<Map<String, R>> _rows() async => {
        for (final r in await db.select(table).get()) _id(r.toJson()): r,
      };

  Map<String, Object?> _data(R row) => {
        for (final e in row.toJson().entries)
          if (!idColumns.contains(e.key) &&
              !localColumns.contains(e.key) &&
              (e.value != null || !omitWhenNull.contains(e.key)))
            e.key: e.value,
      };

  @override
  Future<Map<String, Map<String, Object?>>> readAll() async {
    _cache = await _rows();
    return {for (final e in _cache.entries) e.key: _data(e.value)};
  }

  @override
  int baselineStamp(String id, Map<String, Object?> data) {
    final row = _cache[id];
    return row == null || stampOf == null ? 1 : stampOf!(row);
  }

  /// Rows of the last [readAll], only for [stampOf].
  Map<String, R> _cache = const {};

  @override
  Future<void> apply(Map<String, Map<String, Object?>> upserts, Set<String> deletes) async {
    final rows = await _rows();
    for (final MapEntry(key: id, value: data) in upserts.entries) {
      final old = rows[id]?.toJson();
      final parts = id.split('|');
      if (parts.length != idColumns.length) throw FormatException('Bad id $id in $collection');
      Map<String, dynamic>? json = {
        ...old ?? newRowDefaults,
        ...data,
        for (final (i, c) in idColumns.indexed) c: parts[i],
        for (final c in localColumns) c: old == null ? newRowDefaults[c] : old[c],
      };
      if (beforeUpsert != null) json = await beforeUpsert!(json);
      if (json == null) continue;
      final row = fromJson(json);
      // Not `insertOnConflictUpdate(row)`: a data class leaves nulls out, and they must be written.
      await db.into(table).insertOnConflictUpdate((row as dynamic).toCompanion(false) as Insertable<R>);
      await afterUpsert?.call(row);
    }
    for (final id in deletes) {
      final row = (await _rows())[id];
      if (row == null || (canDelete != null && !await canDelete!(row))) continue;
      await (db.delete(table)..whereSamePrimaryKey(row as Insertable<R>)).go();
      await afterDelete?.call(row);
    }
  }

  @override
  Stream<void> get changes => db.tableUpdates(TableUpdateQuery.onTable(table)).map((_) {});
}

/// The synced tables, parents before children.
class DriftSyncStores {
  DriftSyncStores(this.db, {this.onSessionTeam, this.onTeamDeleted});

  final LibraryDatabase db;

  /// Removes the rest of a team deleted elsewhere (its players and exercises), or the team screen
  /// would bring it back.
  final Future<void> Function(String teamId)? onTeamDeleted;

  /// Lets the preferences map of session teams follow the `sessions` table.
  final Future<void> Function(String sessionId, String? teamId)? onSessionTeam;

  Future<bool> _exists<T extends Table, R>(TableInfo<T, R> table, Expression<bool> Function(T t) where) async =>
      await (db.select(table)
            ..where(where)
            ..limit(1))
          .getSingleOrNull() !=
      null;

  late final clubs = TableSyncStore<$ClubsTable, ClubRow>(
    db: db,
    table: db.clubs,
    collection: 'clubs',
    file: profileAndTeamsFile,
    fromJson: ClubRow.fromJson,
    // An unnamed club never wins over one the user named.
    stampOf: (c) => c.name == kDefaultClubName ? 0 : 1,
  );

  late final coaches = TableSyncStore<$CoachProfilesTable, CoachProfileRow>(
    db: db,
    table: db.coachProfiles,
    collection: 'coaches',
    file: profileAndTeamsFile,
    fromJson: CoachProfileRow.fromJson,
  );

  late final teams = TableSyncStore<$TeamsTable, TeamRow>(
    db: db,
    table: db.teams,
    collection: 'teams',
    file: profileAndTeamsFile,
    fromJson: TeamRow.fromJson,
    afterDelete: (t) async => onTeamDeleted?.call(t.id),
  );

  late final assignments = TableSyncStore<$TeamAssignmentsTable, TeamAssignmentRow>(
    db: db,
    table: db.teamAssignments,
    collection: 'assignments',
    file: profileAndTeamsFile,
    fromJson: TeamAssignmentRow.fromJson,
    // The same coach/team/role created on two devices has two ids; only one can be stored.
    beforeUpsert: (j) async {
      final clash = await _exists(
        db.teamAssignments,
        (t) =>
            t.id.equals(j['id'] as String).not() &
            t.coachId.equals(j['coachId'] as String) &
            t.role.equals(j['role'] as String) &
            (j['teamId'] == null ? t.teamId.isNull() : t.teamId.equals(j['teamId'] as String)),
      );
      return clash ? null : j;
    },
  );

  late final templates = TableSyncStore<$TagTemplatesTable, TemplateRow>(
    db: db,
    table: db.tagTemplates,
    collection: 'templates',
    file: tagTemplatesFile,
    fromJson: TemplateRow.fromJson,
    stampOf: (t) => t.builtIn ? 0 : 1,
    canDelete: (t) async => !t.builtIn && !await _exists(db.tags, (g) => g.templateId.equals(t.id)),
  );

  late final tags = TableSyncStore<$TagsTable, TagRow>(
    db: db,
    table: db.tags,
    collection: 'tags',
    file: tagTemplatesFile,
    fromJson: TagRow.fromJson,
    stampOf: (t) => t.id.startsWith('builtin.') || t.id.contains('.tag.') || t.id.contains('.cat.') ? 0 : 1,
    beforeUpsert: (j) async =>
        await _exists(db.tagTemplates, (t) => t.id.equals(j['templateId'] as String)) ? j : null,
  );

  late final sessions = TableSyncStore<$SessionsTable, SessionRow>(
    db: db,
    table: db.sessions,
    collection: 'sessions',
    file: sessionsIndexFile,
    fromJson: SessionRow.fromJson,
    // The templates file is applied first: a missing template is a deleted one.
    beforeUpsert: (j) async {
      final template = j['templateId'] as String?;
      if (template != null && !await _exists(db.tagTemplates, (t) => t.id.equals(template))) j['templateId'] = null;
      return j;
    },
    afterUpsert: (s) async => onSessionTeam?.call(s.id, s.teamId),
    canDelete: (s) async => !await _exists(db.clips, (c) => c.sessionId.equals(s.id)),
  );

  late final clips = TableSyncStore<$ClipsTable, ClipRow>(
    db: db,
    table: db.clips,
    collection: 'clips',
    file: sessionsIndexFile,
    fromJson: ClipRow.fromJson,
    localColumns: const {'filePath'},
    newRowDefaults: const {'filePath': ''},
    stampOf: (c) => c.updatedAt.millisecondsSinceEpoch,
    beforeUpsert: (j) async =>
        await _exists(db.sessions, (s) => s.id.equals(j['sessionId'] as String)) ? j : null,
    // A clip without a file here waits in the cloud: mark it so it is shown as unavailable.
    afterUpsert: (c) async {
      if (c.filePath.isNotEmpty) return;
      await db.into(db.mediaAssets).insert(
            MediaAssetRow(clipId: c.id, sizeBytes: c.sizeBytes, state: 'remoteOnly'),
            mode: InsertMode.insertOrIgnore,
          );
    },
  );

  late final clipTags = TableSyncStore<$ClipTagsTable, ClipTagRow>(
    db: db,
    table: db.clipTags,
    collection: 'clipTags',
    file: sessionsIndexFile,
    fromJson: ClipTagRow.fromJson,
    idColumns: const ['clipId', 'tagId'],
    beforeUpsert: (j) async {
      if (!await _exists(db.clips, (c) => c.id.equals(j['clipId'] as String))) return null;
      // Event ids are unique: a second row with the same one would abort the whole sync.
      final event = j['eventId'] as String?;
      if (event != null &&
          await _exists(
            db.clipTags,
            (t) => t.eventId.equals(event) & (t.clipId.equals(j['clipId'] as String) & t.tagId.equals(j['tagId'] as String)).not(),
          )) {
        j['eventId'] = null;
      }
      return j;
    },
  );

  late final analysisProjects = TableSyncStore<$AnalysisProjectsTable, AnalysisProjectRow>(
    db: db,
    table: db.analysisProjects,
    collection: 'analysisProjects',
    file: sessionsIndexFile,
    fromJson: AnalysisProjectRow.fromJson,
    localColumns: const {'lastPositionMs'},
    newRowDefaults: const {'lastPositionMs': null},
    addedColumns: const {'periodCount', 'extraPeriodsJson', 'extraAnchorsJson', 'syncMode'},
    // A device that never got them (an older app in between) must not erase them elsewhere.
    omitWhenNull: const {'periodCount', 'extraPeriodsJson', 'extraAnchorsJson', 'syncMode'},
    stampOf: (p) => p.updatedAt.millisecondsSinceEpoch,
  );

  late final linkedMoments = TableSyncStore<$LinkedMomentsTable, LinkedMomentRow>(
    db: db,
    table: db.linkedMoments,
    collection: 'linkedMoments',
    file: sessionsIndexFile,
    fromJson: LinkedMomentRow.fromJson,
    addedColumns: const {
      'instantMs',
      'preMs',
      'postMs',
      'adjustMs',
      'period',
      'playerIdsJson',
      'rating',
      'note',
      'taggedAtEpochMs',
    },
    stampOf: (m) => m.updatedAt.millisecondsSinceEpoch,
  );

  late final media = MediaSyncStore(db);
}

/// Which clips have their video in Drive (`clipId`, `driveFileId`, `sizeBytes`, `sha256`). The
/// local upload state never travels.
class MediaSyncStore extends LocalSyncStore {
  MediaSyncStore(this.db);

  final LibraryDatabase db;

  @override
  String get collection => 'media';
  @override
  String get file => sessionsIndexFile;
  @override
  bool tracksDelete(String id) => false;

  @override
  Future<Map<String, Map<String, Object?>>> readAll() async {
    final query = db.select(db.mediaAssets).join([leftOuterJoin(db.clips, db.clips.id.equalsExp(db.mediaAssets.clipId))])
      ..where(db.mediaAssets.driveFileId.isNotNull());
    return {
      for (final r in await query.get())
        r.readTable(db.mediaAssets).clipId: {
          'driveFileId': r.readTable(db.mediaAssets).driveFileId,
          'sizeBytes': r.readTable(db.mediaAssets).sizeBytes,
          'sha256': r.readTableOrNull(db.clips)?.sha256,
        },
    };
  }

  @override
  Future<void> apply(Map<String, Map<String, Object?>> upserts, Set<String> deletes) async {
    for (final MapEntry(key: id, value: data) in upserts.entries) {
      final clip = await db.clip(id);
      if (clip == null) continue;
      final old = await (db.select(db.mediaAssets)..where((m) => m.clipId.equals(id))).getSingleOrNull();
      await db.into(db.mediaAssets).insertOnConflictUpdate(MediaAssetRow(
            clipId: id,
            driveFileId: data['driveFileId'] as String?,
            sizeBytes: data['sizeBytes'] as int? ?? clip.sizeBytes,
            state: clip.filePath.isEmpty ? 'remoteOnly' : 'uploaded',
            uploadedAt: old?.uploadedAt,
          ));
    }
  }

  @override
  Stream<void> get changes => db.tableUpdates(TableUpdateQuery.onTable(db.mediaAssets)).map((_) {});
}
