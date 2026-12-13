import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../club/club_providers.dart';
import '../../library/library_providers.dart';
import '../../playlists/clip_filter.dart';
import '../../playlists/library_clips_provider.dart';
import '../../teams/active_team_provider.dart';
import '../../teams/team_catalog.dart';
import '../club_public_providers.dart';
import '../domain/club_publish_repository.dart';
import 'public_errors.dart';
import 'share_destination_sheet.dart';

/// `collectionKind` values written to the metadata.
const publishKindSession = 'session';
const publishKindDossier = 'dossier';

/// Shares the clips [clipIds] (in that order): one tap on the destination (my team, the whole club
/// or the general resources), then they are uploaded one by one and the result is reported. Only the
/// metadata of each clip travels with it; nothing of its session or of other clips is published.
///
/// [collectionName]/[collectionKind] record that they were shared as a session or recopilación.
Future<void> publishClipsToClub(
  BuildContext context,
  WidgetRef ref, {
  required String subject,
  required List<String> clipIds,
  String? collectionName,
  String? collectionKind,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(clubPublishRepositoryProvider);
  if (repo == null) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.clubPublicErrNotLinked)));
    return;
  }

  final all = await ref.read(libraryClipsProvider.future);
  final byId = {for (final c in all) c.entry.clip.id: c};
  final clips = [for (final id in clipIds) ?byId[id]];
  if (clips.isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.clubPublicNothingToPublish)));
    return;
  }
  final teams = await ref.read(teamCatalogProvider.future);
  // Only what this coach may see names categories.
  final published = visibleToCoach(await repo.list(), ref.read(visibleTeamIdsProvider));
  if (!context.mounted) return;

  final choice = await showShareDestinationSheet(
    context,
    subject: subject,
    teams: [for (final t in teams) ShareTeamOption(id: t.id, name: t.name)],
    activeTeamId: ref.read(activeTeamIdProvider),
    categories: {for (final c in published) ?c.category}.toList()..sort(),
  );
  if (choice == null || !context.mounted) return;

  final requests = await buildShareRequests(
    ref,
    clips,
    l10n: l10n,
    choice: choice,
    actor: ref.read(publishActorProvider),
    collectionName: collectionName,
    collectionKind: collectionKind,
  );

  void progress(int done) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(l10n.clubPublicPublishing(done, requests.length)),
      duration: const Duration(minutes: 10),
    ));
  }

  progress(0);
  var done = 0;
  var failed = 0;
  ClubPublicException? failure;
  for (final (i, request) in requests.indexed) {
    try {
      await repo.share(request);
      done++;
    } catch (e) {
      final error = e is ClubPublicException ? e : ClubPublicException(ClubPublicErrorKind.unknown, '$e');
      failed++;
      failure ??= error;
      // Without a connection or permission, every other clip would fail the same way.
      if (error.kind == ClubPublicErrorKind.notConnected || error.kind == ClubPublicErrorKind.noPermission) {
        failed += requests.length - i - 1;
        break;
      }
    }
    progress(i + 1);
  }
  // The progress bar never outlives the batch.
  messenger.hideCurrentSnackBar();
  HapticFeedback.lightImpact();
  final error = failure;
  messenger.showSnackBar(SnackBar(
    content: Text(
      error == null ? l10n.clubPublicPublished(done) : l10n.clubPublicPublishPartial(done, failed, clubPublicErrorMessage(l10n, error)),
    ),
    action: error == null
        ? null
        : SnackBarAction(
            label: l10n.clubPublicRetry,
            onPressed: () {
              // The snackbar can outlive the screen: `context`/`ref` are only valid while mounted.
              if (!context.mounted) return;
              publishClipsToClub(
                context,
                ref,
                subject: subject,
                clipIds: clipIds,
                collectionName: collectionName,
                collectionKind: collectionKind,
              );
            },
          ),
  ));
  // What was just shared is already in the cache; nothing else to pull.
}

/// The requests for [clips]: the metadata is built from what the library knows about each clip, and
/// only from that (no session id, no paths other than the file to upload).
Future<List<ShareRequest>> buildShareRequests(
  WidgetRef ref,
  List<LibraryClip> clips, {
  required AppLocalizations l10n,
  required ShareChoice choice,
  required PublishActor actor,
  String? collectionName,
  String? collectionKind,
}) async {
  final db = ref.read(libraryDatabaseProvider);
  final links = await (db.select(db.clipTags)
        ..where((t) => t.clipId.isIn([for (final c in clips) c.entry.clip.id]))
        ..orderBy([(t) => OrderingTerm.asc(t.tagId)]))
      .get();
  return [
    for (final c in clips)
      () {
        final clip = c.entry.clip;
        final authorOf = {
          for (final l in links)
            if (l.clipId == clip.id) l.tagId: l,
        };
        return ShareRequest(
          scope: choice.scope,
          clipId: clip.id,
          filePath: clip.filePath,
          title: (clip.title?.trim().isNotEmpty ?? false)
              ? clip.title!.trim()
              : (c.tags.firstOrNull?.label(l10n) ?? DateFormat.yMd(l10n.localeName).add_Hm().format(clip.requestedAt)),
          notes: clip.notes,
          durationMs: clip.durationMs,
          trimStartMs: clip.trimStartMs,
          trimEndMs: clip.trimEndMs,
          author: actor,
          teamId: choice.teamId,
          teamName: choice.teamName,
          category: choice.category,
          tags: [
            for (final t in c.tags)
              PublishedTag(
                name: t.label(l10n),
                color: t.color,
                authorName: authorOf[t.id]?.authorName,
                authorRole: authorOf[t.id]?.authorRole,
              ),
          ],
          collectionName: collectionName,
          collectionKind: collectionKind,
        );
      }(),
  ];
}
