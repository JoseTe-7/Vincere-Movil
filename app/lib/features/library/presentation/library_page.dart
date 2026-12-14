import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/responsive_scaffold.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/app/ui_kit.dart';
import '../../../core/widgets/text_input_dialog.dart';

import '../../../core/capabilities.dart';
import '../../../core/gallery_permissions.dart';
import '../../../core/media/media_store.dart';
import '../../../l10n/app_localizations.dart';
import '../../viewer/clips/clip_batch_export.dart';
import '../../viewer/clips/clip_store.dart' show PreparableClip;
import '../../viewer/clips/clip_drawings.dart';
import '../../viewer/clips/clip_intro_config.dart';
import '../../viewer/clips/export_preferences.dart';
import '../../viewer/clips/clip_export.dart';
import '../../viewer/clips/clip_transfers.dart';
import '../../viewer/clips/telestrator_bitmaps.dart';
import '../../viewer/tags/tags.dart';
import '../../viewer/ui/clip_list.dart';
import '../../viewer/ui/review_page.dart';
import '../data/clip_meta.dart';
import '../data/clip_thumbnail.dart';
import '../data/library_database.dart';
import '../data/tag_authors.dart';
import 'tag_author_line.dart';
import '../data/templates.dart';
import '../library_providers.dart';
import '../../club/club_author.dart';
import '../../club/club_author_chip.dart';
import '../../club/club_providers.dart';
import '../../club/club_role.dart';
import '../../club_public/club_public_providers.dart';
import '../../club_public/presentation/club_public_folder_card.dart';
import '../../club_public/presentation/club_public_view.dart';
import '../../club_public/presentation/linked_documents.dart';
import '../../club_public/presentation/publish_actions.dart';
import '../../teams/active_team_provider.dart';
import '../../teams/team_catalog.dart';
import '../../profile/drive_provider.dart';
import '../../profile/analyst_profile.dart';
import '../../profile/drive_folder_picker.dart';
import '../../profile/google_drive_service.dart';
import '../../settings/settings_providers.dart';
import '../../playlists/library_clips_provider.dart';
import '../../playlists/playlists_view.dart';
import '../../quicktag/quick_tag_pad.dart' show ratingColor, ratingIcon;
import '../labels.dart';
import 'session_picker_view.dart';
import 'session_stats.dart';
import 'clip_availability.dart';
import 'video_import.dart';
import 'templates_page.dart';

/// Imports a Drive training folder as a new local session. The originals in Drive are never changed.
Future<void> _importTrainingFromDrive(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final drive = ref.read(googleDriveServiceProvider);
  try {
    final account = await drive.restoreAccount();
    if (account == null) throw StateError(l10n.libraryImportConnectFirst);
    if (!context.mounted) return;
    final folder = await showDriveFolderPicker(
      initial: ref.read(driveTargetProvider).folder,
      context,
      drive,
      title: l10n.libraryImportPickerTitle,
    );
    if (!context.mounted || folder == null) return;
    if (folder.id == null) throw StateError(l10n.libraryImportPickFolder);

    final driveItems = await drive.listFiles(folder.id!);
    final videos = driveItems.where((item) =>
        item.name.toLowerCase().endsWith('.mp4') || item.mimeType == 'video/mp4').toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (videos.isEmpty) throw StateError(l10n.libraryImportNoVideos(folder.name));
    if (!context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.libraryImportTitle,
      message: l10n.libraryImportConfirm(videos.length, folder.name),
      confirmLabel: l10n.libraryImportAction,
    );
    if (!confirmed || !context.mounted) return;

    messenger.showSnackBar(SnackBar(content: Text(l10n.libraryImportDownloading), duration: const Duration(minutes: 10)));
    final manifestFile = driveItems.where((item) => item.name == 'vincerehandball-session.json').firstOrNull;
    Map<String, dynamic> manifest = const {};
    if (manifestFile != null) {
      try {
        final decoded = jsonDecode(await drive.downloadText(manifestFile.id));
        if (decoded is Map<String, dynamic> && decoded['format'] == 'vincerehandball.session') {
          manifest = decoded;
        }
      } catch (error) {
        debugPrint('No se pudo leer el manifiesto de Drive: $error');
      }
    }
    final manifestClips = (manifest['clips'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .fold<Map<String, Map<String, dynamic>>>({}, (map, item) {
          final name = item['fileName'];
          if (name is String) map[name] = item;
          return map;
        });

    final labelsByName = <String, LabelSpec>{};
    for (final item in manifestClips.values) {
      for (final raw in item['tags'] as List<dynamic>? ?? const []) {
        if (raw is! Map<String, dynamic>) continue;
        final name = raw['name'];
        if (name is! String || name.trim().isEmpty) continue;
        final color = raw['color'] is num ? (raw['color'] as num).toInt() : 0xFF9E9E9E;
        labelsByName.putIfAbsent(name.trim().toLowerCase(), () => LabelSpec(
          id: const Uuid().v4(),
          name: name.trim(),
          color: color,
        ));
      }
    }

    final root = await ref.read(libraryRootProvider)();
    final staging = Directory(p.join(root, '.drive-import-${const Uuid().v4()}'));
    await staging.create(recursive: true);
    final staged = <({DriveFile source, File file, Map<String, dynamic> metadata})>[];
    SessionRow? createdSession;
    String? createdTemplateId;
    final finalFiles = <File>[];
    try {
      for (var index = 0; index < videos.length; index++) {
        final video = videos[index];
        final file = File(p.join(staging.path, 'download_$index.mp4'));
        await drive.downloadFile(fileId: video.id, destinationPath: file.path);
        staged.add((source: video, file: file, metadata: manifestClips[video.name] ?? const <String, dynamic>{}));
        if (context.mounted) {
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(SnackBar(content: Text(l10n.libraryImportDownloadingClip(index + 1, videos.length)), duration: const Duration(minutes: 10)));
        }
      }

      final db = ref.read(libraryDatabaseProvider);
      final sessionName = (manifest['sessionName'] as String?)?.trim().isNotEmpty == true
          ? (manifest['sessionName'] as String).trim()
          : folder.name;
      final templateId = labelsByName.isEmpty
          ? null
          : await db.createTemplate(name: l10n.libraryImportTemplateName(sessionName), sport: 'generic');
      createdTemplateId = templateId;
      if (templateId != null) {
        await db.replaceTags(templateId, labelsByName.values.toList());
      }
      final sessionTypeName = manifest['sessionType'] as String?;
      final sessionType = SessionType.values.where((value) => value.name == sessionTypeName).firstOrNull ?? SessionType.training;
      final startedAt = DateTime.tryParse(manifest['startedAt'] as String? ?? '') ??
          staged.first.source.modifiedTime ?? DateTime.now();
      createdSession = await db.createSession(
        name: sessionName,
        type: sessionType,
        templateId: templateId,
        startedAt: startedAt,
        author: ref.read(analystProfileProvider).authorLabel,
        authorId: ref.read(analystProfileProvider).analystId,
      );
      final destination = Directory(p.join(root, 'clips', createdSession.id));
      await destination.create(recursive: true);
      final tagIdByName = {for (final spec in labelsByName.values) spec.name!.toLowerCase(): spec.id!};
      for (var index = 0; index < staged.length; index++) {
        final item = staged[index];
        final clipId = const Uuid().v4();
        final target = File(p.join(destination.path, '$clipId.mp4'));
        await item.file.rename(target.path);
        finalFiles.add(target);
        final size = await target.length();
        final digest = await sha256.bind(target.openRead()).first;
        final metadata = item.metadata;
        final requestedAt = DateTime.tryParse(metadata['requestedAt'] as String? ?? '') ??
            item.source.modifiedTime ?? startedAt.add(Duration(seconds: index));
        final title = (metadata['title'] as String?)?.trim();
        final duration = metadata['durationMs'] is num ? (metadata['durationMs'] as num).toInt() : null;
        await db.addClip(ClipsCompanion.insert(
          id: clipId,
          sessionId: createdSession.id,
          requestedAt: requestedAt,
          durationMs: Value(duration),
          filePath: target.path,
          sizeBytes: size,
          sha256: Value(digest.toString()),
          title: Value(title == null || title.isEmpty ? p.basenameWithoutExtension(item.source.name) : title),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ));
        final importedTagIds = <String>[];
        for (final raw in metadata['tags'] as List<dynamic>? ?? const []) {
          if (raw is Map<String, dynamic> && raw['name'] is String) {
            final tagId = tagIdByName[(raw['name'] as String).trim().toLowerCase()];
            if (tagId != null) importedTagIds.add(tagId);
          }
        }
        if (importedTagIds.isNotEmpty) await db.setClipTags(clipId, importedTagIds);
      }
    } catch (_) {
      if (createdSession != null) {
        try { await ref.read(libraryDatabaseProvider).deleteSession(createdSession.id); } catch (_) {}
      }
      if (createdTemplateId != null) {
        try { await ref.read(libraryDatabaseProvider).deleteTemplate(createdTemplateId); } catch (_) {}
      }
      for (final file in finalFiles) {
        try { if (await file.exists()) await file.delete(); } catch (_) {}
      }
      rethrow;
    } finally {
      try { if (await staging.exists()) await staging.delete(recursive: true); } catch (_) {}
    }

    if (context.mounted) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(l10n.libraryImportDone(createdSession.name, staged.length))));
    }
  } catch (error) {
    if (context.mounted) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(l10n.libraryImportFailed('$error'))));
    }
  }
}

