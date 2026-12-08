import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import '../../../core/widgets/text_input_dialog.dart';

import '../../../core/gallery_permissions.dart';
import '../../../l10n/app_localizations.dart';
import '../../viewer/clips/clip_batch_export.dart';
import '../../viewer/clips/clip_drawings.dart';
import '../../viewer/clips/clip_intro_config.dart';
import '../../viewer/clips/export_preferences.dart';
import '../../viewer/clips/clip_export.dart';
import '../../viewer/clips/clip_transfers.dart';
import '../../viewer/tags/tags.dart';
import '../../viewer/ui/clip_list.dart';
import '../../viewer/ui/review_page.dart';
import '../data/clip_meta.dart';
import '../data/clip_thumbnail.dart';
import '../data/library_database.dart';
import '../data/templates.dart';
import '../library_providers.dart';
import '../../club/club_author.dart';
import '../../club/club_author_chip.dart';
import '../../club/club_providers.dart';
import '../../club/club_role.dart';
import '../../teams/team_catalog.dart';
import '../../profile/drive_provider.dart';
import '../../profile/analyst_profile.dart';
import '../../profile/drive_folder_picker.dart';
import '../../profile/google_drive_service.dart';
import '../../settings/settings_providers.dart';
import '../../data_export/data_export_actions.dart';
import '../../playlists/library_clips_provider.dart';
import '../../playlists/playlists_view.dart';
import '../../quicktag/quick_tag_pad.dart' show ratingColor, ratingIcon;
import 'session_picker_view.dart';
import 'session_stats.dart';
import 'templates_page.dart';

/// Imports a Drive training folder as a new local session. The originals in Drive are never changed.
Future<void> _importTrainingFromDrive(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final drive = ref.read(googleDriveServiceProvider);
  try {
    final account = await drive.restoreAccount();
    if (account == null) throw StateError('Conecta Google Drive desde Usuario / Perfil antes de importar.');
    if (!context.mounted) return;
    final folder = await showDriveFolderPicker(
      initial: ref.read(driveTargetProvider).folder,
      context,
      drive,
      title: 'Seleccionar entrenamiento de Google Drive',
    );
    if (!context.mounted || folder == null) return;
    if (folder.id == null) throw StateError('Selecciona una carpeta de entrenamiento, no «Mi unidad».');

    final driveItems = await drive.listFiles(folder.id!);
    final videos = driveItems.where((item) =>
        item.name.toLowerCase().endsWith('.mp4') || item.mimeType == 'video/mp4').toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (videos.isEmpty) throw StateError('La carpeta «${folder.name}» no contiene vídeos MP4.');
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Importar entrenamiento'),
        content: Text('Se descargarán ${videos.length} clips de «${folder.name}» a la biblioteca local. Los archivos originales de Drive no se modificarán.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Importar')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    messenger.showSnackBar(const SnackBar(content: Text('Descargando entrenamiento desde Drive…'), duration: Duration(minutes: 10)));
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
          messenger.showSnackBar(SnackBar(content: Text('Descargando clip ${index + 1} de ${videos.length}…'), duration: const Duration(minutes: 10)));
        }
      }

      final db = ref.read(libraryDatabaseProvider);
      final sessionName = (manifest['sessionName'] as String?)?.trim().isNotEmpty == true
          ? (manifest['sessionName'] as String).trim()
          : folder.name;
      final templateId = labelsByName.isEmpty
          ? null
          : await db.createTemplate(name: 'Etiquetas - $sessionName', sport: 'generic');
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
      messenger.showSnackBar(SnackBar(content: Text('Entrenamiento «${createdSession.name}» importado con ${staged.length} clips. Ya puedes borrarlo localmente y volver a importarlo desde Drive cuando lo necesites.')));
    }
  } catch (error) {
    if (context.mounted) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text('No se pudo importar desde Drive: $error')));
    }
  }
}

