import 'dart:convert';
import 'dart:developer';

import 'package:drift/drift.dart';
import 'package:meta/meta.dart';
import 'package:uuid/uuid.dart';

import '../../analysis/domain/analysis_kind.dart';
import '../../club/club_role.dart';
import 'author_stamp.dart';
import 'clip_meta.dart';
import 'tag_authors.dart';
import 'templates.dart';

part 'library_database.g.dart';

// region Tables (SPEC §5.3)

enum SessionType { match, training, other }

@DataClassName('TemplateRow')
class TagTemplates extends Table {
  TextColumn get id => text()();

  /// Null for a built-in template (localized by id).
  TextColumn get name => text().nullable()();
  TextColumn get sport => text()();
  BoolColumn get builtIn => boolean().withDefault(const Constant(false))();
  IntColumn get schemaVersion => integer().withDefault(const Constant(TemplateSpec.schemaVersion))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SessionRow')
class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => textEnum<SessionType>()();
  DateTimeColumn get startedAt => dateTime()();
  TextColumn get templateId => text().nullable().references(TagTemplates, #id, onDelete: KeyAction.setNull)();

  /// Default author (analyst label) of the device that created the session; null for old sessions.
  TextColumn get author => text().nullable()();

  /// Stable analyst id of that device, for merging sessions from several taggers.
  TextColumn get authorId => text().nullable()();

  /// Club and team the session belongs to (opaque ids; teams live in the team catalogue, so no FK).
  TextColumn get clubId => text().nullable()();
  TextColumn get teamId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TagRow')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get templateId => text().references(TagTemplates, #id, onDelete: KeyAction.cascade)();

  /// Null for a built-in tag (localized by id).
  TextColumn get name => text().nullable()();
  IntColumn get color => integer()();
  IntColumn get position => integer()();

  /// Deleted from its template: no longer offered, but clips tagged with it keep showing it.
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ClipRow')
class Clips extends Table {
  /// The Camera's clip id.
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(Sessions, #id, onDelete: KeyAction.cascade)();

  /// The Viewer's save request; the live screen tags a clip by it before the clip id is known.
  TextColumn get requestId => text().nullable()();
  TextColumn get cameraId => text().nullable()();
  DateTimeColumn get requestedAt => dateTime()();

  /// Camera wall-clock time of the save.
  DateTimeColumn get cameraTime => dateTime().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get filePath => text()();
  IntColumn get sizeBytes => integer()();
  TextColumn get sha256 => text().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get notes => text().nullable()();

  /// v0.2, non-destructive trim.
  IntColumn get trimStartMs => integer().nullable()();
  IntColumn get trimEndMs => integer().nullable()();

  /// Who tagged/captured the clip (null for clips from before authorship; see [Sessions.author]).
  TextColumn get authorName => text().nullable()();
  TextColumn get authorRole => textEnum<ClubRole>().nullable()();
  TextColumn get authorDeviceId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  /// v10, provenance of a copy imported from the public library for editing (null: own clip).
  TextColumn get sourcePublishedId => text().nullable()();
  TextColumn get sourceSha256 => text().nullable()();
  DateTimeColumn get importedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// No foreign key on [tagId]: deleting a tag (and undoing it) keeps the clips' links, like the
/// session tag set did. Links to a tag that no longer exists are ignored.
@DataClassName('ClipTagRow')
@TableIndex(name: 'clip_tags_event_id', columns: {#eventId}, unique: true)
class ClipTags extends Table {
  TextColumn get clipId => text().references(Clips, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId => text()();

  /// Who applied the tag (multi-tagger flows fill these; null for tags written on this device alone).
  TextColumn get authorName => text().nullable()();
  TextColumn get authorRole => textEnum<ClubRole>().nullable()();
  TextColumn get authorDeviceId => text().nullable()();

  /// Id of the tagging event and its order on the host, to merge taggers (unique when not null).
  TextColumn get eventId => text().nullable()();
  IntColumn get hostSeq => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {clipId, tagId};
}

@DataClassName('ClubRow')
class Clubs extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// The shared Google Drive folder of the club's public library (null: not linked on this device).
  TextColumn get publicFolderId => text().nullable()();
  TextColumn get publicFolderName => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Local cache of what the club has published to its shared folder (the public library). Only the
/// published metadata lives here, never anything of the private library; [clipId] is the id the
/// clip has on the device that published it and no foreign key points at the local clips.
///
/// [id] is the remote id, `<teamKey>/<clipId>`. [downloaded]/[localClipId]/[localPath] say whether
/// a copy was imported into this device's library.
@DataClassName('PublishedClipRow')
@TableIndex(name: 'published_clips_scope_team', columns: {#scope, #teamId})
@TableIndex(name: 'published_clips_kind', columns: {#kind})
class PublishedClips extends Table {
  TextColumn get id => text()();
  TextColumn get clipId => text()();
  TextColumn get clubId => text().nullable()();
  TextColumn get teamId => text().nullable()();
  TextColumn get teamName => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get title => text()();
  TextColumn get notes => text().nullable()();

  /// What it was published with: a session or a recopilación (null: the clip alone).
  TextColumn get collectionName => text().nullable()();
  TextColumn get collectionKind => text().nullable()();
  IntColumn get trimStartMs => integer().nullable()();
  IntColumn get trimEndMs => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get authorName => text().nullable()();
  TextColumn get authorRole => textEnum<ClubRole>().nullable()();
  TextColumn get authorDeviceId => text().nullable()();

  /// JSON list of `{name, color, authorName, authorRole}`.
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  DateTimeColumn get publishedAt => dateTime()();
  TextColumn get videoFileId => text()();
  TextColumn get metaFileId => text()();
  TextColumn get sha256 => text().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  BoolColumn get downloaded => boolean().withDefault(const Constant(false))();
  TextColumn get localClipId => text().nullable()();
  TextColumn get localPath => text().nullable()();

  /// Drive file id of the published `<key>.thumb.jpg` (null: published without one).
  TextColumn get thumbFileId => text().nullable()();

  /// Stable id of the collection it was published with (null for metas that predate it).
  TextColumn get collectionId => text().nullable()();

  /// v10: 'video' | 'document' | 'image'. For a document [videoFileId] is the file id and
  /// [metaFileId] is ''.
  TextColumn get kind => text().withDefault(const Constant('video'))();
  TextColumn get mimeType => text().nullable()();
  TextColumn get webViewLink => text().nullable()();

  /// v10: 'team' | 'club' | 'resource'.
  TextColumn get scope => text().withDefault(const Constant('team'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// v10: link between two library items (document <-> video/session). The truth lives in the
/// `_links.json` of the Drive folder; this is the local mirror. No foreign keys.
@DataClassName('ContentLinkRow')
@TableIndex(name: 'content_links_from', columns: {#fromId})
@TableIndex(name: 'content_links_to', columns: {#toId})
class ContentLinks extends Table {
  TextColumn get id => text()();
  TextColumn get clubId => text().nullable()();
  TextColumn get fromId => text()();
  TextColumn get toId => text()();

  /// 'document' | 'video' | 'session'.
  TextColumn get kind => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get authorName => text().nullable()();

  /// Drive folder whose `_links.json` holds this link.
  TextColumn get folderId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A person of the club's staff. [analystId] links it to the device profile that owns it, if any.
@DataClassName('CoachProfileRow')
class CoachProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get clubId => text()();
  TextColumn get fullName => text()();
  TextColumn get analystId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A team of the club. Players, player categories and exercises still live in the team catalogue
/// (SharedPreferences, keyed by this id); only the identity of the team is here.
///
/// No foreign keys point at it ([Sessions.teamId], [TeamAssignments.teamId]): they keep working with
/// ids of teams that no longer exist, exactly as when teams lived in SharedPreferences. [clubId] is
/// null for a team created before any club exists (it is adopted by the first club).
@DataClassName('TeamRow')
class Teams extends Table {
  TextColumn get id => text()();
  TextColumn get clubId => text().nullable()();
  TextColumn get name => text()();

  /// Free-text age/level category ("Juvenil", "Senior"...).
  TextColumn get category => text().nullable()();
  TextColumn get season => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  /// v10: 'male' | 'female' | 'mixed'; and the team's folder in the club's Drive.
  TextColumn get gender => text().nullable()();
  TextColumn get driveFolderId => text().nullable()();
  TextColumn get driveFolderName => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A role of a coach in a team; a null [teamId] means the whole club (club administrators).
/// No foreign key on [teamId] (see [Teams]).
@DataClassName('TeamAssignmentRow')
class TeamAssignments extends Table {
  TextColumn get id => text()();
  TextColumn get clubId => text()();
  TextColumn get coachId => text()();
  TextColumn get teamId => text().nullable()();
  TextColumn get role => textEnum<ClubRole>()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {coachId, teamId, role},
      ];
}

/// v11: change journal of the Drive sync, one row per synced record. It is kept beside the data
/// (also while signed out), so no synced table needs sync columns. See `features/cloud_sync`.
@DataClassName('SyncEntryRow')
class SyncEntries extends Table {
  TextColumn get collection => text()();
  TextColumn get syncId => text()();
  TextColumn get contentHash => text()();

  /// Epoch milliseconds UTC. 0 for untouched built-in rows.
  IntColumn get updatedAt => integer()();

  /// Non-null: the record was deleted on some device (tombstone).
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get deviceId => text()();

  /// Stamp of the version the account held at the last sync (null: never synced). An entry whose
  /// stamp differs from it was changed here since.
  IntColumn get baseUpdatedAt => integer().nullable()();
  TextColumn get baseDeviceId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {collection, syncId};
}

/// v11: the Drive file behind each sync file, per account.
@DataClassName('SyncRemoteStateRow')
class SyncRemoteState extends Table {
  TextColumn get accountId => text()();
  TextColumn get fileName => text()();
  TextColumn get fileId => text()();
  TextColumn get headRevisionId => text().nullable()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, fileName};
}

/// v11: where the video of a clip is. [state]: `local|queued|uploading|uploaded|remoteOnly|error`;
/// a `remoteOnly` clip was received by sync and has an empty `Clips.filePath`. No foreign key:
/// rows of clips that no longer exist are ignored.
@DataClassName('MediaAssetRow')
class MediaAssets extends Table {
  TextColumn get clipId => text()();
  TextColumn get driveFileId => text().nullable()();
  IntColumn get sizeBytes => integer()();
  TextColumn get state => text()();
  TextColumn get error => text().nullable()();
  DateTimeColumn get uploadedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {clipId};
}

/// v12: an analysis project: a YouTube video being marked, or a match tagged live without video.
/// [id] is `yt:<videoId>` or `live:<uuid>`. Its marks are the [LinkedMoments] with that
/// `sessionId`; no foreign keys (projects and marks arrive by sync in any order).
@DataClassName('AnalysisProjectRow')
class AnalysisProjects extends Table {
  TextColumn get id => text()();
  TextColumn get kind => textEnum<AnalysisKind>()();
  TextColumn get title => text()();

  /// The video; a live project has none until it is linked to one.
  TextColumn get videoId => text().nullable()();
  TextColumn get url => text().nullable()();

  /// Opaque id of the team (see [Teams]).
  TextColumn get teamId => text().nullable()();
  TextColumn get opponent => text().nullable()();
  TextColumn get clubId => text().nullable()();
  TextColumn get authorName => text().nullable()();

  /// Install that runs the live clock (only it may resume the match).
  TextColumn get ownerDeviceId => text().nullable()();

  /// Live match clock: wall-clock milliseconds since epoch.
  IntColumn get kickoffEpochMs => integer().nullable()();
  IntColumn get firstHalfEndEpochMs => integer().nullable()();
  IntColumn get secondHalfKickoffEpochMs => integer().nullable()();
  IntColumn get matchEndEpochMs => integer().nullable()();

  /// Length of each period (see [periodCount]); null in a free match.
  IntColumn get halfDurationMs => integer().nullable()();

  /// Video position of each kickoff, set when synchronizing a live project with its video.
  /// Periods 1 and 2 only; the rest are in [extraAnchorsJson].
  IntColumn get anchorFirstMs => integer().nullable()();
  IntColumn get anchorSecondMs => integer().nullable()();

  /// Where the player was left on this device (never synced).
  IntColumn get lastPositionMs => integer().nullable()();
  BoolColumn get isMatchActive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  // v13. Once written they never go back to null (empty: `0`, `[]`, `{}`), so that the sync can
  // leave nulls out.

  /// Expected periods; null in older matches (two halves), 0 in a free match.
  IntColumn get periodCount => integer().nullable()();

  /// The end of the second period and the periods from the third on:
  /// `[{"n":2,"e":ms},{"n":3,"s":ms,"e":ms}]` (epoch ms). See `project_periods.dart`.
  TextColumn get extraPeriodsJson => text().nullable()();

  /// Video position of the periods from the third on: `{"3":ms}`.
  TextColumn get extraAnchorsJson => text().nullable()();

  /// How the linked video was recorded; null: not chosen (see `videoSyncModeOf`).
  TextColumn get syncMode => textEnum<VideoSyncMode>().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// v11: a moment marked on a video that is not stored here (YouTube) or, since v12, during a live
/// match. [sessionId] is the id of its [AnalysisProjects] row and has no foreign key.
@DataClassName('LinkedMomentRow')
@TableIndex(name: 'linked_moments_source', columns: {#sourceRef})
class LinkedMoments extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text()();

  /// 'youtube' or 'live' (see [youtubeSourceType] and [liveSourceType]).
  TextColumn get sourceType => text()();

  /// The video id; for a live mark, the project id.
  TextColumn get sourceRef => text()();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();
  TextColumn get title => text().nullable()();

  /// JSON list of tag ids.
  TextColumn get tagIdsJson => text().withDefault(const Constant('[]'))();
  TextColumn get authorName => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  // v12, all null in older marks (instant = startMs, pre = 0, post = endMs - startMs).

  /// The marked instant (video position, or time since the kickoff): [startMs] and [endMs] are
  /// derived from it.
  IntColumn get instantMs => integer().nullable()();
  IntColumn get preMs => integer().nullable()();
  IntColumn get postMs => integer().nullable()();

  /// Fine tuning on the video, kept when synchronizing again.
  IntColumn get adjustMs => integer().nullable()();

  /// Half of the match, 1 or 2.
  IntColumn get period => integer().nullable()();

  /// JSON list of player ids; a clip takes the first one.
  TextColumn get playerIdsJson => text().nullable()();

  /// A `ClipRating` name.
  TextColumn get rating => text().nullable()();
  TextColumn get note => text().nullable()();

  /// Wall-clock time of the tap, milliseconds since epoch.
  IntColumn get taggedAtEpochMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

// endregion

/// Id of the club an install creates by itself, the same everywhere so two installs do not end up
/// with two clubs. The `seed` prefix makes the sync treat it as older than any edit.
const kDefaultClubId = 'seed.club';

/// Name stored in a club nobody has named yet; the UI shows it translated.
const kDefaultClubName = 'Mi club';

/// Data from outside the database that the v6 migration (and a fresh install) uses to create the
/// default club: the device profile and the team of each session kept in the team catalogue.
@immutable
class ClubSeed {
  const ClubSeed({
    this.clubName = '',
    this.ownerName = '',
    this.ownerAnalystId,
    this.teamBySession = const {},
  });

  final String clubName;
  final String ownerName;
  final String? ownerAnalystId;
  final Map<String, String> teamBySession;
}

/// A template with its tags in order.
@immutable
class TemplateContent {
  const TemplateContent({required this.template, required this.tags});

  final TemplateRow template;
  final List<TagRow> tags;
}

/// A library row: a session and how many clips it holds.
@immutable
class SessionSummary {
  const SessionSummary({required this.session, required this.clipCount});

  final SessionRow session;
  final int clipCount;
}

/// A clip with the ids of its tags and its [meta] (rating and player). [tagIds] only holds real
/// tags: the rating and the player live in the same link table but are kept apart here.
@immutable
class ClipEntry {
  const ClipEntry({required this.clip, required this.tagIds, this.meta = ClipMeta.none});

  final ClipRow clip;
  final List<String> tagIds;
  final ClipMeta meta;
}

/// The Viewer's clip library (SPEC §5.3), Android only. Clip files live next to it; this only
/// records their paths.
@DriftDatabase(
  tables: [
    TagTemplates,
    Sessions,
    Tags,
    Clips,
    ClipTags,
    Clubs,
    CoachProfiles,
    TeamAssignments,
    Teams,
    PublishedClips,
    ContentLinks,
    SyncEntries,
    SyncRemoteState,
    MediaAssets,
    LinkedMoments,
    AnalysisProjects,
  ],
)
class LibraryDatabase extends _$LibraryDatabase {
  /// [legacyTagsJson] is the tag set the Viewer kept in shared_preferences (`viewer.tags`); on
  /// first creation it becomes a template of its own, with the same tag ids.
  LibraryDatabase(super.e, {this.legacyTagsJson, this.legacyTeamsJson, this.clubSeed, String Function()? newId})
      : _newId = newId ?? const Uuid().v4;

  final String? legacyTagsJson;

  /// The team list TeamsPage kept in shared_preferences (`vincerehandball.teams.v1`); creating the
  /// database or upgrading it to v7 copies the identity of each team into [teams] (same ids).
  final String? legacyTeamsJson;

  /// What the v5 → v6 migration needs from outside the database (device profile, session teams).
  final ClubSeed? clubSeed;
  final String Function() _newId;

  /// 1: first library. 2: categories merged into tags (one label per clip). 3: deleted tags are
  /// archived instead of removed.
  /// 4: sessions record their author (label and analyst id).
  /// 5: quick notes on clips (removed in 6).
  /// 6: club, coach profiles and team assignments; sessions know their club and team; clips and
  /// clip tags record their author; quick notes are gone.
  /// 7: teams move from SharedPreferences to the [teams] table (same ids).
  /// 8: the club's public library: [publishedClips] cache and the linked shared folder on [clubs].
  /// 9: published clips cache the thumbnail file id and the stable collection id.
  /// 10: club at scale: team gender/Drive folder, published scope/kind, [contentLinks], clip provenance.
  /// 11: Drive sync journal and remote state, media assets and linked (YouTube) moments.
  /// 12: analysis projects (YouTube and live matches) and the v12 columns of the moments.
  /// 13: analysis projects: any number of periods and the video sync mode.
  @override
  int get schemaVersion => 13;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          for (final t in BuiltInTemplates.all) {
            await _insertTemplate(t, builtIn: true);
          }
          await _migrateLegacyTags();
          await importLegacyTeams(legacyTeamsJson);
        },
        // Each version adds its step here (see test/library/migration_test.dart).
        onUpgrade: (m, from, to) async {
          // Off while tables are rebuilt, so dropping the old clips table does not cascade.
          await customStatement('PRAGMA foreign_keys = OFF');
          if (from < 2) await _mergeCategoriesIntoTags(m);
          if (from < 3) await m.addColumn(tags, tags.archived);
          if (from < 4) {
            await m.addColumn(sessions, sessions.author);
            await m.addColumn(sessions, sessions.authorId);
          }
          if (from < 6) await _migrateToClubs(m);
          if (from < 7 && to >= 7) await _migrateTeams(m);
          if (from < 8 && to >= 8) await _migratePublicLibrary(m);
          if (from < 9 && to >= 9) await _migrateCloudIndex(m);
          if (from < 10 && to >= 10) await _migrateClubScale(m);
          if (from < 11 && to >= 11) await _migrateSync(m);
          if (from < 12 && to >= 12) await _migrateAnalysis(m);
          if (from < 13 && to >= 13) await _migratePeriods(m);
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // region Templates

  Future<List<TemplateRow>> templates() =>
      (select(tagTemplates)..orderBy([(t) => OrderingTerm.desc(t.builtIn), (t) => OrderingTerm.asc(t.id)])).get();

  Stream<List<TemplateRow>> watchTemplates() =>
      (select(tagTemplates)..orderBy([(t) => OrderingTerm.desc(t.builtIn), (t) => OrderingTerm.asc(t.id)])).watch();

  Future<TemplateContent?> templateContent(String id) async {
    final template = await (select(tagTemplates)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (template == null) return null;
    final tgs = await (select(tags)
          ..where((t) => t.templateId.equals(id) & t.archived.not())
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    return TemplateContent(template: template, tags: tgs);
  }

  /// Every tag, archived ones included, for showing clips of any session.
  Future<List<TagRow>> allTags() => select(tags).get();

  /// Creates a user-owned template without importing a file.
  Future<String> createTemplate({required String name, required String sport}) => transaction(() async {
        final id = _newId();
        await _insertTemplate(
          TemplateSpec(id: id, name: name.trim(), sport: sport.trim().isEmpty ? 'generic' : sport.trim()),
          builtIn: false,
        );
        return id;
      });

  /// Renames a user-owned template. Built-in template names remain localized.
  Future<void> updateTemplateName(String id, String name) async {
    await (update(tagTemplates)..where((t) => t.id.equals(id) & t.builtIn.not()))
        .write(TagTemplatesCompanion(name: Value(name.trim())));
  }

  /// First-run data: adds [spec] as a template the user owns (editable and deletable) when the
  /// library is still empty (no session and no template of the user's). True when it was added.
  Future<bool> seedTemplateIfLibraryEmpty(TemplateSpec spec) => transaction(() async {
        final count = sessions.id.count();
        final sessionCount =
            await (selectOnly(sessions)..addColumns([count])).map((r) => r.read(count) ?? 0).getSingle();
        final owned = (await templates()).where((t) => !t.builtIn).length;
        if (sessionCount > 0 || owned > 0) return false;
        await _insertTemplate(spec, builtIn: false);
        return true;
      });

  /// Adds an imported template (new ids) and returns its id. Kept for internal compatibility;
  /// the app's template editor no longer asks users to import JSON files.
  Future<String> importTemplate(TemplateSpec spec) => transaction(() async {
        final id = _newId();
        await _insertTemplate(
          TemplateSpec(
            id: id,
            name: spec.name,
            sport: spec.sport,
            tags: [for (final t in spec.tags) LabelSpec(id: _newId(), name: t.name, color: t.color)],
          ),
          builtIn: false,
        );
        return id;
      });

  /// The template as stored; built-in names stay null (the caller localizes them for export).
  Future<TemplateSpec?> exportTemplate(String id) async {
    final c = await templateContent(id);
    if (c == null) return null;
    return TemplateSpec(
      id: c.template.id,
      name: c.template.name,
      sport: c.template.sport,
      tags: [for (final r in c.tags) LabelSpec(id: r.id, name: r.name, color: r.color)],
    );
  }

  /// Sessions keep their clips; they just lose the template.
  Future<void> deleteTemplate(String id) => (delete(tagTemplates)..where((t) => t.id.equals(id))).go();

  /// Makes [labels] the tags of [templateId], in that order. Missing ones are archived, so clips
  /// tagged with them keep their label (see [Tags.archived]).
  Future<void> replaceTags(String templateId, List<LabelSpec> labels) => transaction(() async {
        final removed = update(tags)..where((t) => t.templateId.equals(templateId));
        if (labels.isEmpty) {
          await removed.write(const TagsCompanion(archived: Value(true)));
        } else {
          await (update(tags)..where((t) => t.templateId.equals(templateId) & t.id.isNotIn(_ids(labels))))
              .write(const TagsCompanion(archived: Value(true)));
        }
        for (final (i, l) in labels.indexed) {
          await into(tags).insertOnConflictUpdate(
            TagRow(id: l.id!, templateId: templateId, name: l.name, color: l.color, position: i, archived: false),
          );
        }
      });

  static List<String> _ids(List<LabelSpec> labels) => [for (final l in labels) l.id!];

  Future<void> _insertTemplate(TemplateSpec t, {required bool builtIn}) async {
    await into(tagTemplates).insert(TagTemplatesCompanion.insert(
      id: t.id!,
      name: Value(t.name),
      sport: t.sport,
      builtIn: Value(builtIn),
    ));
    if (t.tags.isNotEmpty) {
      await batch((b) {
        b.insertAll(tags, [
          for (final (i, g) in t.tags.indexed)
            TagsCompanion.insert(id: g.id!, templateId: t.id!, name: Value(g.name), color: g.color, position: i),
        ]);
      });
    }
  }

  /// v1 → v2: one label per clip. Every template's categories become tags of it, with the same
  /// id, name and colour (built-in templates: before their tags, as [BuiltInTemplates] lists them
  /// now; user templates: after). A category whose name a tag of the template already has is not
  /// copied; its clips get that tag instead. A clip with a category and no tag gets the category
  /// as its tag (a clip with both keeps its tag). Then the categories table and the clips'
  /// category column go.
  Future<void> _mergeCategoriesIntoTags(Migrator m) async {
    final templateRows = await customSelect('SELECT id, built_in FROM tag_templates').get();
    // Category id → the tag id its clips get.
    final tagFor = <String, String>{};
    for (final t in templateRows) {
      final templateId = t.read<String>('id');
      final builtIn = t.read<bool>('built_in');
      final cats = await customSelect(
        'SELECT id, name, color FROM categories WHERE template_id = ? ORDER BY position',
        variables: [Variable(templateId)],
      ).get();
      if (cats.isEmpty) continue;
      final existing = await customSelect(
        'SELECT id, name FROM tags WHERE template_id = ? ORDER BY position',
        variables: [Variable(templateId)],
      ).get();
      String key(String id, String? name) => (name ?? id.split('.').last).trim().toLowerCase();
      final byName = {for (final r in existing) key(r.read<String>('id'), r.read<String?>('name')): r.read<String>('id')};
      final added = <(String, String?, int)>[];
      for (final c in cats) {
        final id = c.read<String>('id');
        final name = c.read<String?>('name');
        final same = byName[key(id, name)];
        if (same != null) {
          tagFor[id] = same;
        } else {
          tagFor[id] = id;
          byName[key(id, name)] = id;
          added.add((id, name, c.read<int>('color')));
        }
      }
      final order = builtIn
          ? [for (final a in added) a.$1, for (final r in existing) r.read<String>('id')]
          : [for (final r in existing) r.read<String>('id'), for (final a in added) a.$1];
      for (final (id, name, color) in added) {
        await customStatement(
          'INSERT OR IGNORE INTO tags (id, template_id, name, color, position) VALUES (?, ?, ?, ?, 0)',
          [id, templateId, name, color],
        );
      }
      for (final (i, id) in order.indexed) {
        await customStatement('UPDATE tags SET position = ? WHERE id = ? AND template_id = ?', [i, id, templateId]);
      }
    }
    final categorized = await customSelect(
      'SELECT id, category_id FROM clips WHERE category_id IS NOT NULL '
      'AND NOT EXISTS (SELECT 1 FROM clip_tags WHERE clip_tags.clip_id = clips.id)',
    ).get();
    for (final c in categorized) {
      final categoryId = c.read<String>('category_id');
      await customStatement(
        'INSERT OR IGNORE INTO clip_tags (clip_id, tag_id) VALUES (?, ?)',
        [c.read<String>('id'), tagFor[categoryId] ?? categoryId],
      );
    }
    // Rebuilds clips without the column (and its reference to categories), keeping every row.
    // Columns added in later versions do not exist yet in this old table (they are added by their own step).
    await m.alterTable(TableMigration(clips, newColumns: [clips.authorName, clips.authorRole, clips.authorDeviceId, clips.sourcePublishedId, clips.sourceSha256, clips.importedAt]));
    await customStatement('DROP TABLE IF EXISTS categories');
  }

  /// `[{"id": "good", "color": 4282622023}, {"id": "…", "name": "Contra", "color": …}]`
  Future<void> _migrateLegacyTags() async {
    final raw = legacyTagsJson;
    if (raw == null) return;
    final List<LabelSpec> labels;
    try {
      labels = [
        for (final j in jsonDecode(raw) as List<dynamic>)
          LabelSpec(
            id: (j as Map<String, dynamic>)['id'] as String,
            name: j['name'] as String?,
            color: j['color'] as int,
          ),
      ];
    } catch (e) {
      log('Legacy tags not migrated: $e', name: 'library');
      return;
    }
    if (labels.isEmpty) return;
    await _insertTemplate(
      TemplateSpec(id: BuiltInTemplates.migrated, sport: 'generic', tags: labels),
      builtIn: false,
    );
  }

  // endregion

  // region Sessions

  /// Sessions newest first, with their clip counts. [teamIds] limits them to those teams (null: no
  /// limit); [includeUnassigned] also keeps sessions without a team (old ones), which only the device
  /// owner and club administrators see. Interface visibility, not security (see `visibleTeamIdsProvider`).
  Stream<List<SessionSummary>> watchSessions({Set<String>? teamIds, bool includeUnassigned = true}) {
    final count = clips.id.count();
    final query = select(sessions).join([leftOuterJoin(clips, clips.sessionId.equalsExp(sessions.id))])
      ..addColumns([count])
      ..groupBy([sessions.id])
      ..orderBy([OrderingTerm.desc(sessions.startedAt)]);
    if (teamIds != null) {
      final inTeams = sessions.teamId.isIn(teamIds.toList());
      query.where(includeUnassigned ? inTeams | sessions.teamId.isNull() : inTeams);
    }
    return query.watch().map((rows) => [
          for (final r in rows) SessionSummary(session: r.readTable(sessions), clipCount: r.read(count) ?? 0),
        ]);
  }

  Future<SessionRow?> latestSession() =>
      (select(sessions)
            ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
            ..limit(1))
          .getSingleOrNull();

  Future<SessionRow?> session(String id) => (select(sessions)..where((s) => s.id.equals(id))).getSingleOrNull();

  /// Updates the editable session title without changing its clips or tag template.
  Future<void> updateSessionName(String id, String name) =>
      (update(sessions)..where((s) => s.id.equals(id))).write(SessionsCompanion(name: Value(name.trim())));

  /// Changes the label folder used by a session without altering its existing clip tags.
  Future<void> updateSessionTemplate(String id, String? templateId) =>
      (update(sessions)..where((s) => s.id.equals(id)))
          .write(SessionsCompanion(templateId: Value(templateId)));

  Future<SessionRow> createSession({
    required String name,
    required SessionType type,
    String? templateId,
    DateTime? startedAt,
    String? author,
    String? authorId,
    String? clubId,
    String? teamId,
  }) async {
    final row = SessionRow(
      id: _newId(),
      name: name,
      type: type,
      startedAt: startedAt ?? DateTime.now(),
      templateId: templateId,
      author: author,
      authorId: authorId,
      clubId: clubId,
      teamId: teamId == null || teamId.isEmpty ? null : teamId,
    );
    await into(sessions).insert(row);
    return row;
  }

  /// Sets (or clears) the team of a session.
  Future<void> updateSessionTeam(String id, String? teamId) => (update(sessions)..where((s) => s.id.equals(id)))
      .write(SessionsCompanion(teamId: Value(teamId == null || teamId.isEmpty ? null : teamId)));

  /// Copies team assignments kept elsewhere (the team catalogue) into sessions that have none yet.
  Future<void> adoptSessionTeams(Map<String, String> teamBySession) async {
    if (teamBySession.isEmpty) return;
    await transaction(() async {
      for (final e in teamBySession.entries) {
        await (update(sessions)..where((s) => s.id.equals(e.key) & s.teamId.isNull()))
            .write(SessionsCompanion(teamId: Value(e.value)));
      }
    });
  }

  /// Paths belonging to a session, queried before files are staged for deletion.
  Future<List<String>> sessionClipFiles(String id) => (selectOnly(clips)
        ..addColumns([clips.filePath])
        ..where(clips.sessionId.equals(id)))
      .map((r) => r.read(clips.filePath)!)
      .get();

  /// Deletes the session and its clips; returns the clip files to remove.
  Future<List<String>> deleteSession(String id) => transaction(() async {
        final files = await (selectOnly(clips)
              ..addColumns([clips.filePath])
              ..where(clips.sessionId.equals(id)))
            .map((r) => r.read(clips.filePath)!)
            .get();
        await (delete(sessions)..where((s) => s.id.equals(id))).go();
        return files;
      });

  // endregion

  // region Clips

  Future<void> addClip(ClipsCompanion clip) => into(clips).insertOnConflictUpdate(clip);

  /// Total bytes and number of clips in the library (Settings → storage).
  Future<(int bytes, int clips)> usage() async {
    final (bytes, count) = (clips.sizeBytes.sum(), clips.id.count());
    final row = await (selectOnly(clips)..addColumns([bytes, count])).getSingle();
    return (row.read(bytes) ?? 0, row.read(count) ?? 0);
  }

  Future<ClipRow?> clip(String id) => (select(clips)..where((c) => c.id.equals(id))).getSingleOrNull();

  /// Clips of a session with their tag ids, newest first.
  Stream<List<ClipEntry>> watchSessionClips(String sessionId) {
    final query = (select(clips)
          ..where((c) => c.sessionId.equals(sessionId))
          ..orderBy([(c) => OrderingTerm.desc(c.requestedAt)]))
        .join([leftOuterJoin(clipTags, clipTags.clipId.equalsExp(clips.id))]);
    return query.watch().map((rows) {
      final byId = <String, (ClipRow, List<String>)>{};
      for (final r in rows) {
        final c = r.readTable(clips);
        final entry = byId.putIfAbsent(c.id, () => (c, <String>[]));
        if (r.readTableOrNull(clipTags) case final link?) entry.$2.add(link.tagId);
      }
      return [for (final (c, t) in byId.values) _entry(c, t)];
    });
  }

  /// Who applied each tag, by clip id, for the clips of a session (meta links excluded).
  Stream<Map<String, List<TagAuthorEntry>>> watchSessionTagAuthors(String sessionId) {
    final query = select(clipTags).join([innerJoin(clips, clips.id.equalsExp(clipTags.clipId))])
      ..where(clips.sessionId.equals(sessionId));
    return query.watch().map((rows) {
      final byClip = <String, List<TagAuthorEntry>>{};
      for (final r in rows) {
        final t = r.readTable(clipTags);
        if (ClipMeta.isMetaId(t.tagId)) continue;
        byClip.putIfAbsent(t.clipId, () => []).add(
              TagAuthorEntry(tagId: t.tagId, name: t.authorName, role: t.authorRole, deviceId: t.authorDeviceId),
            );
      }
      return byClip;
    });
  }

  /// Every clip of every session with its tag ids, oldest first (cross-session recopilaciones).
  Future<List<ClipEntry>> allClipEntries() async {
    final query = (select(clips)..orderBy([(c) => OrderingTerm.asc(c.requestedAt)]))
        .join([leftOuterJoin(clipTags, clipTags.clipId.equalsExp(clips.id))]);
    final rows = await query.get();
    final byId = <String, (ClipRow, List<String>)>{};
    for (final r in rows) {
      final c = r.readTable(clips);
      final entry = byId.putIfAbsent(c.id, () => (c, <String>[]));
      if (r.readTableOrNull(clipTags) case final link?) entry.$2.add(link.tagId);
    }
    return [for (final (c, t) in byId.values) _entry(c, t)];
  }

  /// Splits a clip's link ids into its real tags and its meta (rating, player).
  static ClipEntry _entry(ClipRow clip, List<String> links) => ClipEntry(
        clip: clip,
        tagIds: [
          for (final id in links)
            if (!ClipMeta.isMetaId(id)) id,
        ],
        meta: ClipMeta.fromLinkIds(links),
      );

  /// Fills in what the Viewer learned about a clip after storing it.
  Future<void> updateClip(String id, ClipsCompanion fields) =>
      (update(clips)..where((c) => c.id.equals(id))).write(fields.copyWith(updatedAt: Value(DateTime.now())));

  /// Replaces the tags of a clip. Its rating and player ([setClipMeta]) are left as they are.
  /// Tags the clip already has are kept as they are (with the author they came with); each new
  /// one is stamped with [author], the person tagging on this device.
  Future<void> setClipTags(String clipId, Iterable<String> tagIds, {AuthorStamp? author}) => transaction(() async {
        final wanted = tagIds.where((id) => !ClipMeta.isMetaId(id)).toSet();
        final existing = await (select(clipTags)
              ..where((t) => t.clipId.equals(clipId) & t.tagId.like('$clipMetaPrefix%').not()))
            .get();
        final have = {for (final r in existing) r.tagId};
        final drop = have.difference(wanted);
        if (drop.isNotEmpty) {
          await (delete(clipTags)..where((t) => t.clipId.equals(clipId) & t.tagId.isIn(drop))).go();
        }
        await batch((b) => b.insertAll(clipTags, [
              for (final id in wanted.difference(have))
                ClipTagsCompanion.insert(
                  clipId: clipId,
                  tagId: id,
                  authorName: Value(author?.name),
                  authorRole: Value(author?.role),
                  authorDeviceId: Value(author?.deviceId),
                ),
            ]));
        await updateClip(clipId, const ClipsCompanion());
      });

  /// A tag another tagger added (multi-tagger). One row per clip+tag: the first writer, the one
  /// with the lowest [hostSeq], keeps the authorship. Replaying the same event changes nothing.
  Future<void> applyRemoteTagAdd(
    String clipId,
    String tagId, {
    required AuthorStamp author,
    required String eventId,
    required int hostSeq,
  }) =>
      transaction(() async {
        final row = await (select(clipTags)..where((t) => t.clipId.equals(clipId) & t.tagId.equals(tagId)))
            .getSingleOrNull();
        if (row == null) {
          await into(clipTags).insert(
            ClipTagsCompanion.insert(
              clipId: clipId,
              tagId: tagId,
              authorName: Value(author.name),
              authorRole: Value(author.role),
              authorDeviceId: Value(author.deviceId),
              eventId: Value(eventId),
              hostSeq: Value(hostSeq),
            ),
            mode: InsertMode.insertOrIgnore,
          );
        } else if (row.eventId != eventId && (row.hostSeq == null || row.hostSeq! > hostSeq)) {
          // A lower hostSeq arrived late (or the row had none): this writer was first.
          await (update(clipTags)..where((t) => t.clipId.equals(clipId) & t.tagId.equals(tagId))).write(
            ClipTagsCompanion(
              authorName: Value(author.name),
              authorRole: Value(author.role),
              authorDeviceId: Value(author.deviceId),
              eventId: Value(eventId),
              hostSeq: Value(hostSeq),
            ),
          );
        }
        await updateClip(clipId, const ClipsCompanion());
      });

  /// A tag another tagger removed. It wins only when its [hostSeq] is higher than the row's.
  Future<void> applyRemoteTagRemove(String clipId, String tagId, {required int hostSeq}) => transaction(() async {
        await (delete(clipTags)
              ..where((t) =>
                  t.clipId.equals(clipId) &
                  t.tagId.equals(tagId) &
                  (t.hostSeq.isNull() | t.hostSeq.isSmallerThanValue(hostSeq))))
            .go();
        await updateClip(clipId, const ClipsCompanion());
      });

  /// Records the id and host order of one of this device's own tag events on its row.
  Future<void> stampTagEvent(String clipId, String tagId, {required String eventId, required int hostSeq}) =>
      (update(clipTags)..where((t) => t.clipId.equals(clipId) & t.tagId.equals(tagId) & t.eventId.isNull()))
          .write(ClipTagsCompanion(eventId: Value(eventId), hostSeq: Value(hostSeq)));

  /// Replaces the rating and the player of a clip. Its tags are left as they are.
  Future<void> setClipMeta(String clipId, ClipMeta meta) => transaction(() async {
        await (delete(clipTags)..where((t) => t.clipId.equals(clipId) & t.tagId.like('$clipMetaPrefix%'))).go();
        await batch((b) => b.insertAll(clipTags, [
              for (final id in meta.toLinkIds()) ClipTagsCompanion.insert(clipId: clipId, tagId: id),
            ]));
        await updateClip(clipId, const ClipsCompanion());
      });

  /// The clip saved by request [requestId] (or with that clip id, for clips stored without one),
  /// if it is in the library yet.
  Future<String?> clipIdForRequest(String requestId) async {
    final row = await (selectOnly(clips)
          ..addColumns([clips.id])
          ..where(clips.requestId.equals(requestId) | clips.id.equals(requestId))
          ..limit(1))
        .getSingleOrNull();
    return row?.read(clips.id);
  }

  /// Paths belonging to clips, queried before files are staged for deletion.
  Future<List<String>> clipFiles(Iterable<String> ids) {
    final list = ids.toList();
    if (list.isEmpty) return Future.value(const <String>[]);
    return (selectOnly(clips)
          ..addColumns([clips.filePath])
          ..where(clips.id.isIn(list)))
        .map((r) => r.read(clips.filePath)!)
        .get();
  }

  /// Deletes clips; returns their files to remove.
  Future<List<String>> deleteClips(Iterable<String> ids) => transaction(() async {
        final list = ids.toList();
        final files = await (selectOnly(clips)
              ..addColumns([clips.filePath])
              ..where(clips.id.isIn(list)))
            .map((r) => r.read(clips.filePath)!)
            .get();
        await (delete(clips)..where((c) => c.id.isIn(list))).go();
        return files;
      });

  // endregion

  // region Teams

  /// v6 to v7: creates [teams] and fills it from [legacyTeamsJson]. Nothing is removed from
  /// SharedPreferences, so a failed import can be repeated with [importLegacyTeams].
  Future<void> _migrateTeams(Migrator m) async {
    await m.createTable(teams);
    await importLegacyTeams(legacyTeamsJson);
  }

  /// Copies the teams of the legacy JSON list that are not in [teams] yet (by id). Idempotent:
  /// running it again never duplicates or renames an existing row. Malformed entries are skipped.
  /// Returns how many teams were added.
  Future<int> importLegacyTeams(String? json) async {
    if (json == null || json.isEmpty) return 0;
    final List<dynamic> decoded;
    try {
      final value = jsonDecode(json);
      if (value is! List) return 0;
      decoded = value;
    } catch (_) {
      return 0;
    }
    final club = await _firstClub();
    final now = DateTime.now();
    var added = 0;
    for (final value in decoded) {
      if (value is! Map || value['id'] is! String || value['name'] is! String) continue;
      final id = value['id'] as String;
      if (id.isEmpty) continue;
      final exists = await (select(teams)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (exists != null) continue;
      final category = value['category'];
      await into(teams).insert(TeamRow(
        id: id,
        clubId: club?.id,
        name: value['name'] as String,
        category: category is String && category.trim().isNotEmpty ? category.trim() : null,
        season: null,
        createdAt: now,
      ));
      added++;
    }
    return added;
  }

  Future<ClubRow?> _firstClub() => (select(clubs)
        ..orderBy([(c) => OrderingTerm.asc(c.createdAt)])
        ..limit(1))
      .getSingleOrNull();

  static const _teamOrder = CustomExpression<int>('rowid');

  /// Every team, in creation order.
  Future<List<TeamRow>> allTeams() =>
      (select(teams)..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(_teamOrder)])).get();

  Stream<List<TeamRow>> watchTeams() =>
      (select(teams)..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(_teamOrder)])).watch();

  /// Adds a team (nothing happens when [id] exists) in [clubId], else the club of this install.
  Future<void> insertTeam({
    required String id,
    required String name,
    String? category,
    String? season,
    String? clubId,
  }) async {
    final club = clubId ?? (await _firstClub())?.id;
    await into(teams).insert(
      TeamRow(
        id: id,
        clubId: club,
        name: name.trim(),
        category: _blankToNull(category),
        season: _blankToNull(season),
        createdAt: DateTime.now(),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<void> updateTeam(String id, {required String name, String? category, String? season}) =>
      (update(teams)..where((t) => t.id.equals(id))).write(TeamsCompanion(
        name: Value(name.trim()),
        category: Value(_blankToNull(category)),
        season: Value(_blankToNull(season)),
      ));

  /// Deletes the team row only. Sessions and assignments that mention its id are left alone, as
  /// before; the caller removes the rest of the team's data.
  Future<void> deleteTeam(String id) => (delete(teams)..where((t) => t.id.equals(id))).go();

  /// Teams created before any club exists belong to the first club once it does.
  Future<void> adoptOrphanTeams(String clubId) =>
      (update(teams)..where((t) => t.clubId.isNull())).write(TeamsCompanion(clubId: Value(clubId)));

  static String? _blankToNull(String? v) {
    final t = v?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  // endregion

  // region Public library

  /// v7 to v8: the public-library cache and the folder link of the club. Nothing existing changes.
  /// A library that went through the v5 to v6 rebuild in this same upgrade already has the columns.
  Future<void> _migratePublicLibrary(Migrator m) async {
    final columns = {
      for (final r in await customSelect('PRAGMA table_info(clubs)').get()) r.read<String>('name'),
    };
    if (!columns.contains('public_folder_id')) await m.addColumn(clubs, clubs.publicFolderId);
    if (!columns.contains('public_folder_name')) await m.addColumn(clubs, clubs.publicFolderName);
    await m.createTable(publishedClips);
  }

  /// v8 to v9: thumbnail and collection id of published clips. Both nullable, so existing rows stay
  /// valid (the next refresh fills them). Idempotent: the table `published_clips` just created by
  /// the v7 to v8 step of this same upgrade already has them.
  Future<void> _migrateCloudIndex(Migrator m) async {
    final columns = {
      for (final r in await customSelect('PRAGMA table_info(published_clips)').get()) r.read<String>('name'),
    };
    if (!columns.contains('thumb_file_id')) await m.addColumn(publishedClips, publishedClips.thumbFileId);
    if (!columns.contains('collection_id')) await m.addColumn(publishedClips, publishedClips.collectionId);
  }

  /// v9 to v10: additive columns, [contentLinks] and indexes. Idempotent (PRAGMA table_info): a table
  /// created earlier in this same upgrade already has the columns.
  Future<void> _migrateClubScale(Migrator m) async {
    Future<Set<String>> cols(String t) async => {
          for (final r in await customSelect('PRAGMA table_info($t)').get()) r.read<String>('name'),
        };
    final teamCols = await cols('teams');
    if (!teamCols.contains('gender')) await m.addColumn(teams, teams.gender);
    if (!teamCols.contains('drive_folder_id')) await m.addColumn(teams, teams.driveFolderId);
    if (!teamCols.contains('drive_folder_name')) await m.addColumn(teams, teams.driveFolderName);
    final pubCols = await cols('published_clips');
    if (!pubCols.contains('kind')) await m.addColumn(publishedClips, publishedClips.kind);
    if (!pubCols.contains('mime_type')) await m.addColumn(publishedClips, publishedClips.mimeType);
    if (!pubCols.contains('web_view_link')) await m.addColumn(publishedClips, publishedClips.webViewLink);
    if (!pubCols.contains('scope')) {
      await m.addColumn(publishedClips, publishedClips.scope);
      await customStatement(
        "UPDATE published_clips SET scope = CASE WHEN team_id IS NULL THEN 'club' ELSE 'team' END",
      );
    }
    final clipCols = await cols('clips');
    if (!clipCols.contains('source_published_id')) await m.addColumn(clips, clips.sourcePublishedId);
    if (!clipCols.contains('source_sha256')) await m.addColumn(clips, clips.sourceSha256);
    if (!clipCols.contains('imported_at')) await m.addColumn(clips, clips.importedAt);
    final linkCols = await cols('content_links');
    if (linkCols.isEmpty) {
      await m.createTable(contentLinks);
    } else if (!linkCols.contains('folder_id')) {
      await m.addColumn(contentLinks, contentLinks.folderId);
    }
    await customStatement('CREATE INDEX IF NOT EXISTS published_clips_scope_team ON published_clips (scope, team_id)');
    await customStatement('CREATE INDEX IF NOT EXISTS published_clips_kind ON published_clips (kind)');
    await customStatement('CREATE INDEX IF NOT EXISTS content_links_from ON content_links (from_id)');
    await customStatement('CREATE INDEX IF NOT EXISTS content_links_to ON content_links (to_id)');
  }

  /// v10 to v11: four new tables and an index, nothing existing changes. Idempotent: Drift creates
  /// tables with IF NOT EXISTS.
  Future<void> _migrateSync(Migrator m) async {
    await m.createTable(syncEntries);
    await m.createTable(syncRemoteState);
    await m.createTable(mediaAssets);
    await m.createTable(linkedMoments);
    await customStatement('CREATE INDEX IF NOT EXISTS linked_moments_source ON linked_moments (source_ref)');
  }

  /// v11 to v12: [analysisProjects], new nullable columns of the moments and one project per
  /// already marked video. No mark is rewritten or removed. Idempotent (PRAGMA table_info): the
  /// v11 step of this same upgrade already creates the moments with the new columns.
  Future<void> _migrateAnalysis(Migrator m) async {
    await m.createTable(analysisProjects);
    final columns = {
      for (final r in await customSelect('PRAGMA table_info(linked_moments)').get()) r.read<String>('name'),
    };
    for (final column in <GeneratedColumn<Object>>[
      linkedMoments.instantMs,
      linkedMoments.preMs,
      linkedMoments.postMs,
      linkedMoments.adjustMs,
      linkedMoments.period,
      linkedMoments.playerIdsJson,
      linkedMoments.rating,
      linkedMoments.note,
      linkedMoments.taggedAtEpochMs,
    ]) {
      if (!columns.contains(column.name)) await m.addColumn(linkedMoments, column);
    }
    await insertMissingAnalysisProjects();
  }

  /// v12 to v13: four nullable columns of [analysisProjects]. Idempotent (PRAGMA table_info): the
  /// v12 step of this same upgrade already creates the table with them.
  Future<void> _migratePeriods(Migrator m) async {
    final columns = {
      for (final r in await customSelect('PRAGMA table_info(analysis_projects)').get()) r.read<String>('name'),
    };
    for (final column in <GeneratedColumn<Object>>[
      analysisProjects.periodCount,
      analysisProjects.extraPeriodsJson,
      analysisProjects.extraAnchorsJson,
      analysisProjects.syncMode,
    ]) {
      if (!columns.contains(column.name)) await m.addColumn(analysisProjects, column);
    }
  }

  /// Creates the project of every mark that has none (older data, or marks received by sync from
  /// an older app). Returns how many were created.
  Future<int> insertMissingAnalysisProjects() => customUpdate(
        'INSERT OR IGNORE INTO analysis_projects '
        '(id, kind, title, video_id, url, is_match_active, created_at, updated_at) '
        "SELECT session_id, CASE WHEN live THEN 'live' ELSE 'youtube' END, "
        'CASE WHEN live THEN session_id ELSE video END, '
        'CASE WHEN live THEN NULL ELSE video END, '
        "CASE WHEN live THEN NULL ELSE 'https://youtu.be/' || video END, "
        '0, created, updated FROM ('
        "SELECT session_id, MAX(source_type = 'live') AS live, MIN(source_ref) AS video, "
        'MIN(created_at) AS created, MAX(updated_at) AS updated FROM linked_moments GROUP BY session_id)',
        updates: {analysisProjects},
        updateKind: UpdateKind.insert,
      );

  // region Linked moments

  /// Moments of the video [sourceRef], in playing order.
  Stream<List<LinkedMomentRow>> watchLinkedMoments(String sourceRef) => (select(linkedMoments)
        ..where((m) => m.sourceRef.equals(sourceRef))
        ..orderBy([(m) => OrderingTerm.asc(m.startMs), (m) => OrderingTerm.asc(m.id)]))
      .watch();

  Future<void> upsertLinkedMoment(LinkedMomentRow row) => into(linkedMoments).insertOnConflictUpdate(row);

  Future<void> deleteLinkedMoment(String id) => (delete(linkedMoments)..where((m) => m.id.equals(id))).go();

  // endregion

  // region Content links

  /// Links touching [id] in either direction.
  Future<List<ContentLinkRow>> linksOf(String id) => _linksQuery(id).get();

  Stream<List<ContentLinkRow>> watchLinksOf(String id) => _linksQuery(id).watch();

  SimpleSelectStatement<$ContentLinksTable, ContentLinkRow> _linksQuery(String id) => select(contentLinks)
    ..where((l) => l.fromId.equals(id) | l.toId.equals(id))
    ..orderBy([(l) => OrderingTerm.desc(l.createdAt), (l) => OrderingTerm.asc(l.id)]);

  Future<void> upsertLink(ContentLinkRow row) => into(contentLinks).insertOnConflictUpdate(row);

  Future<void> deleteLink(String id) => (delete(contentLinks)..where((l) => l.id.equals(id))).go();

  Future<ContentLinkRow?> linkById(String id) =>
      (select(contentLinks)..where((l) => l.id.equals(id))).getSingleOrNull();

  /// Folders that have at least one mirrored link.
  Future<Set<String>> linkFolderIds() async {
    final q = selectOnly(contentLinks, distinct: true)..addColumns([contentLinks.folderId]);
    return {for (final r in await q.get()) ?r.read(contentLinks.folderId)};
  }

  /// Removes the links filed in [folderId] whose id is not in [keep].
  Future<void> pruneFolderLinks(String folderId, Set<String> keep) =>
      (delete(contentLinks)..where((l) => l.folderId.equals(folderId) & l.id.isNotIn(keep))).go();

  // endregion

  /// Links (or, with a null [folderId], unlinks) the shared Drive folder of [clubId]. Switching to
  /// another folder forgets the cached publications: they belonged to the previous one.
  Future<void> setPublicFolder(String clubId, {String? folderId, String? folderName}) => transaction(() async {
        final club = await (select(clubs)..where((c) => c.id.equals(clubId))).getSingleOrNull();
        if (club == null) return;
        if (club.publicFolderId != folderId) {
          await (delete(publishedClips)..where((p) => p.clubId.equals(clubId))).go();
        }
        await (update(clubs)..where((c) => c.id.equals(clubId))).write(
          ClubsCompanion(publicFolderId: Value(folderId), publicFolderName: Value(folderName)),
        );
      });

  Stream<List<PublishedClipRow>> watchPublished(String? clubId) => (select(publishedClips)
        ..where((p) => clubId == null ? p.clubId.isNull() : p.clubId.equals(clubId))
        ..orderBy([(p) => OrderingTerm.desc(p.publishedAt), (p) => OrderingTerm.asc(p.id)]))
      .watch();

  Future<List<PublishedClipRow>> publishedOf(String? clubId) => (select(publishedClips)
        ..where((p) => clubId == null ? p.clubId.isNull() : p.clubId.equals(clubId))
        ..orderBy([(p) => OrderingTerm.desc(p.publishedAt), (p) => OrderingTerm.asc(p.id)]))
      .get();

  Future<PublishedClipRow?> publishedById(String id) =>
      (select(publishedClips)..where((p) => p.id.equals(id))).getSingleOrNull();

  /// Adds or updates one publication keeping the local copy information of an existing row.
  Future<void> upsertPublished(PublishedClipRow row) => transaction(() async {
        final old = await publishedById(row.id);
        await into(publishedClips).insertOnConflictUpdate(
          old == null
              ? row
              : row.copyWith(downloaded: old.downloaded, localClipId: Value(old.localClipId), localPath: Value(old.localPath)),
        );
      });

  /// [upsertPublished] for many rows: one select for the local copy information, one batch write.
  Future<void> upsertPublishedAll(List<PublishedClipRow> rows) => transaction(() async {
        if (rows.isEmpty) return;
        final ids = [for (final r in rows) r.id];
        final old = <String, PublishedClipRow>{};
        // Chunked to stay under SQLite's bound-variable limit.
        for (var i = 0; i < ids.length; i += 900) {
          final chunk = ids.sublist(i, i + 900 > ids.length ? ids.length : i + 900);
          for (final r in await (select(publishedClips)..where((p) => p.id.isIn(chunk))).get()) {
            old[r.id] = r;
          }
        }
        await batch((b) => b.insertAllOnConflictUpdate(publishedClips, [
              for (final row in rows)
                if (old[row.id] case final o?)
                  row.copyWith(downloaded: o.downloaded, localClipId: Value(o.localClipId), localPath: Value(o.localPath))
                else
                  row,
            ]));
      });

  /// Makes the cache of [clubId] exactly [remote] (what the shared folder holds now): rows that are
  /// gone are removed, the others updated, and the local copy information is kept.
  Future<void> replacePublishedSnapshot(String? clubId, List<PublishedClipRow> remote) => transaction(() async {
        final ids = [for (final r in remote) r.id];
        await (delete(publishedClips)
              ..where((p) => (clubId == null ? p.clubId.isNull() : p.clubId.equals(clubId)) & p.id.isNotIn(ids)))
            .go();
        await upsertPublishedAll(remote);
      });

  Future<void> deletePublished(String id) => (delete(publishedClips)..where((p) => p.id.equals(id))).go();

  Future<void> markPublishedDownloaded(String id, {required String localClipId, required String localPath}) =>
      (update(publishedClips)..where((p) => p.id.equals(id))).write(
        PublishedClipsCompanion(downloaded: const Value(true), localClipId: Value(localClipId), localPath: Value(localPath)),
      );

  /// Origin clip ids this club has published, for the "published" badge of the private library.
  Stream<Set<String>> watchPublishedClipIds(String? clubId) => watchPublished(clubId).map((rows) => {
        for (final r in rows) r.clipId,
      });

  // endregion

  // region Club migration

  /// v5 → v6 (see [clubSeed]): new tables and columns, then a default club with the device owner as
  /// its administrator, every session placed in it and in its team. The quick-notes table is dropped.
  Future<void> _migrateToClubs(Migrator m) async {
    await m.createTable(clubs);
    await m.createTable(coachProfiles);
    await m.createTable(teamAssignments);
    await m.addColumn(sessions, sessions.clubId);
    await m.addColumn(sessions, sessions.teamId);
    // A library that went through the v1 → v2 rebuild in this same upgrade already has these.
    final clipColumns = {
      for (final r in await customSelect('PRAGMA table_info(clips)').get()) r.read<String>('name'),
    };
    if (!clipColumns.contains('author_name')) {
      await m.addColumn(clips, clips.authorName);
      await m.addColumn(clips, clips.authorRole);
      await m.addColumn(clips, clips.authorDeviceId);
    }
    final tagColumns = {
      for (final r in await customSelect('PRAGMA table_info(clip_tags)').get()) r.read<String>('name'),
    };
    if (!tagColumns.contains('author_name')) await m.addColumn(clipTags, clipTags.authorName);
    if (!tagColumns.contains('author_role')) await m.addColumn(clipTags, clipTags.authorRole);
    if (!tagColumns.contains('author_device_id')) await m.addColumn(clipTags, clipTags.authorDeviceId);
    if (!tagColumns.contains('event_id')) await m.addColumn(clipTags, clipTags.eventId);
    if (!tagColumns.contains('host_seq')) await m.addColumn(clipTags, clipTags.hostSeq);
    await customStatement('DROP INDEX IF EXISTS clip_tags_event_id');
    await m.createIndex(clipTagsEventId);
    await customStatement('DROP TABLE IF EXISTS clip_quick_notes');
    final club = await seedDefaultClub(clubSeed);
    await customStatement('UPDATE sessions SET club_id = ?', [club.id]);
    for (final e in (clubSeed?.teamBySession ?? const <String, String>{}).entries) {
      await customStatement('UPDATE sessions SET team_id = ? WHERE id = ?', [e.value, e.key]);
    }
  }

  /// Folds default clubs (see [kDefaultClubName]) into one, after a sync brought the club another
  /// install had created. Teams, coaches, assignments and sessions move to the canonical club.
  /// Clubs with names of their own are never merged. Idempotent; true when something changed.
  Future<bool> consolidateDefaultClubs() => transaction(() async {
        final all = await (select(clubs)
              ..orderBy([(c) => OrderingTerm.asc(c.createdAt), (c) => OrderingTerm.asc(c.id)]))
            .get();
        if (all.isEmpty) return false;
        String key(ClubRow c) => c.name.trim().toLowerCase();
        bool isDefault(ClubRow c) => key(c) == kDefaultClubName.toLowerCase();
        // The same choice on every device: a club with its own name, else the stable default id.
        final canonical = all.where((c) => !isDefault(c)).firstOrNull ??
            all.where((c) => c.id == kDefaultClubId).firstOrNull ??
            all.first;
        final losers = [
          for (final c in all)
            if (c.id != canonical.id && (isDefault(c) || key(c) == key(canonical))) c,
        ];
        var changed = false;
        final kept = {
          for (final c in all)
            if (!losers.any((l) => l.id == c.id)) c.id,
        };
        final gone = [for (final c in losers) c.id];
        // Also rows still pointing at a club that no longer exists (merged earlier elsewhere).
        Expression<bool> stray(GeneratedColumn<String> club) => club.isIn(gone) | club.isNotIn(kept);
        changed |= await (update(teams)..where((t) => stray(t.clubId)))
                .write(TeamsCompanion(clubId: Value(canonical.id))) >
            0;
        changed |= await (update(coachProfiles)..where((t) => stray(t.clubId)))
                .write(CoachProfilesCompanion(clubId: Value(canonical.id))) >
            0;
        changed |= await (update(teamAssignments)..where((t) => stray(t.clubId)))
                .write(TeamAssignmentsCompanion(clubId: Value(canonical.id))) >
            0;
        changed |= await (update(sessions)..where((t) => stray(t.clubId)))
                .write(SessionsCompanion(clubId: Value(canonical.id))) >
            0;
        if (losers.isEmpty) return changed;
        await (update(publishedClips)..where((t) => t.clubId.isIn(gone)))
            .write(PublishedClipsCompanion(clubId: Value(canonical.id)));
        final folder = losers.where((c) => c.publicFolderId != null).firstOrNull;
        if (canonical.publicFolderId == null && folder != null) {
          await (update(clubs)..where((c) => c.id.equals(canonical.id))).write(ClubsCompanion(
            publicFolderId: Value(folder.publicFolderId),
            publicFolderName: Value(folder.publicFolderName),
          ));
        }
        await (delete(clubs)..where((c) => c.id.isIn(gone))).go();
        return true;
      });

  /// Creates the default club with its owner as administrator; returns the club.
  Future<ClubRow> seedDefaultClub(ClubSeed? seed) async {
    final now = DateTime.now();
    final name = seed?.clubName.trim() ?? '';
    final club = ClubRow(id: kDefaultClubId, name: name.isEmpty ? kDefaultClubName : name, createdAt: now);
    final coach = CoachProfileRow(
      id: _newId(),
      clubId: club.id,
      fullName: seed?.ownerName.trim() ?? '',
      analystId: seed?.ownerAnalystId,
      createdAt: now,
    );
    await into(clubs).insert(club);
    await into(coachProfiles).insert(coach);
    await into(teamAssignments).insert(
      TeamAssignmentRow(id: _newId(), clubId: club.id, coachId: coach.id, teamId: null, role: ClubRole.clubAdmin),
    );
    return club;
  }

  // endregion
}