/// Web: copies MP4 files of this computer into session [sessionId], or into a new one.
Future<void> _importLocalVideos(BuildContext context, WidgetRef ref, {String? sessionId}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final store = ref.read(mediaStoreProvider);
  final db = ref.read(libraryDatabaseProvider);
  final probe = ref.read(videoDurationProbeProvider);
  final author = ref.read(authorStampProvider);
  final profile = ref.read(analystProfileProvider);
  final activeTeamId = ref.read(activeTeamIdProvider);
  SessionRow? created;
  var done = 0;
  var total = 0;
  try {
    final picked = await ref.read(videoFilePickerProvider)();
    if (picked.isEmpty) return;
    final files = picked.where(isImportableVideo).toList();
    if (files.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.webLibImportOnlyMp4)));
      return;
    }
    total = files.length;
    var target = sessionId;
    if (target == null) {
      created = await db.createSession(
        name: l10n.webLibImportSessionName(DateFormat.yMMMd(l10n.localeName).add_Hm().format(DateTime.now())),
        type: SessionType.other,
        author: profile.authorLabel,
        authorId: profile.analystId,
        teamId: activeTeamId,
      );
      target = created.id;
      // The team filter reads the assignments, not only the session row.
      if (activeTeamId != null) {
        await TeamCatalog.setSessionTeam(target, activeTeamId, db: db);
        ref.invalidate(sessionTeamAssignmentsProvider);
      }
    }
    await importVideos(
      db: db,
      store: store,
      sessionId: target,
      files: files,
      durationOf: probe,
      author: author,
      onProgress: (index) {
        done = index;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            duration: const Duration(minutes: 10),
            content: Text(l10n.webLibImporting(index + 1, files.length)),
          ));
      },
    );
    final used = await mediaSpaceUsed(store);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(used != null && used >= mediaSpaceWarning
            ? l10n.webLibSpaceLow((used * 100).round())
            : l10n.webLibImported(files.length)),
      ));
  } catch (e) {
    debugPrint('Video import failed: $e');
    // A new session with nothing in it is of no use.
    if (created != null && done == 0 && total > 0) {
      try {
        await db.deleteSession(created.id);
      } catch (_) {}
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(e is MediaQuotaExceededException ? l10n.webLibNoSpace : l10n.webLibImportFailed),
      ));
  }
}

/// Library (SPEC §5.1.6), Android: sessions, newest first, with team filtering and direct management.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key, this.initialTab = 0});

  /// 0 = Sesiones, 1 = Recopilaciones.
  final int initialTab;

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const LibraryPage());

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  static const _unassignedFilter = '__unassigned__';
  static const _allFilter = '__all__';

  /// Temporary view override: null = the filter follows the app-wide active team; [_allFilter] =
  /// explicit "Todos"; [_unassignedFilter] = sessions without team. Any change of the active team
  /// (here or elsewhere) clears the override, so the filter and the active team never diverge.
  String? _override;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Picking a team makes it the app-wide active team (the filter follows it).
  void _pickTeam(String id) {
    setState(() => _override = null);
    ref.read(activeTeamIdProvider.notifier).select(id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activeTeamId = ref.watch(activeTeamIdProvider);
    // Changing the active team elsewhere (Home, drawer) re-links the filter to it.
    ref.listen<String?>(activeTeamIdProvider, (prev, next) {
      if (next != prev && _override != null) setState(() => _override = null);
    });
    final rawFilter = switch (_override) {
      null => activeTeamId,
      _allFilter => null,
      final other => other,
    };
    final sessions = ref.watch(librarySessionsProvider);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final teamById = {for (final team in teams) team.id: team.name};
    // A stale active id (team no longer in the catalogue) must not hide every session.
    final selectedTeamId =
        rawFilter != null && rawFilter != _unassignedFilter && !teamById.containsKey(rawFilter) ? null : rawFilter;
    final assignments = ref.watch(sessionTeamAssignmentsProvider).value ?? const <String, String>{};
    // The club's public library tab exists only for a club with a linked shared folder.
    // Publishing, the club library and the Drive import need the native file pipeline.
    final native = ref.watch(capabilitiesProvider).canRenderClips;
    final publicAvailable = native && ref.watch(clubPublicAvailableProvider);
    final canLinkPublic =
        native && !publicAvailable && ref.watch(libraryEnabledProvider) && ref.watch(clubProvider.select((c) => c.value != null));
    final tabCount = publicAvailable ? 3 : 2;

    return ResponsiveScaffold(
      currentPath: '/library',
      child: DefaultTabController(
      key: ValueKey('library-tabs-$tabCount'),
      length: tabCount,
      initialIndex: widget.initialTab.clamp(0, tabCount - 1),
      child: Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(l10n.libraryTitle),
        bottom: TabBar(tabs: [
          Tab(key: const ValueKey('library-tab-sessions'), icon: const Icon(Icons.event_note_outlined), text: l10n.libraryTabSessions),
          Tab(key: const ValueKey('library-tab-dossiers'), icon: const Icon(Icons.playlist_play_rounded), text: l10n.homeCollections),
          if (publicAvailable)
            Tab(key: const ValueKey('library-tab-public'), icon: const Icon(Icons.groups_outlined), text: l10n.clubPublicTab),
        ]),
      ),
      body: TabBarView(children: [
        SafeArea(
        child: WideContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LibraryToolbar(
              moreLabel: l10n.toolbarMore,
              search: LibrarySearch(
                key: const ValueKey('library-session-search'),
                controller: _searchController,
                hint: l10n.librarySearchSessionHint,
                clearTooltip: l10n.libraryClearSearch,
                onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
              ),
              actions: [
                if (canLinkPublic)
                  ToolbarAction(
                    key: const ValueKey('library-public-link'),
                    tooltip: l10n.clubPublicLinkTooltip,
                    icon: Icons.groups_outlined,
                    onPressed: () => showClubPublicFolderSheet(context),
                  ),
                if (native)
                  ToolbarAction(
                    key: const ValueKey('library-import-drive'),
                    tooltip: l10n.libraryImportTooltip,
                    icon: Icons.cloud_download_outlined,
                    onPressed: () => _importTrainingFromDrive(context, ref),
                  )
                else
                  ToolbarAction(
                    key: const ValueKey('library-import-video'),
                    tooltip: l10n.webLibImportVideos,
                    icon: Icons.upload_file_outlined,
                    onPressed: () => _importLocalVideos(context, ref),
                  ),
                ToolbarAction(
                  tooltip: l10n.libraryTemplatesTitle,
                  icon: Icons.sell_outlined,
                  onPressed: () {
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.push('/library/templates');
                    } else {
                      Navigator.of(context).push(TemplatesPage.route());
                    }
                  },
                ),
              ],
              filters: [
                ToolbarFilter(
                  key: const ValueKey('library-team-filter-all'),
                  label: l10n.viewerFilterAll,
                  selected: selectedTeamId == null,
                  onTap: () => setState(() => _override = _allFilter),
                ),
                for (final team in teams)
                  ToolbarFilter(
                    key: ValueKey('library-team-filter-${team.id}'),
                    label: team.name,
                    selected: selectedTeamId == team.id,
                    onTap: () => _pickTeam(team.id),
                  ),
                ToolbarFilter(
                  key: const ValueKey('library-team-filter-unassigned'),
                  label: l10n.libraryNoTeam,
                  selected: selectedTeamId == _unassignedFilter,
                  onTap: () => setState(() => _override = _unassignedFilter),
                ),
              ],
            ),
            Expanded(
              child: switch (sessions) {
                AsyncData(value: final list) when list.isEmpty => Center(child: Text(l10n.libraryEmpty)),
                AsyncData(value: final list) => _buildSessionList(
                    ref,
                    list.where((summary) {
                      final session = summary.session;
                      final matchesSearch = _searchQuery.isEmpty ||
                          session.name.toLowerCase().contains(_searchQuery);
                      if (!matchesSearch) return false;
                      if (selectedTeamId == null) return true;
                      final assigned = assignments[session.id];
                      if (selectedTeamId == _unassignedFilter) {
                        return assigned == null || !teamById.containsKey(assigned);
                      }
                      return assigned == selectedTeamId;
                    }).toList(),
                    l10n,
                    assignments,
                    teamById,
                  ),
                AsyncError() => Center(child: Text(l10n.libraryLoadError)),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
        ),
      ),
        const SafeArea(child: WideContentFrame(child: PlaylistsView())),
        if (publicAvailable)
          SafeArea(
            child: WideContentFrame(
              child: Builder(
                builder: (context) => ClubPublicView(
                  onOpenSession: (session) => Navigator.of(context).push(SessionClipsPage.route(session)),
                ),
              ),
            ),
          ),
      ]),
    ),
    ),
    );
  }

  Widget _buildSessionList(
    WidgetRef ref,
    List<SessionSummary> list,
    AppLocalizations l10n,
    Map<String, String> assignments,
    Map<String, String> teamById,
  ) {
    if (list.isEmpty) {
      return Center(child: Text(l10n.libraryNoSessionMatches));
    }
    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, _) => const FlatDivider(),
      itemBuilder: (context, i) {
        final summary = list[i];
        final session = summary.session;
        final assignedTeam = teamById[assignments[session.id]];
        return FlatListRow(
          key: ValueKey('session-${session.id}'),
          icon: switch (session.type) {
            SessionType.match => Icons.sports,
            SessionType.training => Icons.fitness_center,
            SessionType.other => Icons.video_library_outlined,
          },
          title: session.name,
          titleMaxLines: 1,
          meta: [sessionSubtitle(l10n, summary), ?assignedTeam],
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: ValueKey('session-edit-${session.id}'),
                tooltip: l10n.libraryEditSession,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editLibrarySession(context, ref, session),
              ),
              Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ],
          ),
          onTap: () => Navigator.of(context).push(SessionClipsPage.route(session)),
        );
      },
    );
  }
}