/// Library (SPEC §5.1.6), Android: sessions, newest first, with team filtering and direct management.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const LibraryPage());

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  static const _unassignedFilter = '__unassigned__';
  String? _selectedTeamId;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sessions = ref.watch(librarySessionsProvider);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final teamById = {for (final team in teams) team.id: team.name};
    final assignments = ref.watch(sessionTeamAssignmentsProvider).value ?? const <String, String>{};

    return DefaultTabController(
      length: 2,
      child: Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(l10n.libraryTitle),
        bottom: const TabBar(tabs: [
          Tab(key: ValueKey('library-tab-sessions'), icon: Icon(Icons.event_note_outlined), text: 'Sesiones'),
          Tab(key: ValueKey('library-tab-dossiers'), icon: Icon(Icons.playlist_play_rounded), text: 'Recopilaciones'),
        ]),
        actions: [
          IconButton(
            key: const ValueKey('library-import-drive'),
            tooltip: 'Importar entrenamiento desde Google Drive',
            icon: const Icon(Icons.cloud_download_outlined),
            onPressed: () => _importTrainingFromDrive(context, ref),
          ),
          IconButton(
            tooltip: l10n.libraryTemplatesTitle,
            icon: const Icon(Icons.sell_outlined),
            onPressed: () => Navigator.of(context).push(TemplatesPage.route()),
          ),
        ],
      ),
      body: TabBarView(children: [
        SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: TextField(
                key: const ValueKey('library-session-search'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Buscar sesión por nombre',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 58,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                scrollDirection: Axis.horizontal,
                children: [
                  ChoiceChip(
                    key: const ValueKey('library-team-filter-all'),
                    label: const Text('Todos'),
                    selected: _selectedTeamId == null,
                    onSelected: (_) => setState(() => _selectedTeamId = null),
                  ),
                  const SizedBox(width: 8),
                  for (final team in teams) ...[
                    ChoiceChip(
                      key: ValueKey('library-team-filter-${team.id}'),
                      label: Text(team.name),
                      selected: _selectedTeamId == team.id,
                      onSelected: (_) => setState(
                        () => _selectedTeamId = _selectedTeamId == team.id ? null : team.id,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  ChoiceChip(
                    key: const ValueKey('library-team-filter-unassigned'),
                    label: const Text('Sin equipo'),
                    selected: _selectedTeamId == _unassignedFilter,
                    onSelected: (_) => setState(
                      () => _selectedTeamId = _selectedTeamId == _unassignedFilter ? null : _unassignedFilter,
                    ),
                  ),
                ],
              ),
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
                      if (_selectedTeamId == null) return true;
                      final assigned = assignments[session.id];
                      if (_selectedTeamId == _unassignedFilter) {
                        return assigned == null || !teamById.containsKey(assigned);
                      }
                      return assigned == _selectedTeamId;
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
        const SafeArea(child: PlaylistsView()),
      ]),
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
      return const Center(child: Text('No hay sesiones que coincidan con la búsqueda y el equipo seleccionados.'));
    }
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, i) {
        final summary = list[i];
        final session = summary.session;
        final assignedTeam = teamById[assignments[session.id]];
        return ListTile(
          key: ValueKey('session-${session.id}'),
          minTileHeight: 72,
          leading: Icon(switch (session.type) {
            SessionType.match => Icons.sports,
            SessionType.training => Icons.fitness_center,
            SessionType.other => Icons.video_library_outlined,
          }),
          title: Text(session.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text([
            sessionSubtitle(l10n, summary),
            if (assignedTeam != null) assignedTeam,
          ].join(' · ')),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: ValueKey('session-edit-${session.id}'),
                tooltip: 'Editar sesión',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editLibrarySession(context, ref, session),
              ),
              const Icon(Icons.chevron_right),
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
    for (final t in await TeamCatalog.load())
      if (visibleTeams == null || visibleTeams.contains(t.id)) t,
  ];
  final assignments = await TeamCatalog.assignments();
  if (!context.mounted) return null;
  final db = ref.read(libraryDatabaseProvider);
  final currentSession = await db.session(session.id) ?? session;
  final templates = await db.templates();
  if (!context.mounted) return null;

  var name = currentSession.name;
  var teamId = assignments[session.id];
  if (!teams.any((team) => team.id == teamId)) teamId = null;
  var templateId = currentSession.templateId;
  if (!templates.any((template) => template.id == templateId)) templateId = null;

  final result = await showDialog<({String name, String? teamId, String? templateId})>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Editar sesión'),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              key: const ValueKey('session-edit-name'),
              initialValue: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Nombre de la sesión', border: OutlineInputBorder()),
              onChanged: (value) => name = value,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('session-edit-team-$teamId'),
              initialValue: teamId ?? '',
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Equipo', border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem(value: '', child: Text('Sin equipo')),
                for (final team in teams) DropdownMenuItem(value: team.id, child: Text(team.name)),
              ],
              onChanged: (value) => setDialogState(() => teamId = value?.isEmpty == true ? null : value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('session-edit-template-$templateId'),
              initialValue: templateId ?? '',
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Carpeta de etiquetas',
                helperText: 'También puedes cambiarla en entrenamientos importados desde Drive.',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('Sin carpeta de etiquetas')),
                for (final template in templates)
                  DropdownMenuItem(
                    value: template.id,
                    child: Text(template.name ?? switch (template.id) {
                      BuiltInTemplates.football => 'Fútbol',
                      BuiltInTemplates.basketball => 'Baloncesto',
                      BuiltInTemplates.handball => 'Balonmano',
                      BuiltInTemplates.hockey => 'Hockey',
                      BuiltInTemplates.generic => 'General',
                      BuiltInTemplates.migrated => 'Etiquetas anteriores',
                      _ => 'Plantilla',
                    }),
                  ),
              ],
              onChanged: (value) => setDialogState(() => templateId = value?.isEmpty == true ? null : value),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          TextButton.icon(
            key: const ValueKey('session-edit-delete'),
            onPressed: () => Navigator.pop(dialogContext, (name: '', teamId: teamId, templateId: templateId)),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Eliminar sesión'),
            style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, (name: name.trim(), teamId: teamId, templateId: templateId)),
            child: const Text('Guardar'),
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
    await db.updateSessionTeam(session.id, result.teamId);
    await TeamCatalog.setSessionTeam(session.id, result.teamId);
    if (!context.mounted) return result.name;
    ref.invalidate(sessionTeamAssignmentsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sesión actualizada.')));
    }
    return result.name;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo actualizar la sesión: $error')));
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
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.viewerTagCancel)),
        FilledButton(
          key: const ValueKey('confirm-delete'),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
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
  Future<void> _uploadToDrive(List<ClipEntry> clips, Map<String, ViewerTag> labels) async {
    if (clips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Esta sesión todavía no tiene vídeos.')));
      return;
    }
    final mode = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.folder_copy_outlined),
            title: const Text('Subir entrenamiento completo'),
            subtitle: const Text('Copia todos los clips a una carpeta propia dentro de Drive.'),
            onTap: () => Navigator.pop(context, 0),
          ),
          ListTile(
            leading: const Icon(Icons.movie_outlined),
            title: const Text('Subir un solo vídeo unificado'),
            subtitle: const Text('Une todos los clips en orden e incluye sus rótulos.'),
            onTap: () => Navigator.pop(context, 1),
          ),
        ]),
      ),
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

  Future<void> _chooseSelectedExportDestination(
    List<ClipEntry> clips,
    Map<String, ViewerTag> labels,
  ) async {
    // Step 1: destination.
    final destination = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: const Text('Guardar en Local'),
            subtitle: const Text('Exportar al dispositivo'),
            onTap: () => Navigator.pop(sheetContext, 0),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_upload_outlined),
            title: const Text('Subir a Google Drive'),
            subtitle: const Text('Guardar en tu cuenta de Drive'),
            onTap: () => Navigator.pop(sheetContext, 1),
          ),
        ]),
      ),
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
    setState(() => _exporting = true);
    messenger.showSnackBar(const SnackBar(content: Text('Conectando con Google Drive…'), duration: Duration(minutes: 5)));
    try {
      final account = await drive.restoreAccount();
      if (account == null) throw StateError('Conecta Google Drive desde Usuario / Perfil antes de subir archivos.');
      if (!mounted) return false;
      final target = await showDriveFolderPicker(context, drive, initial: ref.read(driveTargetProvider).folder);
      if (!mounted) return false;
      if (target == null) {
        messenger.hideCurrentSnackBar();
        return false;
      }
      final ordered = [...entries]..sort((a, b) => a.clip.requestedAt.compareTo(b.clip.requestedAt));
      final l10n = AppLocalizations.of(context);

      if (mode == 1 && !separateOnly) {
        final requestedName = await showTextInputDialog(
          context: context,
          title: 'Nombre del archivo',
          label: 'Nombre',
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
          messenger.showSnackBar(const SnackBar(content: Text('Subiendo vídeo unificado…'), duration: Duration(minutes: 5)));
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
            messenger.showSnackBar(SnackBar(content: Text('Subiendo clip ${i + 1} de ${ordered.length}…'), duration: const Duration(minutes: 5)));
          }
          final options = exportOptions;
          final useTools = options?.applyTools ?? true;
          final introVideos = useTools ? (introPathsByClip[entry.clip.filePath] ?? const <String>[]) : const <String>[];
          final introSlides = useTools ? (introSlidesByClip[entry.clip.filePath] ?? const <Map<String, Object?>>[]) : const <Map<String, Object?>>[];
          final drawings = useTools && (options?.includeDrawings ?? false)
              ? await ClipDrawingsStore.load(entry.clip.filePath)
              : const <Map<String, dynamic>>[];
          final showClipTitle = (options?.showTitle ?? false) && title.trim().isNotEmpty;
          final shouldRender = (options?.includeWatermark ?? true) || showClipTitle ||
              (useTools && (introVideos.isNotEmpty || introSlides.isNotEmpty || (options?.showTags ?? true) ||
                  ((options?.includeNotesSlide ?? false) && (entry.clip.notes ?? '').trim().isNotEmpty) || drawings.isNotEmpty));
          var uploadPath = entry.clip.filePath;
          File? renderedIntro;
          if (shouldRender) {
            final temp = await getTemporaryDirectory();
            renderedIntro = File(p.join(temp.path, 'drive_intro_${const Uuid().v4()}.mp4'));
            await _exportChannel.invokeMethod<void>('overlay', {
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
            });
            if (!await renderedIntro.exists() || await renderedIntro.length() == 0) {
              throw StateError('No se ha podido generar el vídeo con intro para "$title".');
            }
            uploadPath = renderedIntro.path;
          }
          try {
            await drive.upload(
              filePath: uploadPath,
              fileName: filename,
              mimeType: 'video/mp4',
              parentFolderId: driveSession.id,
            );
          } finally {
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
          content: Text(separateOnly
              ? 'Clips subidos por separado a Google Drive.'
              : 'Subida a Google Drive completada.'),
        ));
      }
      return true;
    } catch (error) {
      if (mounted) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text('No se pudo subir a Drive: $error')));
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
          title: const Text('Editar clip'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextFormField(
                  initialValue: title,
                  autofocus: true,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Nombre del clip', border: OutlineInputBorder()),
                  onChanged: (value) => title = value,
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: const Text('Fecha y hora'),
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
                  decoration: const InputDecoration(labelText: 'Notas', border: OutlineInputBorder()),
                  onChanged: (value) => notes = value,
                ),
                const SizedBox(height: 12),
                const Text('Valoración'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final r in ClipRating.values)
                    ChoiceChip(
                      key: ValueKey('clip-rating-${r.name}'),
                      avatar: Icon(ratingIcon(r), size: 16, color: ratingColor(dialogContext, r)),
                      label: Text(r.label),
                      selected: rating == r,
                      onSelected: (value) => setDialogState(() => rating = value ? r : null),
                    ),
                ]),
                if (playerChoices.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    key: const ValueKey('clip-player'),
                    initialValue: playerChoices.any((p) => p.id == playerId) ? playerId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jugador', isDense: true, border: OutlineInputBorder()),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Sin jugador')),
                      for (final p in playerChoices)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            [
                              '${p.number} · ${p.name}',
                              if (p.position != null) p.position!,
                            ].join(' · '),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => playerId = value,
                  ),
                ],
                const SizedBox(height: 12),
                const Text('Etiquetas (puedes elegir varias)'),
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
                        avatar: Icon(Icons.circle, color: tag.colour, size: 14),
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
                      Text('De otra carpeta', style: Theme.of(dialogContext).textTheme.labelMedium),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final id in selected)
                          if (!folderTags.containsKey(id) && labels[id] != null)
                            InputChip(
                              avatar: Icon(Icons.circle, color: labels[id]!.colour, size: 14),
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
                      label: Text(showAll ? 'Solo las de la sesión' : 'Ver todas'),
                    ),
                  ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, (title: title.trim(), notes: notes.trim(), requestedAt: requestedAt, tagIds: selected.toList(), meta: ClipMeta(rating: rating, playerId: playerId))), child: const Text('Guardar')),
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
        throw StateError('Los cambios del clip no se han confirmado en la biblioteca.');
      }
      ref.read(clipTagsProvider.notifier).setMany(entry.clip.requestId ?? entry.clip.id, result.tagIds);
      ref.read(clipMetaProvider.notifier).set(entry.clip.requestId ?? entry.clip.id, result.meta);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Clip actualizado.')));
      return (title: persisted.title, notes: persisted.notes ?? '');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo actualizar el clip: $e')));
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
      title: 'Nombre del archivo',
      label: 'Nombre',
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
      content: Text(destination == 0 ? 'Preparando exportación local…' : 'Conectando con Google Drive…'),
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
        if (account == null) throw StateError('Conecta Google Drive desde Usuario / Perfil antes de subir archivos.');
        if (!mounted) return;
        final target = await showDriveFolderPicker(context, drive, initial: ref.read(driveTargetProvider).folder);
        if (!mounted) return;
        if (target == null) return;
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(const SnackBar(content: Text('Generando archivo para Google Drive…'), duration: Duration(minutes: 5)));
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
        messenger.showSnackBar(const SnackBar(content: Text('Subiendo archivo a Google Drive…'), duration: Duration(minutes: 5)));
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
      if (mounted) messenger.showSnackBar(SnackBar(content: Text('No se pudo completar la exportación: $error')));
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
          ? 'Exportación subida a Google Drive.'
          : (format == 0 ? l10n.viewerClipSavedToGallery : null),
      ClipExportResult.denied => l10n.viewerClipGalleryDenied,
      ClipExportResult.noSpace => l10n.viewerClipExportNoSpace,
      ClipExportResult.failed => l10n.viewerClipExportFailed,
    };
    if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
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
    final clip = sessionClipFromEntry(e);
    final siblingClips = <SessionClip>[];
    for (final entry in siblings) {
      final sibling = sessionClipFromEntry(entry);
      siblingClips.add(sibling);
      ref.read(clipTagsProvider.notifier).setMany(sibling.requestId, entry.tagIds);
    }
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
        if (target == null) throw StateError('No se encuentra el clip que se está editando.');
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
          title: Text(selecting ? l10n.librarySelected(_selected.length) : _sessionName),
          leading: VincereNavigationLeading(
            showBack: !selecting,
            prefix: selecting ? IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_selected.clear)) : null,
          ),
          leadingWidth: 104,
          actions: [
            IconButton(
              key: const ValueKey('library-select-all-always-visible'),
              tooltip: l10n.librarySelectAll,
              icon: const Icon(Icons.select_all),
              onPressed: shown.isEmpty ? null : () => setState(() => _selected
                ..clear()
                ..addAll([for (final e in shown) e.clip.id])),
            ),
            if (!selecting)
              IconButton(
                key: const ValueKey('library-configure-intros'),
                tooltip: 'Configuración de exportación',
                color: Theme.of(context).colorScheme.onSurface,
                icon: const Icon(Icons.tune_rounded),
                onPressed: _exporting ? null : () => _configureIntros(labels),
              ),
            if (selecting) ...[
              IconButton(
                key: const ValueKey('library-export-selected-unified'),
                tooltip: 'Exportar',
                icon: _exporting
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.ios_share),
                onPressed: _exporting ? null : () => _chooseSelectedExportDestination(clips, labels),
              ),
              IconButton(
                key: const ValueKey('library-delete-selected'),
                tooltip: l10n.libraryDelete,
                icon: const Icon(Icons.delete_outline),
                onPressed: _deleteSelected,
              ),
            ] else ...[
              IconButton(
                key: const ValueKey('library-upload-drive'),
                tooltip: 'Subir sesión a Google Drive',
                icon: _exporting ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.cloud_upload_outlined),
                onPressed: _exporting || clips.isEmpty ? null : () => _uploadToDrive(clips, labels),
              ),
              DataExportMenuButton(
                name: _sessionName,
                enabled: !_exporting && clips.isNotEmpty,
                loadClips: (ref) async => [
                  for (final c in await ref.read(libraryClipsProvider.future))
                    if (c.session.id == widget.session.id) c,
                ]..sort((a, b) => a.entry.clip.requestedAt.compareTo(b.entry.clip.requestedAt)),
              ),
            ],
          ],
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: TextField(
                  key: const ValueKey('library-search-clips'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l10n.librarySearchHint,
                    labelText: l10n.librarySearch,
                    isDense: true,
                    border: const OutlineInputBorder(),
                    suffixIcon: _search.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.viewerTagCancel,
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _search = '');
                            },
                          ),
                  ),
                ),
              ),
              if (clips.isNotEmpty) SessionStatsPanel(entries: clips, labels: labels),
              if (clips.any((e) => e.meta.rating != null))
                SizedBox(
                  height: 52,
                  child: ListView(
                    key: const ValueKey('library-rating-filter'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    children: [
                      for (final rating in ClipRating.values)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: ChoiceChip(
                            key: ValueKey('library-rating-${rating.name}'),
                            avatar: Icon(ratingIcon(rating), size: 16, color: ratingColor(context, rating)),
                            label: Text('${rating.label} (${clips.where((e) => e.meta.rating == rating).length})'),
                            selected: _rating == rating,
                            onSelected: (_) => setState(() {
                              _rating = _rating == rating ? null : rating;
                              _selected.clear();
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
              if (tags.isNotEmpty)
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    children: [
                      ChoiceChip(
                        key: const ValueKey('library-filter-all'),
                        label: Text(l10n.viewerFilterAll),
                        selected: _tag == null,
                        onSelected: (_) => _filter(null, clips),
                      ),
                      for (final t in tags)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: ChoiceChip(
                            key: ValueKey('library-filter-${t.id}'),
                            avatar: Icon(Icons.circle, size: 14, color: t.colour),
                            label: Text(t.label(l10n)),
                            selected: _tag == t.id,
                            onSelected: (_) => _filter(_tag == t.id ? null : t.id, clips),
                          ),
                        ),
                    ],
                  ),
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
                                              borderRadius: BorderRadius.circular(8),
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
                                            l10n.viewerClipDuration(seconds),
                                            DateFormat.yMMMd(l10n.localeName).add_Hm().format(c.requestedAt),
                                            if (clipTags.isNotEmpty) clipTags.map((t) => t.label(l10n)).join(', '),
                                            ?playerOf(e),
                                            if (e.meta.rating != null) e.meta.rating!.label,
                                          ].join(' · '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (authorOf(e) case final a?)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: ClubAuthorChip(key: ValueKey('library-clip-author-${c.id}'), name: a.name, role: a.role),
                                          ),
                                      ],
                                    ),
                                    trailing: selecting
                                        ? null
                                        : Row(mainAxisSize: MainAxisSize.min, children: [
                                            IconButton(
                                              tooltip: 'Editar clip',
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
      borderRadius: BorderRadius.circular(12),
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
                        decoration: BoxDecoration(color: const Color(0xB3000000), borderRadius: BorderRadius.circular(12)),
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
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Editar clip',
                    icon: const Icon(Icons.edit_outlined, size: 18),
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
        ClipThumbnail(filePath: filePath),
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
                    background: const Color(0xCC071426),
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
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(5)),
        child: Text(
          text,
          textAlign: alignment,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: background.computeLuminance() > 0.48 ? const Color(0xFF102033) : Colors.white,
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
