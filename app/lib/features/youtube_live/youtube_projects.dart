/// Projects of YouTube videos: creating, finding, opening and exporting their marks.
library;

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import '../data_export/export_rows.dart';
import '../library/data/clip_meta.dart';
import '../library/data/library_database.dart';
import '../library/labels.dart';
import '../teams/team_catalog.dart';
import '../viewer/tags/tags.dart';
import 'youtube_project_page.dart';

String youtubeUrl(String videoId) => 'https://youtu.be/$videoId';

/// The video of a `yt:<videoId>` project id, null for any other.
String? videoIdOfProject(String projectId) => projectId.startsWith('yt:') ? projectId.substring(3) : null;

/// The project to open for a video: its own, else a live match linked to it, else the id its
/// project will have. [db] is null where there is no library.
Future<String> projectIdForVideo(LibraryDatabase? db, String videoId) async {
  final own = youtubeProjectId(videoId);
  if (db == null) return own;
  final rows = await (db.select(db.analysisProjects)..where((p) => p.videoId.equals(videoId) | p.id.equals(own))).get();
  if (rows.isEmpty || rows.any((p) => p.id == own)) return own;
  return rows.first.id;
}

/// Opens a project; a live match still being played opens its console.
void openYoutubeProject(BuildContext context, String projectId, {bool liveInProgress = false}) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    router.push(liveInProgress
        ? '/live-tag/${Uri.encodeComponent(projectId)}'
        : '/youtube/project/${Uri.encodeComponent(projectId)}');
    return;
  }
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => YoutubeProjectPage(projectId: projectId)));
}

/// The marks of a project as rows of the CSV / XML export.
List<ExportRow> projectExportRows(
  AppLocalizations l10n, {
  required AnalysisProjectRow project,
  required List<LinkedMomentRow> marks,
  required String team,
  required Map<String, ViewerTag> tags,
  required Map<String, TeamPlayerSummary> players,
}) {
  final videoId = project.videoId;
  // Times of a live match not yet synchronized are match times: no link into the video.
  final synced = project.kind != AnalysisKind.live || project.anchorFirstMs != null;
  return [
    for (final mark in marks)
      () {
        final window = resolveMarkWindow(mark, project);
        final ids = markTagIds(mark.playerIdsJson);
        final first = players[ids.firstOrNull];
        final names = [
          for (final id in markTagIds(mark.tagIdsJson))
          if (tags[id] case final tag?) ExportTag(name: tag.label(l10n), color: tag.color),
        ];
        final rating = ClipRating.values.asNameMap()[mark.rating];
        return ExportRow(
          clipId: mark.id,
          period: mark.period,
          session: project.title,
          sessionDate: project.createdAt,
          team: team,
          opponent: project.opponent ?? '',
          startSeconds: window.startMs / 1000,
          durationSeconds: (window.endMs - window.startMs) / 1000,
          tags: names.isEmpty && mark.title != null ? [ExportTag(name: mark.title!)] : names,
          player: first?.name ?? '',
          number: first?.number,
          rating: rating == null ? '' : ratingLabel(l10n, rating),
          note: [
            if (mark.note case final note? when note.trim().isNotEmpty) note.trim(),
            if (ids.length > 1) l10n.ytxNotesPlayers([for (final id in ids) players[id]?.name ?? id].join(', ')),
            if (videoId != null && synced) '${youtubeUrl(videoId)}?t=${window.startMs ~/ 1000}',
          ].join(' '),
        );
      }(),
  ];
}