/// Edits a session directly from the library list. Team assignment stays in SharedPreferences,
/// while the title and tag template continue to use the existing Drift database.
Future<String?> _editLibrarySession(BuildContext context, WidgetRef ref, SessionRow session) async {
  final visibleTeams = ref.read(visibleTeamIdsProvider);
  final teams = [
    for (final t in await TeamCatalog.load(repo: ref.read(teamRepositoryProvider)))
      if (visibleTeams == null || visibleTeams.contains(t.id)) t,
  ];
  final assignments = await TeamCatalog.assignments();
  if (!context.mounted) return null;
  final db = ref.read(libraryDatabaseProvider);
  final currentSession = await db.session(session.id) ?? session;
  final templates = await db.templates();
  if (!context.mounted) return null;

  final l10n = AppLocalizations.of(context);
  var name = currentSession.name;
  var teamId = currentSession.teamId ?? assignments[session.id];
  // A team this coach may not see is not offered, but saving must not remove it.
  if (!teams.any((team) => team.id == teamId)) teamId = null;
  var teamChanged = false;
  var templateId = currentSession.templateId;
  if (!templates.any((template) => template.id == templateId)) templateId = null;

  final result = await showDialog<({String name, String? teamId, String? templateId})>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(l10n.libraryEditSession),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              key: const ValueKey('session-edit-name'),
              initialValue: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: InputDecoration(labelText: l10n.librarySessionNameLabel, border: const OutlineInputBorder()),
              onChanged: (value) => name = value,
            ),
            const SizedBox(height: 12),
            PickerField<String>(
              key: const ValueKey('session-edit-team'),
              label: l10n.libraryTeam,
              noneLabel: l10n.libraryNoTeam,
              selected: teamId,
              items: [for (final team in teams) PickerItem(value: team.id, label: team.name)],
              onChanged: (value) => setDialogState(() {
                teamId = value;
                teamChanged = true;
              }),
            ),
            const SizedBox(height: 12),
            PickerField<String>(
              key: const ValueKey('session-edit-template'),
              label: l10n.libraryTagFolder,
              noneLabel: l10n.libraryNoFolder,
              selected: templateId,
              items: [
                for (final template in templates)
                  PickerItem(
                    value: template.id,
                    label: templateLabel(l10n, template),
                  ),
              ],
              onChanged: (value) => setDialogState(() => templateId = value),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.libraryFolderHint,
              style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(color: Theme.of(dialogContext).colorScheme.onSurfaceVariant),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.viewerTagCancel)),
          TextButton.icon(
            key: const ValueKey('session-edit-delete'),
            onPressed: () => Navigator.pop(dialogContext, (name: '', teamId: teamId, templateId: templateId)),
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.libraryDeleteSession),
            style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, (name: name.trim(), teamId: teamId, templateId: templateId)),
            child: Text(l10n.libraryDialogSave),
          ),
        ],
      ),
    ),
  );
  if (result == null || !context.mounted) return null;
  if (result.name.isEmpty) {
    await _confirmDeleteSession(context, ref, session);
    return null;
  }
  try {
    await db.updateSessionName(session.id, result.name);
    await db.updateSessionTemplate(session.id, result.templateId);
    if (teamChanged) await TeamCatalog.setSessionTeam(session.id, result.teamId, db: db);
    if (!context.mounted) return result.name;
    ref.invalidate(sessionTeamAssignmentsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.librarySessionUpdated)));
    }
    return result.name;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.librarySessionUpdateFailed('$error'))));
    }
    return null;
  }
}

Future<void> _confirmDeleteSession(BuildContext context, WidgetRef ref, SessionRow session) async {
  final l10n = AppLocalizations.of(context);
  final ok = await _confirm(context, l10n.libraryDeleteSessionConfirm(session.name), l10n.libraryDeleteSession);
  if (!ok) return;
  try {
    await deleteLibrarySession(ref.read, session.id);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.libraryDeleteFailed)));
    }
  }
}

Future<bool> _confirm(BuildContext context, String message, String action) async {
  final l10n = AppLocalizations.of(context);
  return showConfirmDialog(
    context,
    title: l10n.libraryConfirmTitle,
    message: message,
    confirmLabel: action,
    cancelLabel: l10n.viewerTagCancel,
    danger: true,
    confirmKey: const ValueKey('confirm-delete'),
  );
}

/// The clips of one session, newest first, with filter chips by tag. Long-press starts selecting
/// for a batch delete.
class SessionClipsPage extends ConsumerStatefulWidget {
  const SessionClipsPage({super.key, required this.session});

  final SessionRow session;

  static Route<void> route(SessionRow session) =>
      MaterialPageRoute<void>(builder: (_) => SessionClipsPage(session: session));

  @override
  ConsumerState<SessionClipsPage> createState() => _SessionClipsPageState();
}

class _SessionClipsPageState extends ConsumerState<SessionClipsPage> {
  String? _tag;
  ClipRating? _rating;
  final _selected = <String>{};
  final _searchController = TextEditingController();
  String _search = '';
  bool _exporting = false;
  String? _sessionNameOverride;

  String get _sessionName => _sessionNameOverride ?? widget.session.name;

  static const _exportChannel = MethodChannel('instant_replay/export');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggle(String id) => setState(() => _selected.contains(id) ? _selected.remove(id) : _selected.add(id));

  Future<void> _configureIntros(Map<String, ViewerTag> labels) => showClipExportSettingsDialog(
        context,
        availableTags: labels.values.toList(),
      );

  Future<({Map<String, List<String>> videos, Map<String, List<Map<String, Object?>>> slides})> _introConfigFor(
    ClipExportRunOptions options,
    List<ClipEntry> entries,
    Map<String, ViewerTag> labels,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!options.applyTools) {
      return (videos: <String, List<String>>{}, slides: <String, List<Map<String, Object?>>>{});
    }
    final videos = <String, List<String>>{};
    final slides = <String, List<Map<String, Object?>>>{};
    final teamId = (await TeamCatalog.assignments())[widget.session.id];
    for (final entry in entries) {
      final path = entry.clip.filePath;
      final tags = [for (final id in entry.tagIds) ?labels[id]];
      final player = await TeamCatalog.playerForLabels(
        teamId,
        tags.map((tag) => tag.label(l10n)),
      );
      final assignedIntro = await ClipIntroRepository.resolve(
        teamId: teamId,
        playerId: player?.id,
      );
      if (assignedIntro != null) {
        // An explicit player/team/general intro takes precedence over legacy tag intros.
        // Pass both image and video intros through the rich slide payload so a video intro
        // can receive its configured title and custom club logo as well as the official mark.
        slides[path] = [assignedIntro.toNativeMap()];
        continue;
      }
      final valid = <String>[];
      for (final candidate in options.introsFor(tags)) {
        if (await File(candidate).exists() && !valid.contains(candidate)) valid.add(candidate);
      }
      if (valid.isNotEmpty) videos[path] = valid;
    }
    return (videos: videos, slides: slides);
  }

  /// Uploads the current session to Drive as original clips or as one concatenated MP4.
  Future<void> _uploadToDrive(List<ClipEntry> all, Map<String, ViewerTag> labels) async {
    final clips = _available(all);
    if (clips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).libraryNoVideosYet)));
      return;
    }
    final mode = await showActionSheet<int>(
      context,
      title: AppLocalizations.of(context).libraryUploadDriveTitle,
      items: [
        ActionSheetItem(label: AppLocalizations.of(context).libraryUploadFull, icon: Icons.folder_copy_outlined, value: 0),
        ActionSheetItem(label: AppLocalizations.of(context).libraryUploadSingle, icon: Icons.movie_outlined, value: 1),
      ],
    );
    if (mode == null || !mounted) return;
    final options = await showClipExportModeDialog(context, availableTags: labels.values.toList());
    if (options == null || !mounted) return;
    final introConfig = await _introConfigFor(options, clips, labels);
    await _uploadEntriesToDrive(
      clips, labels, mode: mode, sessionFolderName: _sessionName,
      introPathsByClip: introConfig.videos, introSlidesByClip: introConfig.slides, exportOptions: options,
    );
  }

  /// The clips whose file is on this device: the only ones that can be exported or published.
  List<ClipEntry> _available(List<ClipEntry> clips) =>
      [for (final e in clips) if (clipFileAvailable(e.clip.filePath)) e];

  Future<void> _chooseSelectedExportDestination(
    List<ClipEntry> all,
    Map<String, ViewerTag> labels,
  ) async {
    final clips = _available(all);
    if (!clips.any((e) => _selected.contains(e.clip.id))) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).webLibUnavailableHere)));
      return;
    }
    // Step 1: destination.
    final destination = await showActionSheet<int>(
      context,
      title: AppLocalizations.of(context).libraryExportSelectionTitle,
      items: [
        ActionSheetItem(label: AppLocalizations.of(context).librarySaveLocal, icon: Icons.save_alt, value: 0),
        ActionSheetItem(
            label: AppLocalizations.of(context).libraryUploadDriveTitle, icon: Icons.cloud_upload_outlined, value: 1),
      ],
    );
    if (destination == null || !mounted) return;

    // Step 2 combines format and processing mode in one dialog for both destinations.
    var format = 0;
    final exportOptions = await showClipExportModeDialog(
      context,
      availableTags: labels.values.toList(),
      includeArchiveFormat: true,
      onFormatSelected: (value) => format = value,
    );
    if (exportOptions == null || !mounted) return;
    await _exportSelected(
      clips,
      labels,
      destination: destination,
      format: format,
      exportOptions: exportOptions,
    );
  }

  List<BatchClip> _batchFor(List<ClipEntry> entries, Map<String, ViewerTag> labels) {
    final l10n = AppLocalizations.of(context);
    return [
      for (final entry in entries)
        (
          path: entry.clip.filePath,
          title: entry.clip.title ?? clipName(
            l10n,
            entry.tagIds.map((id) => labels[id]).nonNulls.firstOrNull,
            entry.clip.requestedAt,
          ),
          tags: [
            for (final id in entry.tagIds)
              if (labels[id] case final tag?) ClipOverlayTag(name: tag.label(l10n), color: tag.color),
          ],
          name: '${_safeName(entry.clip.title ?? clipName(l10n, entry.tagIds.map((id) => labels[id]).nonNulls.firstOrNull, entry.clip.requestedAt))}.mp4',
          notes: entry.clip.notes ?? '',
        ),
    ];
  }

  Future<bool> _uploadEntriesToDrive(
    List<ClipEntry> entries,
    Map<String, ViewerTag> labels, {
    required int mode,
    required String sessionFolderName,
    bool separateOnly = false,
    Map<String, List<String>> introPathsByClip = const {},
    Map<String, List<Map<String, Object?>>> introSlidesByClip = const {},
    ClipExportRunOptions? exportOptions,
  }) async {
    if (entries.isEmpty || !mounted) return false;
    final drive = ref.read(googleDriveServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _exporting = true);
    messenger.showSnackBar(SnackBar(content: Text(l10n.libraryConnectingDrive), duration: const Duration(minutes: 5)));
    try {
      final account = await drive.restoreAccount();
      if (account == null) throw StateError(l10n.libraryConnectFirstUpload);
      if (!mounted) return false;
      final target = await showDriveFolderPicker(context, drive, initial: ref.read(driveTargetProvider).folder);
      if (!mounted) return false;
      if (target == null) {
        messenger.hideCurrentSnackBar();
        return false;
      }
      final ordered = [...entries]..sort((a, b) => a.clip.requestedAt.compareTo(b.clip.requestedAt));

      if (mode == 1 && !separateOnly) {
        final requestedName = await showTextInputDialog(
          context: context,
          title: l10n.libraryFileNameTitle,
          label: l10n.libraryFileNameLabel,
          initialValue: _safeName(sessionFolderName),
          suffixText: '.mp4',
        );
        if (requestedName == null || requestedName.trim().isEmpty || !mounted) return false;
        final driveBase = _safeName(p.basename(requestedName.trim()).replaceFirst(RegExp(r'\.mp4$', caseSensitive: false), ''));
        final driveFileName = '$driveBase.mp4';
        final batch = _batchFor(ordered, labels);
        final output = await ClipBatchExport.joinedFile(
          batch,
          driveFileName,
          introPathsByClip: introPathsByClip,
          introSlidesByClip: introSlidesByClip,
          applyTools: exportOptions?.applyTools ?? true,
          showTitle: exportOptions?.showTitle ?? true,
          showTags: exportOptions?.showTags ?? true,
          includeNotesSlide: exportOptions?.includeNotesSlide ?? false,
          includeWatermark: exportOptions?.includeWatermark ?? true,
          notesTemplate: exportOptions?.notesTemplate ?? 'tactical_board',
          notesBackgroundColor: exportOptions?.notesBackgroundColor ?? 0xFF071426,
          notesAccentColor: exportOptions?.notesAccentColor ?? 0xFF25C3E8,
          notesTextColor: exportOptions?.notesTextColor ?? 0xFFEAF2FA,
          notesBackgroundImagePath: exportOptions?.notesBackgroundImagePath,
          notesLogoPath: exportOptions?.notesLogoPath,
          notesAfterClip: exportOptions?.notesAfterClip ?? false,
          includeDrawings: exportOptions?.includeDrawings ?? false,
          drawingPauseSeconds: exportOptions?.drawingPauseSeconds ?? 3,
        );
        final outputFile = File(output);
        try {
          if (!mounted) return false;
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(SnackBar(content: Text(l10n.libraryUploadingJoined), duration: const Duration(minutes: 5)));
          await drive.upload(
            filePath: output,
            fileName: driveFileName,
            mimeType: 'video/mp4',
            parentFolderId: target.id,
          );
        } finally {
          try {
            final workDirectory = outputFile.parent;
            if (await workDirectory.exists()) await workDirectory.delete(recursive: true);
          } catch (error) {
            debugPrint('No se pudo limpiar el vídeo unificado temporal: $error');
          }
        }
      } else {
        final driveSession = await drive.createFolder(_safeName(sessionFolderName), parentId: target.id);
        final manifestClips = <Map<String, Object?>>[];
        final usedNames = <String>{};
        for (var i = 0; i < ordered.length; i++) {
          final entry = ordered[i];
          final primaryTag = entry.tagIds.map((id) => labels[id]).nonNulls.firstOrNull;
          final title = entry.clip.title ?? clipName(l10n, primaryTag, entry.clip.requestedAt);
          final baseName = '${_safeName(title)}.mp4';
          var filename = baseName;
          for (var suffix = 2; !usedNames.add(filename); suffix++) {
            filename = '${_safeName(title)} ($suffix).mp4';
          }
          if (mounted) {
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(SnackBar(content: Text(l10n.libraryUploadingClip(i + 1, ordered.length)), duration: const Duration(minutes: 5)));
          }
          final options = exportOptions;
          final useTools = options?.applyTools ?? true;
          final introVideos = useTools ? (introPathsByClip[entry.clip.filePath] ?? const <String>[]) : const <String>[];
          final introSlides = useTools ? (introSlidesByClip[entry.clip.filePath] ?? const <Map<String, Object?>>[]) : const <Map<String, Object?>>[];
          final drawings = useTools && (options?.includeDrawings ?? false)
              ? await ClipDrawingsStore.load(entry.clip.filePath)
              : const <Map<String, dynamic>>[];
          // Text layers are rasterised in Dart and sent as `bitmaps` beside `drawings`.
          final bitmaps = (useTools && (options?.includeDrawings ?? false))
              ? await telestratorBitmapsForClip(entry.clip.filePath, await ClipDrawingsStore.loadElements(entry.clip.filePath))
              : TelestratorBitmaps.empty;
          final showClipTitle = (options?.showTitle ?? false) && title.trim().isNotEmpty;
          final shouldRender = (options?.includeWatermark ?? true) || showClipTitle ||
              (useTools && (introVideos.isNotEmpty || introSlides.isNotEmpty || (options?.showTags ?? true) ||
                  ((options?.includeNotesSlide ?? false) && (entry.clip.notes ?? '').trim().isNotEmpty) || drawings.isNotEmpty)) ||
              !bitmaps.isEmpty;
          var uploadPath = entry.clip.filePath;
          File? renderedIntro;
          try {
          if (shouldRender) {
            final temp = await getTemporaryDirectory();
            renderedIntro = File(p.join(temp.path, 'drive_intro_${const Uuid().v4()}.mp4'));
            final args = <String, Object?>{
              'input': entry.clip.filePath,
              'output': renderedIntro.path,
              'title': showClipTitle ? title : '',
              'tags': [
                for (final id in entry.tagIds)
                  if (labels[id] case final tag?) {'name': tag.label(l10n), 'color': tag.color},
              ],
              'introVideos': introVideos,
              'introSlides': introSlides,
              'includeWatermark': options?.includeWatermark ?? true,
              'notesTemplate': options?.notesTemplate ?? 'tactical_board',
              'notesBackgroundColor': options?.notesBackgroundColor ?? 0xFF071426,
              'notesAccentColor': options?.notesAccentColor ?? 0xFF25C3E8,
              'notesTextColor': options?.notesTextColor ?? 0xFFEAF2FA,
              'notesBackgroundImagePath': options?.notesBackgroundImagePath,
              'notesLogoPath': options?.notesLogoPath,
              'notes': (options?.includeNotesSlide ?? false) ? (entry.clip.notes ?? '') : '',
              'notesAfterClip': options?.notesAfterClip ?? false,
              'showTitle': showClipTitle,
              'showTags': useTools && (options?.showTags ?? true),
              'drawings': drawings,
              'drawingPauseSeconds': options?.drawingPauseSeconds ?? 3,
            };
            bitmaps.addTo(args);
            await _exportChannel.invokeMethod<void>('overlay', args);
            if (!await renderedIntro.exists() || await renderedIntro.length() == 0) {
              throw StateError(l10n.libraryIntroRenderFailed(title));
            }
            uploadPath = renderedIntro.path;
          }
            await drive.upload(
              filePath: uploadPath,
              fileName: filename,
              mimeType: 'video/mp4',
              parentFolderId: driveSession.id,
            );
          } finally {
            await bitmaps.dispose();
            if (renderedIntro != null && await renderedIntro.exists()) await renderedIntro.delete();
          }
          manifestClips.add({
            'fileName': filename,
            'title': title,
            'requestedAt': entry.clip.requestedAt.toIso8601String(),
            'durationMs': entry.clip.durationMs,
            'tags': [
              for (final id in entry.tagIds)
                if (labels[id] case final tag?) {'name': tag.label(l10n), 'color': tag.color},
            ],
          });
        }
        // The sidecar lets future imports rebuild clip names, timestamps and tags.
        try {
          await _uploadDriveManifest(
            drive,
            driveSession,
            sessionName: sessionFolderName,
            sessionType: widget.session.type.name,
            startedAt: widget.session.startedAt,
            clips: manifestClips,
          );
        } catch (error) {
          debugPrint('No se pudo subir el manifiesto de Drive: $error');
        }
      }
      if (mounted) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(
          content: Text(separateOnly ? l10n.libraryUploadedSeparate : l10n.libraryUploadDone),
        ));
      }
      return true;
    } catch (error) {
      if (mounted) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(l10n.libraryUploadFailed('$error'))));
      }
      return false;
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _uploadDriveManifest(
    GoogleDriveService drive,
    DriveFolder folder, {
    required String sessionName,
    required String sessionType,
    required DateTime startedAt,
    required List<Map<String, Object?>> clips,
  }) async {
    final temp = await getTemporaryDirectory();
    final manifest = File(p.join(temp.path, 'vincerehandball-session-${const Uuid().v4()}.json'));
    try {
      await manifest.writeAsString(jsonEncode({
        'format': 'vincerehandball.session',
        'version': 1,
        'sessionName': sessionName,
        'sessionType': sessionType,
        'startedAt': startedAt.toIso8601String(),
        'clips': clips,
      }), flush: true);
      await drive.upload(
        filePath: manifest.path,
        fileName: 'vincerehandball-session.json',
        mimeType: 'application/json',
        parentFolderId: folder.id,
      );
    } finally {
      if (await manifest.exists()) await manifest.delete();
    }
  }

  /// Publishes the selected clips for the club's staff (team and category are asked first).
  Future<void> _publishSelected(List<ClipEntry> clips) async {
    final ids = [
      for (final e in _available(clips))
        if (_selected.contains(e.clip.id)) e.clip.id,
    ];
    if (ids.isEmpty) return;
    await publishClipsToClub(
      context,
      ref,
      subject: AppLocalizations.of(context).clubPublicSubjectClips(ids.length),
      clipIds: ids,
    );
    if (mounted) setState(_selected.clear);
  }

  /// Publishes the whole session (every clip) as a collection of the public library.
  Future<void> _publishSession(List<ClipEntry> clips) => publishClipsToClub(
        context,
        ref,
        subject: AppLocalizations.of(context).clubPublicSubjectSession(_sessionName),
        clipIds: [
          for (final e in _available(clips)..sort((a, b) => a.clip.requestedAt.compareTo(b.clip.requestedAt))) e.clip.id,
        ],
        collectionName: _sessionName,
        collectionKind: publishKindSession,
      );

  Future<void> _deleteSelected() async {
    final l10n = AppLocalizations.of(context);
    final ids = {..._selected};
    final ok = await _confirm(context, l10n.libraryDeleteClipsConfirm(ids.length), l10n.libraryDelete);
    if (!ok) return;
    try {
      await deleteLibraryClips(ref.read, ids);
      if (mounted) setState(_selected.clear);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.libraryDeleteFailed)),
        );
      }
    }
  }

  Future<({String? title, String notes})?> _editClip(ClipEntry entry, Map<String, ViewerTag> labels) async {
    final l10n = AppLocalizations.of(context);
    final choices = await libraryLabelChoices(ref.read, widget.session.id);
    if (!mounted) return null;
    var title = entry.clip.title ?? '';
    var notes = entry.clip.notes ?? '';
    var requestedAt = entry.clip.requestedAt;
    final selected = {...entry.tagIds};
    var rating = entry.meta.rating;
    var playerId = entry.meta.playerId;
    final rosters = await ref.read(teamRostersProvider.future);
    if (!mounted) return null;
    final teamId = (await TeamCatalog.assignments())[widget.session.id];
    // The players of the session's team (or of every team when it has none).
    final playerChoices = [
      for (final team in rosters)
        if (teamId == null || team.id == teamId || team.players.any((p) => p.id == playerId)) ...team.players,
    ];
    // Only the labels of the folder (tag template) linked to this session are offered. Sessions
    // with no folder get a discreet "Ver todas" toggle instead of the whole app-wide catalogue.
    final sessionRow = await ref.read(libraryDatabaseProvider).session(widget.session.id);
    if (!mounted) return null;
    final hasFolder = sessionRow?.templateId != null;
    final activeSession = ref.read(activeSessionProvider);
    final folderTags = <String, ViewerTag>{
      for (final tag in choices?.tags ??
          (activeSession?.id == widget.session.id ? activeSession!.tags : const <ViewerTag>[]))
        tag.id: tag,
    };
    var showAll = false;
    final result = await showDialog<({String title, String notes, DateTime requestedAt, List<String> tagIds, ClipMeta meta})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.libraryEditClip),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextFormField(
                  initialValue: title,
                  autofocus: true,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.libraryClipNameLabel, border: const OutlineInputBorder()),
                  onChanged: (value) => title = value,
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(l10n.libraryClipDateTime),
                  subtitle: Text(DateFormat.yMMMd(l10n.localeName).add_Hm().format(requestedAt)),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: dialogContext,
                      initialDate: requestedAt,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date == null || !dialogContext.mounted) return;
                    final time = await showTimePicker(
                      context: dialogContext,
                      initialTime: TimeOfDay.fromDateTime(requestedAt),
                    );
                    if (time == null || !dialogContext.mounted) return;
                    setDialogState(() => requestedAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
                  },
                ),
                TextFormField(
                  initialValue: notes,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: InputDecoration(labelText: l10n.libraryClipNotes, border: const OutlineInputBorder()),
                  onChanged: (value) => notes = value,
                ),
                const SizedBox(height: 12),
                Text(l10n.libraryClipRating),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final r in ClipRating.values)
                    ChoiceChip(
                      key: ValueKey('clip-rating-${r.name}'),
                      avatar: Icon(ratingIcon(r), size: 18, color: ratingColor(dialogContext, r)),
                      label: Text(ratingLabel(l10n, r)),
                      selected: rating == r,
                      onSelected: (value) => setDialogState(() => rating = value ? r : null),
                    ),
                ]),
                if (playerChoices.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  PickerField<String>(
                    key: const ValueKey('clip-player'),
                    label: l10n.libraryClipPlayer,
                    noneLabel: l10n.libraryClipNoPlayer,
                    searchable: true,
                    selected: playerChoices.any((p) => p.id == playerId) ? playerId : null,
                    items: [
                      for (final p in playerChoices)
                        PickerItem(value: p.id, label: '${p.number} · ${p.name}', subtitle: p.position),
                    ],
                    onChanged: (value) => setDialogState(() => playerId = value),
                  ),
                ],
                const SizedBox(height: 12),
                Text(l10n.libraryClipTagsMulti),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in (showAll
                            ? {...labels, ...folderTags}
                            : {
                                ...folderTags,
                                // Tags already on the clip stay visible so they can be removed.
                                for (final id in selected)
                                  if (!hasFolder && labels[id] != null) id: labels[id]!,
                              })
                        .values)
                      FilterChip(
                        selected: selected.contains(tag.id),
                        avatar: Icon(Icons.circle, color: tag.colour, size: 18),
                        label: Text(tag.label(AppLocalizations.of(context))),
                        onSelected: (value) => setDialogState(() {
                          if (value) {
                            selected.add(tag.id);
                          } else {
                            selected.remove(tag.id);
                          }
                        }),
                      ),
                  ],
                ),
                if (hasFolder)
                  ...[
                    // Tags from another folder that the clip already carries (removable only).
                    if (selected.any((id) => !folderTags.containsKey(id) && labels[id] != null)) ...[
                      const SizedBox(height: 10),
                      Text(l10n.libraryClipOtherFolder, style: Theme.of(dialogContext).textTheme.labelMedium),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final id in selected)
                          if (!folderTags.containsKey(id) && labels[id] != null)
                            InputChip(
                              avatar: Icon(Icons.circle, color: labels[id]!.colour, size: 18),
                              label: Text(labels[id]!.label(AppLocalizations.of(context))),
                              onDeleted: () => setDialogState(() => selected.remove(id)),
                            ),
                      ]),
                    ],
                  ]
                else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: const ValueKey('clip-tags-show-all'),
                      onPressed: () => setDialogState(() => showAll = !showAll),
                      icon: Icon(showAll ? Icons.filter_list_off_rounded : Icons.filter_list_rounded, size: 18),
                      label: Text(showAll ? l10n.libraryClipSessionOnly : l10n.libraryClipShowAll),
                    ),
                  ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.viewerTagCancel)),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, (title: title.trim(), notes: notes.trim(), requestedAt: requestedAt, tagIds: selected.toList(), meta: ClipMeta(rating: rating, playerId: playerId))), child: Text(l10n.libraryDialogSave)),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return null;
    try {
      await ref.read(libraryDatabaseProvider).updateClip(
        entry.clip.id,
        ClipsCompanion(
          title: Value(result.title.isEmpty ? null : result.title),
          notes: Value(result.notes.isEmpty ? null : result.notes),
          requestedAt: Value(result.requestedAt),
        ),
      );
      await ref.read(libraryDatabaseProvider).setClipTags(entry.clip.id, result.tagIds, author: ref.read(authorStampProvider));
      await ref.read(libraryDatabaseProvider).setClipMeta(entry.clip.id, result.meta);
      final persisted = await ref.read(libraryDatabaseProvider).clip(entry.clip.id);
      if (persisted == null ||
          persisted.title != (result.title.isEmpty ? null : result.title) ||
          (persisted.notes ?? '') != result.notes) {
        throw StateError(l10n.libraryClipChangesUnconfirmed);
      }
      ref.read(clipTagsProvider.notifier).setMany(entry.clip.requestId ?? entry.clip.id, result.tagIds);
      ref.read(clipMetaProvider.notifier).set(entry.clip.requestId ?? entry.clip.id, result.meta);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.libraryClipUpdated)));
      return (title: persisted.title, notes: persisted.notes ?? '');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.libraryClipUpdateFailed('$e'))));
      return null;
    }
  }

  /// Shows only clips tagged [tag] (all when null); a selection keeps only the clips still shown.
  void _filter(String? tag, List<ClipEntry> clips) => setState(() {
    _tag = tag;
    if (tag != null) {
      _selected.removeWhere((id) => !clips.any((e) => e.clip.id == id && e.tagIds.contains(tag)));
    }
  });

  /// Exports the selected clips using the same destination → format flow for Local and Drive.
  Future<void> _exportSelected(
    List<ClipEntry> clips,
    Map<String, ViewerTag> labels, {
    required int destination,
    required int format,
    required ClipExportRunOptions exportOptions,
  }) async {
    final l10n = AppLocalizations.of(context);
    final picked = [
      for (final entry in clips)
        if (_selected.contains(entry.clip.id)) entry,
    ]..sort((a, b) => a.clip.requestedAt.compareTo(b.clip.requestedAt));
    if (picked.isEmpty) return;

    final pickedTags = {for (final entry in picked) entry.tagIds.firstOrNull};
    final onlyTag = pickedTags.length == 1 ? labels[pickedTags.single] : null;
    final base = _safeName([_sessionName, ?onlyTag?.label(l10n)].join(' - '));
    final extension = format == 1 ? '.zip' : '.mp4';
    final requestedName = await showTextInputDialog(
      context: context,
      title: l10n.libraryFileNameTitle,
      label: l10n.libraryFileNameLabel,
      initialValue: base,
      suffixText: extension,
    );
    if (requestedName == null || requestedName.trim().isEmpty || !mounted) return;
    final exportBase = _safeName(
      p.basename(requestedName.trim()).replaceFirst(RegExp(r'\.(mp4|zip)$', caseSensitive: false), ''),
    );
    if (exportBase.isEmpty) return;

    final introConfig = await _introConfigFor(exportOptions, picked, labels);
    final introPathsByClip = introConfig.videos;
    final introSlidesByClip = introConfig.slides;
    if (!mounted) return;

    final batch = _batchFor(picked, labels);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    messenger.showSnackBar(SnackBar(
      content: Text(destination == 0 ? l10n.libraryExportPreparingLocal : l10n.libraryConnectingDrive),
      duration: const Duration(minutes: 5),
    ));
    var result = ClipExportResult.failed;
    String? temporaryArchive;
    try {
      if (destination == 0) {
        if (format == 0) {
          if (!await requestGallerySaveAccess()) {
            result = ClipExportResult.denied;
          } else {
            result = await ClipBatchExport.joined(
              batch,
              '$exportBase.mp4',
              share: false,
              introPathsByClip: introPathsByClip,
              introSlidesByClip: introSlidesByClip,
              applyTools: exportOptions.applyTools,
              showTitle: exportOptions.showTitle,
              showTags: exportOptions.showTags,
              includeNotesSlide: exportOptions.includeNotesSlide,
              notesAfterClip: exportOptions.notesAfterClip,
              includeDrawings: exportOptions.includeDrawings,
              drawingPauseSeconds: exportOptions.drawingPauseSeconds,
              includeWatermark: exportOptions.includeWatermark,
              notesTemplate: exportOptions.notesTemplate,
              notesBackgroundColor: exportOptions.notesBackgroundColor,
              notesAccentColor: exportOptions.notesAccentColor,
              notesTextColor: exportOptions.notesTextColor,
              notesBackgroundImagePath: exportOptions.notesBackgroundImagePath,
              notesLogoPath: exportOptions.notesLogoPath,
            );
          }
        } else {
          // The platform share sheet exposes the device's local Files/Downloads destinations.
          result = await ClipBatchExport.zip(
            batch,
            '$exportBase.zip',
            introPathsByClip: introPathsByClip,
            introSlidesByClip: introSlidesByClip,
            applyTools: exportOptions.applyTools,
            showTitle: exportOptions.showTitle,
            showTags: exportOptions.showTags,
            includeNotesSlide: exportOptions.includeNotesSlide,
            notesAfterClip: exportOptions.notesAfterClip,
            includeDrawings: exportOptions.includeDrawings,
            drawingPauseSeconds: exportOptions.drawingPauseSeconds,
            includeWatermark: exportOptions.includeWatermark,
            notesTemplate: exportOptions.notesTemplate,
            notesBackgroundColor: exportOptions.notesBackgroundColor,
            notesAccentColor: exportOptions.notesAccentColor,
            notesTextColor: exportOptions.notesTextColor,
            notesBackgroundImagePath: exportOptions.notesBackgroundImagePath,
            notesLogoPath: exportOptions.notesLogoPath,
          );
        }
      } else {
        final drive = ref.read(googleDriveServiceProvider);
        final account = await drive.restoreAccount();
        if (account == null) throw StateError(l10n.libraryConnectFirstUpload);
        if (!mounted) return;
        final target = await showDriveFolderPicker(context, drive, initial: ref.read(driveTargetProvider).folder);
        if (!mounted) return;
        if (target == null) return;
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(l10n.libraryGeneratingDriveFile), duration: const Duration(minutes: 5)));
        final fileName = '$exportBase$extension';
        if (format == 0) {
          temporaryArchive = await ClipBatchExport.joinedFile(
            batch,
            fileName,
            introPathsByClip: introPathsByClip,
            introSlidesByClip: introSlidesByClip,
            applyTools: exportOptions.applyTools,
            showTitle: exportOptions.showTitle,
            showTags: exportOptions.showTags,
            includeNotesSlide: exportOptions.includeNotesSlide,
            notesAfterClip: exportOptions.notesAfterClip,
            includeDrawings: exportOptions.includeDrawings,
            drawingPauseSeconds: exportOptions.drawingPauseSeconds,
            includeWatermark: exportOptions.includeWatermark,
            notesTemplate: exportOptions.notesTemplate,
            notesBackgroundColor: exportOptions.notesBackgroundColor,
            notesAccentColor: exportOptions.notesAccentColor,
            notesTextColor: exportOptions.notesTextColor,
            notesBackgroundImagePath: exportOptions.notesBackgroundImagePath,
            notesLogoPath: exportOptions.notesLogoPath,
          );
        } else {
          temporaryArchive = await ClipBatchExport.zipFile(
            batch,
            fileName,
            introPathsByClip: introPathsByClip,
            introSlidesByClip: introSlidesByClip,
            applyTools: exportOptions.applyTools,
            showTitle: exportOptions.showTitle,
            showTags: exportOptions.showTags,
            includeNotesSlide: exportOptions.includeNotesSlide,
            notesAfterClip: exportOptions.notesAfterClip,
            includeDrawings: exportOptions.includeDrawings,
            drawingPauseSeconds: exportOptions.drawingPauseSeconds,
            includeWatermark: exportOptions.includeWatermark,
            notesTemplate: exportOptions.notesTemplate,
            notesBackgroundColor: exportOptions.notesBackgroundColor,
            notesAccentColor: exportOptions.notesAccentColor,
            notesTextColor: exportOptions.notesTextColor,
            notesBackgroundImagePath: exportOptions.notesBackgroundImagePath,
            notesLogoPath: exportOptions.notesLogoPath,
          );
        }
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(l10n.libraryUploadingFile), duration: const Duration(minutes: 5)));
        await drive.upload(
          filePath: temporaryArchive,
          fileName: fileName,
          mimeType: format == 0 ? 'video/mp4' : 'application/zip',
          parentFolderId: target.id,
        );
        result = ClipExportResult.done;
      }
    } catch (error, stackTrace) {
      debugPrint('VincereHandball: error inesperado al exportar la selección: $error\n$stackTrace');
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(l10n.libraryExportFailed('$error'))));
    } finally {
      final archivePathToClean = temporaryArchive;
      if (archivePathToClean != null) {
        try {
          final temporaryDirectory = Directory(p.dirname(archivePathToClean));
          if (await temporaryDirectory.exists()) await temporaryDirectory.delete(recursive: true);
        } catch (error) {
          debugPrint('No se pudo limpiar la exportación temporal: $error');
        }
      }
      messenger.hideCurrentSnackBar();
      if (mounted) setState(() => _exporting = false);
    }

    if (!mounted) return;
    final message = switch (result) {
      ClipExportResult.done => destination == 1
          ? l10n.libraryExportUploadedDrive
          : (format == 0 ? l10n.viewerClipSavedToGallery : null),
      ClipExportResult.denied => l10n.viewerClipGalleryDenied,
      ClipExportResult.noSpace => l10n.viewerClipExportNoSpace,
      ClipExportResult.failed => l10n.viewerClipExportFailed,
    };
    if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  void _showUnavailable() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).webLibUnavailableHere)));
  }

  /// Resolves the video address where that is asynchronous; false when the file is gone.
  Future<bool> _prepare(SessionClip clip) async {
    if (clip.stored case final PreparableClip stored) {
      try {
        await stored.prepare();
      } catch (e) {
        debugPrint('Clip ${clip.clipId} is not readable: $e');
        return false;
      }
    }
    return true;
  }

  /// Opens the review with the clip's tag seeded, so it shows and changes are saved back. Its tag
  /// picker offers the tags of this session's template.
  Future<void> _open(ClipEntry e, Map<String, ViewerTag> labels, {required List<ClipEntry> siblings}) async {
    final choices = await libraryLabelChoices(ref.read, widget.session.id);
    if (!mounted) return;
    ref.read(knownLabelsProvider.notifier).addAll({
      ...labels,
      for (final l in [...?choices?.tags]) l.id: l,
    });
    if (!clipFileAvailable(e.clip.filePath)) return _showUnavailable();
    final clip = sessionClipFromEntry(e);
    if (!await _prepare(clip)) return _showUnavailable();
    final siblingClips = <SessionClip>[];
    for (final entry in _available(siblings)) {
      final sibling = entry.clip.id == e.clip.id ? clip : sessionClipFromEntry(entry);
      if (!identical(sibling, clip) && !await _prepare(sibling)) continue;
      siblingClips.add(sibling);
      ref.read(clipTagsProvider.notifier).setMany(sibling.requestId, entry.tagIds);
    }
    if (!mounted) return;
    await Navigator.of(context).push(ReviewPage.route(
      clip,
      sessionId: widget.session.id,
      labelChoices: choices,
      siblingClips: siblingClips,
      onEditMetadata: (clipId) async {
        final target = siblings.where((entry) => entry.clip.id == clipId || (entry.clip.requestId ?? entry.clip.id) == clipId).firstOrNull;
        if (target == null) return null;
        return _editClip(target, labels);
      },
      onSaveTags: (requestId, tagIds) async {
        final target = siblings.where((entry) => (entry.clip.requestId ?? entry.clip.id) == requestId || entry.clip.id == requestId).firstOrNull;
        if (target == null) throw StateError(AppLocalizations.of(context).libraryClipNotFound);
        await ref.read(libraryDatabaseProvider).setClipTags(target.clip.id, tagIds, author: ref.read(authorStampProvider));
        ref.read(clipTagsProvider.notifier).setMany(requestId, tagIds);
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Keeps tag changes made in the review flowing back into the library.
    ref.watch(clipLabelWriterProvider);
    final clips = ref.watch(sessionClipsProvider(widget.session.id)).value ?? const <ClipEntry>[];
    final labels = ref.watch(libraryLabelsProvider).value ?? const <String, ViewerTag>{};
    final native = ref.watch(capabilitiesProvider).canRenderClips;
    final publicAvailable = native && ref.watch(clubPublicAvailableProvider);
    final isGrid = ref.watch(libraryGridViewProvider);
    final sortOrder = ref.watch(libraryClipSortProvider);
    final players = ref.watch(playerDirectoryProvider);
    String? playerOf(ClipEntry e) {
      final player = players[e.meta.playerId];
      return player == null ? null : '${player.number} ${player.name.split(' ').first}';
    }

    ({String name, ClubRole? role})? authorOf(ClipEntry e) => clipAuthorOf(
          clipAuthor: e.clip.authorName,
          clipRole: e.clip.authorRole,
          sessionAuthor: widget.session.author,
        );

    // Who tagged each tag: only when the clip has several taggers or one that is not this device.
    final tagAuthors = ref.watch(sessionTagAuthorsProvider(widget.session.id)).value ?? const {};
    final ownStamp = ref.watch(authorStampProvider);
    List<({String tag, TagAuthorLabel author})> tagAuthorsOf(ClipEntry e) {
      final visible = visibleTagAuthors(
        tagAuthors[e.clip.id] ?? const [],
        ownDeviceId: ownStamp?.deviceId,
        ownName: ownStamp?.name,
      );
      return [
        for (final id in e.tagIds)
          if (visible[id] case final a? when labels[id] != null) (tag: labels[id]!.label(l10n), author: a),
      ];
    }

    final usedTags = {for (final e in clips) ...e.tagIds};
    final tags = [for (final id in usedTags) ?labels[id]];
    final query = _search.trim().toLowerCase();
    final shown = [
      for (final e in clips)
        if ((_tag == null || e.tagIds.contains(_tag)) &&
            (_rating == null || e.meta.rating == _rating) &&
            (query.isEmpty ||
                (e.clip.title ?? '').toLowerCase().contains(query) ||
                (e.clip.notes ?? '').toLowerCase().contains(query) ||
                e.tagIds.any((id) => (labels[id]?.label(l10n) ?? id).toLowerCase().contains(query))))
          e,
    ]..sort((a, b) => switch (sortOrder) {
        LibraryClipSortOrder.newest => b.clip.requestedAt.compareTo(a.clip.requestedAt),
        LibraryClipSortOrder.oldest => a.clip.requestedAt.compareTo(b.clip.requestedAt),
        LibraryClipSortOrder.title => (a.clip.title ?? '').toLowerCase().compareTo((b.clip.title ?? '').toLowerCase()),
      });
    final selecting = _selected.isNotEmpty;

    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_sessionName),
          leading: VincereNavigationLeading(showBack: !selecting),
          leadingWidth: 104,
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LibraryToolbar(
                moreLabel: l10n.toolbarMore,
                search: LibrarySearch(
                  key: const ValueKey('library-search-clips'),
                  controller: _searchController,
                  hint: l10n.librarySearchHint,
                  clearTooltip: l10n.viewerTagCancel,
                  onChanged: (value) => setState(() => _search = value),
                ),
                selection: selecting
                    ? ToolbarSelection(
                        label: l10n.librarySelected(_selected.length),
                        clearTooltip: l10n.toolbarClearSelection,
                        onClear: () => setState(_selected.clear),
                        actions: [
                          ToolbarAction(
                            key: const ValueKey('library-export-selected-unified'),
                            tooltip: native ? l10n.libraryExport : l10n.webLibExportUnavailable,
                            icon: Icons.ios_share_rounded,
                            busy: _exporting,
                            onPressed: native ? () => _chooseSelectedExportDestination(clips, labels) : null,
                          ),
                          ToolbarAction(
                            key: const ValueKey('library-delete-selected'),
                            tooltip: l10n.libraryDelete,
                            icon: Icons.delete_outline_rounded,
                            onPressed: _deleteSelected,
                          ),
                          if (publicAvailable)
                            ToolbarAction(
                              key: const ValueKey('library-publish-selected'),
                              tooltip: l10n.clubPublicPublishAction,
                              icon: Icons.groups_outlined,
                              onPressed: _exporting ? null : () => _publishSelected(clips),
                            ),
                          ToolbarAction(
                            key: const ValueKey('library-select-all-always-visible'),
                            tooltip: l10n.librarySelectAll,
                            icon: Icons.select_all_rounded,
                            onPressed: shown.isEmpty
                                ? null
                                : () => setState(() => _selected
                                  ..clear()
                                  ..addAll([for (final e in shown) e.clip.id])),
                          ),
                        ],
                      )
                    : null,
                actions: [
                  ToolbarAction(
                    key: const ValueKey('library-select-all-always-visible'),
                    tooltip: l10n.librarySelectAll,
                    icon: Icons.select_all_rounded,
                    onPressed: shown.isEmpty
                        ? null
                        : () => setState(() => _selected
                          ..clear()
                          ..addAll([for (final e in shown) e.clip.id])),
                  ),
                  if (native)
                    ToolbarAction(
                      key: const ValueKey('library-configure-intros'),
                      tooltip: l10n.libraryExportSettings,
                      icon: Icons.tune_rounded,
                      onPressed: _exporting ? null : () => _configureIntros(labels),
                    )
                  else
                    ToolbarAction(
                      key: const ValueKey('library-import-video'),
                      tooltip: l10n.webLibImportVideos,
                      icon: Icons.upload_file_outlined,
                      onPressed: () => _importLocalVideos(context, ref, sessionId: widget.session.id),
                    ),
                  if (publicAvailable)
                    ToolbarAction(
                      key: const ValueKey('library-publish-session'),
                      tooltip: l10n.clubPublicPublishAction,
                      icon: Icons.groups_outlined,
                      onPressed: _exporting || clips.isEmpty ? null : () => _publishSession(clips),
                    ),
                  if (native)
                    ToolbarAction(
                      key: const ValueKey('library-upload-drive'),
                      tooltip: l10n.libraryUploadSession,
                      icon: Icons.cloud_upload_outlined,
                      busy: _exporting,
                      onPressed: clips.isEmpty ? null : () => _uploadToDrive(clips, labels),
                    ),
                  dataExportToolbarAction(
                    context,
                    ref,
                    name: _sessionName,
                    enabled: !_exporting && clips.isNotEmpty,
                    loadClips: (ref) async => [
                      for (final c in await ref.read(libraryClipsProvider.future))
                        if (c.session.id == widget.session.id) c,
                    ]..sort((a, b) => a.entry.clip.requestedAt.compareTo(b.entry.clip.requestedAt)),
                  ),
                ],
              ),
              if (publicAvailable) _SessionDocumentsRow(sessionId: widget.session.id),
              if (clips.isNotEmpty) SessionStatsPanel(entries: clips, labels: labels),
              if (clips.any((e) => e.meta.rating != null))
                LibraryToolbar(
                  key: const ValueKey('library-rating-filter'),
                  filters: [
                    for (final rating in ClipRating.values)
                      ToolbarFilter(
                        key: ValueKey('library-rating-${rating.name}'),
                        icon: ratingIcon(rating),
                        iconColor: ratingColor(context, rating),
                        label: ratingLabel(l10n, rating),
                        count: clips.where((e) => e.meta.rating == rating).length,
                        selected: _rating == rating,
                        onTap: () => setState(() {
                          _rating = _rating == rating ? null : rating;
                          _selected.clear();
                        }),
                      ),
                  ],
                ),
              if (tags.isNotEmpty)
                LibraryToolbar(
                  filters: [
                    ToolbarFilter(
                      key: const ValueKey('library-filter-all'),
                      label: l10n.viewerFilterAll,
                      selected: _tag == null,
                      onTap: () => _filter(null, clips),
                    ),
                    for (final t in tags)
                      ToolbarFilter(
                        key: ValueKey('library-filter-${t.id}'),
                        icon: Icons.circle,
                        iconColor: t.colour,
                        label: t.label(l10n),
                        selected: _tag == t.id,
                        onTap: () => _filter(_tag == t.id ? null : t.id, clips),
                      ),
                  ],
                ),
              Expanded(
                child: clips.isEmpty
                    ? Center(child: Text(l10n.librarySessionClipsEmpty))
                    : shown.isEmpty
                        ? Center(child: Text(l10n.libraryNoMatches))
                        : isGrid
                            ? LayoutBuilder(
                                builder: (context, constraints) => GridView.builder(
                                  padding: const EdgeInsets.all(12),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: constraints.maxWidth >= 650 ? 3 : 2,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                    childAspectRatio: constraints.maxWidth >= 650 ? 1.25 : 1.08,
                                  ),
                                  itemCount: shown.length,
                                  itemBuilder: (context, i) {
                                    final e = shown[i];
                                    final c = e.clip;
                                    final clipTags = e.tagIds.map((id) => labels[id]).nonNulls.toList();
                                    final tag = clipTags.firstOrNull;
                                    final selected = _selected.contains(c.id);
                                    final seconds = ((c.durationMs ?? 0) / 1000).round();
                                    return _ClipGridTile(
                                      key: ValueKey('library-clip-${c.id}'),
                                      filePath: c.filePath,
                                      title: c.title ?? clipName(l10n, tag, c.requestedAt),
                                      subtitle: [
                                        if (!clipFileAvailable(c.filePath)) l10n.webLibUnavailableHere,
                                        l10n.viewerClipDuration(seconds),
                                        DateFormat.yMMMd(l10n.localeName).format(c.requestedAt),
                                        ?playerOf(e),
                                      ].join(' · '),
                                      rating: e.meta.rating,
                                      author: authorOf(e),
                                      tags: clipTags,
                                      selected: selected,
                                      selecting: selecting,
                                      onTap: selecting ? () => _toggle(c.id) : () => _open(e, labels, siblings: shown),
                                      onLongPress: () => _toggle(c.id),
                                      onEdit: () => _editClip(e, labels),
                                    );
                                  },
                                ),
                              )
                            : ListView.builder(
                                itemCount: shown.length,
                                itemBuilder: (context, i) {
                                  final e = shown[i];
                                  final c = e.clip;
                                  final clipTags = e.tagIds.map((id) => labels[id]).nonNulls.toList();
                                  final tag = clipTags.firstOrNull;
                                  final selected = _selected.contains(c.id);
                                  final seconds = ((c.durationMs ?? 0) / 1000).round();
                                  return ListTile(
                                    key: ValueKey('library-clip-${c.id}'),
                                    minTileHeight: 82,
                                    selected: selected,
                                    leading: selecting
                                        ? Checkbox(value: selected, onChanged: (_) => _toggle(c.id))
                                        : SizedBox(
                                            width: 104,
                                            height: 66,
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(kChipRadius),
                                              child: _ClipArtwork(
                                                filePath: c.filePath,
                                                title: c.title ?? clipName(l10n, tag, c.requestedAt),
                                                tags: clipTags,
                                                compact: true,
                                              ),
                                            ),
                                          ),
                                    title: Text(
                                      c.title ?? clipName(l10n, tag, c.requestedAt),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          [
                                            if (!clipFileAvailable(c.filePath)) l10n.webLibUnavailableHere,
                                            l10n.viewerClipDuration(seconds),
                                            DateFormat.yMMMd(l10n.localeName).add_Hm().format(c.requestedAt),
                                            if (clipTags.isNotEmpty) clipTags.map((t) => t.label(l10n)).join(', '),
                                            ?playerOf(e),
                                            if (e.meta.rating != null) ratingLabel(l10n, e.meta.rating!),
                                          ].join(' · '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (authorOf(e) case final a?)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: ClubAuthorChip(key: ValueKey('library-clip-author-${c.id}'), name: a.name, role: a.role),
                                          ),
                                        if (tagAuthorsOf(e).isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: TagAuthorLine(
                                              key: ValueKey('library-clip-tag-authors-${c.id}'),
                                              entries: tagAuthorsOf(e),
                                            ),
                                          ),
                                      ],
                                    ),
                                    trailing: selecting
                                        ? null
                                        : Row(mainAxisSize: MainAxisSize.min, children: [
                                            IconButton(
                                              tooltip: l10n.libraryEditClip,
                                              icon: const Icon(Icons.edit_outlined),
                                              onPressed: () => _editClip(e, labels),
                                            ),
                                          ]),
                                    onTap: selecting ? () => _toggle(c.id) : () => _open(e, labels, siblings: shown),
                                    onLongPress: () => _toggle(c.id),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Documents" entry of the session record: how many club documents are linked to it; opens the
/// list with "link" and "unlink".
class _SessionDocumentsRow extends ConsumerWidget {
  const _SessionDocumentsRow({required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final shared = ref.watch(publishedSessionIdsProvider(sessionId));
    final count = {
      for (final id in shared)
        for (final link in ref.watch(contentLinksProvider(id)).value ?? const <ContentLinkRow>[]) link.fromId,
    }.length;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FlatListRow(
        key: const ValueKey('session-documents'),
        icon: Icons.description_outlined,
        title: count == 0 ? l10n.clubDocsTitle : '${l10n.clubDocsTitle} ($count)',
        titleMaxLines: 1,
        trailing: Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
        onTap: () => showAppSheet<void>(
          context,
          builder: (_) => Consumer(
            builder: (_, ref, _) => LinkedDocumentsSection(
              targetIds: ref.watch(publishedSessionIdsProvider(sessionId)),
              targetKind: 'session',
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      const FlatDivider(),
    ]);
  }
}

class _ClipGridTile extends StatelessWidget {
  const _ClipGridTile({
    super.key,
    required this.filePath,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.selecting,
    required this.onTap,
    required this.onLongPress,
    required this.onEdit,
    required this.tags,
    this.rating,
    this.author,
  });

  final ({String name, ClubRole? role})? author;
  final String filePath;
  final String title;
  final String subtitle;
  final ClipRating? rating;
  final List<ViewerTag> tags;
  final bool selected;
  final bool selecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? theme.colorScheme.secondaryContainer : theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(kControlRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _ClipArtwork(filePath: filePath, title: title, tags: tags),
                  if (rating != null)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: DecoratedBox(
                        key: const ValueKey('library-clip-rating'),
                        decoration: BoxDecoration(color: VincerePalette.of(context).scrim, borderRadius: BorderRadius.circular(kChipRadius)),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(ratingIcon(rating!), size: 16, color: ratingColor(context, rating!)),
                        ),
                      ),
                    ),
                  if (selecting)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Checkbox(
                        value: selected,
                        onChanged: (_) => onTap(),
                        fillColor: WidgetStateProperty.resolveWith((states) =>
                            states.contains(WidgetState.selected) ? theme.colorScheme.primary : theme.colorScheme.surface),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 3),
                      Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                      if (author case final a?)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: ClubAuthorChip(name: a.name, role: a.role),
                        ),
                    ],
                  ),
                ),
                if (!selecting)
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    tooltip: AppLocalizations.of(context).libraryEditClip,
                    icon: const Icon(Icons.edit_outlined, size: 24),
                    onPressed: onEdit,
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clip thumbnail with the clip name on the top-right and assigned tags on the top-left.
/// The same composition is used in grid and list mode so labels stay visible while browsing.
class _ClipArtwork extends StatelessWidget {
  const _ClipArtwork({
    required this.filePath,
    required this.title,
    required this.tags,
    this.compact = false,
  });

  final String filePath;
  final String title;
  final List<ViewerTag> tags;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final visibleTags = tags.map((tag) => tag.label(AppLocalizations.of(context))).toList();
    final tagText = visibleTags.join(' · ');
    final fontSize = compact ? 8.5 : 10.5;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (clipFileAvailable(filePath))
          ClipThumbnail(filePath: filePath)
        else
          ColoredBox(
            key: const ValueKey('library-clip-unavailable'),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Center(
              child: Icon(Icons.cloud_off_outlined,
                  semanticLabel: AppLocalizations.of(context).webLibUnavailableHere,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        Positioned(
          top: compact ? 3 : 6,
          left: compact ? 3 : 6,
          right: compact ? 3 : 6,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (tagText.isNotEmpty)
                Expanded(
                  flex: 5,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: _ClipOverlayPill(
                      text: tagText,
                      background: tags.first.colour.withValues(alpha: 0.94),
                      fontSize: fontSize,
                      alignment: TextAlign.left,
                    ),
                  ),
                )
              else
                const Spacer(flex: 5),
              SizedBox(width: compact ? 3 : 6),
              Expanded(
                flex: 5,
                child: Align(
                  alignment: Alignment.topRight,
                  child: _ClipOverlayPill(
                    text: title,
                    background: VincerePalette.of(context).heroSurface.withValues(alpha: .8),
                    fontSize: fontSize,
                    alignment: TextAlign.right,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClipOverlayPill extends StatelessWidget {
  const _ClipOverlayPill({
    required this.text,
    required this.background,
    required this.fontSize,
    required this.alignment,
  });

  final String text;
  final Color background;
  final double fontSize;
  final TextAlign alignment;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 18),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(kChipRadius)),
        child: Text(
          text,
          textAlign: alignment,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: background.computeLuminance() > 0.48 ? VincerePalette.of(context).heroSurface : VincerePalette.of(context).onHero,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
      );
}

/// A file name without characters Android or ZIP tools reject.
String _safeName(String name) {
  final s = name.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), ' ').trim();
  return s.isEmpty ? 'vincerehandball' : s;
}
