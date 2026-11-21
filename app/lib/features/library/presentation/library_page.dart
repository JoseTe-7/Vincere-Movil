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

import '../../../core/capabilities.dart';
import '../../../core/gallery_permissions.dart';
import '../../../l10n/app_localizations.dart';
import '../../viewer/clips/clip_batch_export.dart';
import '../../viewer/clips/export_preferences.dart';
import '../../viewer/clips/clip_export.dart';
import '../../viewer/clips/clip_transfers.dart';
import '../../viewer/tags/tags.dart';
import '../../viewer/ui/clip_list.dart';
import '../../viewer/ui/review_page.dart';
import '../data/clip_thumbnail.dart';
import '../data/library_database.dart';
import '../data/templates.dart';
import '../library_providers.dart';
import '../../teams/team_catalog.dart';
import '../../profile/drive_provider.dart';
import '../../profile/drive_folder_picker.dart';
import '../../profile/google_drive_service.dart';
import 'session_picker_view.dart';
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

/// Library (SPEC §5.1.6), Android: sessions, newest first. Tap to see the clips; long-press to delete.
class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const LibraryPage());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sessions = ref.watch(librarySessionsProvider);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final teamById = {for (final team in teams) team.id: team.name};
    final assignments = ref.watch(sessionTeamAssignmentsProvider).value ?? const <String, String>{};
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(l10n.libraryTitle),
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
      body: SafeArea(
        child: switch (sessions) {
          AsyncData(value: final list) when list.isEmpty => Center(child: Text(l10n.libraryEmpty)),
          AsyncData(value: final list) => ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, i) {
              final s = list[i];
              return ListTile(
                key: ValueKey('session-${s.session.id}'),
                minTileHeight: 72,
                leading: Icon(switch (s.session.type) {
                  SessionType.match => Icons.sports,
                  SessionType.training => Icons.fitness_center,
                  SessionType.other => Icons.video_library_outlined,
                }),
                title: Text(s.session.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text([
                  sessionSubtitle(l10n, s),
                  if (assignments[s.session.id] case final teamId? when teamById[teamId] != null) teamById[teamId]!,
                ].join(' · ')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(SessionClipsPage.route(s.session)),
                onLongPress: () => _confirmDeleteSession(context, ref, s.session),
              );
            },
          ),
          AsyncError() => Center(child: Text(l10n.libraryLoadError)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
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

enum _ClipSort { newest, oldest, title }

class _SessionClipsPageState extends ConsumerState<SessionClipsPage> {
  String? _tag;
  final _selected = <String>{};
  final _searchController = TextEditingController();
  String _search = '';
  _ClipSort _sort = _ClipSort.newest;
  bool _grid = true;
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

  Future<Map<String, List<String>>> _introPathsFor(
    ClipExportRunOptions options,
    List<ClipEntry> entries,
    Map<String, ViewerTag> labels,
  ) async {
    if (!options.applyTools) return const {};
    final byClip = <String, List<String>>{};
    for (final entry in entries) {
      final path = entry.clip.filePath;
      final tags = [for (final id in entry.tagIds) ?labels[id]];
      final paths = options.introsFor(tags);
      final valid = <String>[];
      for (final candidate in paths) {
        if (await File(candidate).exists() && !valid.contains(candidate)) valid.add(candidate);
      }
      if (valid.isNotEmpty) byClip[path] = valid;
    }
    return byClip;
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
    final introPaths = await _introPathsFor(options, clips, labels);
    await _uploadEntriesToDrive(clips, labels, mode: mode, sessionFolderName: _sessionName, introPathsByClip: introPaths, exportOptions: options);
  }

  /// Uploads selected clips either as one video or as separate MP4s in a new Drive folder.
  Future<void> _uploadSelectedToDrive(List<ClipEntry> clips, Map<String, ViewerTag> labels) async {
    final picked = [for (final entry in clips) if (_selected.contains(entry.clip.id)) entry]
      ..sort((a, b) => a.clip.requestedAt.compareTo(b.clip.requestedAt));
    if (picked.isEmpty) return;
    final mode = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.movie_outlined),
            title: const Text('Unificar selección y subir a Drive'),
            subtitle: const Text('Crea un MP4 con los clips seleccionados, en orden.'),
            onTap: () => Navigator.pop(context, 0),
          ),
          ListTile(
            leading: const Icon(Icons.video_library_outlined),
            title: const Text('Subir clips por separado'),
            subtitle: const Text('Guarda cada MP4 dentro de una carpeta de Drive.'),
            onTap: () => Navigator.pop(context, 1),
          ),
        ]),
      ),
    );
    if (mode == null || !mounted) return;
    final options = await showClipExportModeDialog(context, availableTags: labels.values.toList());
    if (options == null || !mounted) return;
    final introPaths = await _introPathsFor(options, picked, labels);
    final uploaded = await _uploadEntriesToDrive(
      picked,
      labels,
      mode: mode == 0 ? 1 : 0,
      sessionFolderName: '$_sessionName - Selección',
      separateOnly: mode == 1,
      introPathsByClip: introPaths,
      exportOptions: options,
    );
    if (mounted && uploaded && mode == 1) setState(_selected.clear);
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
      final target = await showDriveFolderPicker(context, drive);
      if (!mounted) return false;
      if (target == null) {
        messenger.hideCurrentSnackBar();
        return false;
      }
      final ordered = [...entries]..sort((a, b) => a.clip.requestedAt.compareTo(b.clip.requestedAt));
      final l10n = AppLocalizations.of(context);

      if (mode == 1 && !separateOnly) {
        final nameController = TextEditingController(text: _safeName(sessionFolderName));
        final requestedName = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Nombre del archivo'),
            content: TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Nombre', suffixText: '.mp4'),
              onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, nameController.text.trim()), child: const Text('Continuar')),
            ],
          ),
        );
        nameController.dispose();
        if (requestedName == null || requestedName.trim().isEmpty || !mounted) return false;
        final driveBase = _safeName(p.basename(requestedName.trim()).replaceFirst(RegExp(r'\.mp4$', caseSensitive: false), ''));
        final driveFileName = '$driveBase.mp4';
        final batch = _batchFor(ordered, labels);
        final output = await ClipBatchExport.joinedFile(
          batch,
          driveFileName,
          introPathsByClip: introPathsByClip,
          applyTools: exportOptions?.applyTools ?? true,
          showTitle: exportOptions?.showTitle ?? true,
          showTags: exportOptions?.showTags ?? true,
          includeNotesSlide: exportOptions?.includeNotesSlide ?? false,
          notesAfterClip: exportOptions?.notesAfterClip ?? false,
        );
        if (!mounted) return false;
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(const SnackBar(content: Text('Subiendo vídeo unificado…'), duration: Duration(minutes: 5)));
        await drive.upload(
          filePath: output,
          fileName: driveFileName,
          mimeType: 'video/mp4',
          parentFolderId: target.id,
        );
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
          final introVideos = introPathsByClip[entry.clip.filePath] ?? const <String>[];
          final options = exportOptions;
          final shouldRender = (options?.applyTools ?? true) &&
              (introVideos.isNotEmpty || (options?.showTitle ?? true) || (options?.showTags ?? true) ||
                  ((options?.includeNotesSlide ?? false) && (entry.clip.notes ?? '').trim().isNotEmpty));
          var uploadPath = entry.clip.filePath;
          File? renderedIntro;
          if (shouldRender) {
            final temp = await getTemporaryDirectory();
            renderedIntro = File(p.join(temp.path, 'drive_intro_${const Uuid().v4()}.mp4'));
            await _exportChannel.invokeMethod<void>('overlay', {
              'input': entry.clip.filePath,
              'output': renderedIntro.path,
              'title': title,
              'tags': [
                for (final id in entry.tagIds)
                  if (labels[id] case final tag?) {'name': tag.label(l10n), 'color': tag.color},
              ],
              'introVideos': introVideos,
              'notes': (options?.includeNotesSlide ?? false) ? (entry.clip.notes ?? '') : '',
              'notesAfterClip': options?.notesAfterClip ?? false,
              'showTitle': options?.showTitle ?? true,
              'showTags': options?.showTags ?? true,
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

  Future<void> _editSession() async {
    final teams = await TeamCatalog.load();
    final assignments = await TeamCatalog.assignments();
    if (!mounted) return;
    var name = _sessionName;
    final db = ref.read(libraryDatabaseProvider);
    final currentSession = await db.session(widget.session.id) ?? widget.session;
    final templates = await db.templates();
    if (!mounted) return;
    var teamId = assignments[widget.session.id];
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
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, (name: name.trim(), teamId: teamId, templateId: templateId)),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (result.name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('El nombre no puede estar vacío.')));
      return;
    }
    try {
      await db.updateSessionName(widget.session.id, result.name);
      await db.updateSessionTemplate(widget.session.id, result.templateId);
      await TeamCatalog.setSessionTeam(widget.session.id, result.teamId);
      ref.invalidate(sessionTeamAssignmentsProvider);
      if (mounted) setState(() => _sessionNameOverride = result.name);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar la sesión: $error')),
        );
      }
    }
  }

  Future<({String title, String notes})?> _editClip(ClipEntry entry, Map<String, ViewerTag> labels) async {
    final l10n = AppLocalizations.of(context);
    final choices = await libraryLabelChoices(ref.read, widget.session.id);
    if (!mounted) return null;
    var title = entry.clip.title ?? '';
    var notes = entry.clip.notes ?? '';
    var requestedAt = entry.clip.requestedAt;
    final selected = {...entry.tagIds};
    final available = <String, ViewerTag>{
      ...labels,
      for (final tag in [...?choices?.tags]) tag.id: tag,
    };
    final result = await showDialog<({String title, String notes, DateTime requestedAt, List<String> tagIds})>(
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
                const Text('Etiquetas (puedes elegir varias)'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in available.values)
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
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, (title: title.trim(), notes: notes.trim(), requestedAt: requestedAt, tagIds: selected.toList())), child: const Text('Guardar')),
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
      await ref.read(libraryDatabaseProvider).setClipTags(entry.clip.id, result.tagIds);
      ref.read(clipTagsProvider.notifier).setMany(entry.clip.requestId ?? entry.clip.id, result.tagIds);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Clip actualizado.')));
      return (
        title: result.title.isEmpty
            ? clipName(l10n, result.tagIds.map((id) => available[id]).nonNulls.firstOrNull, result.requestedAt)
            : result.title,
        notes: result.notes,
      );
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

  /// Exports the selected clips, oldest first: joined into one video (gallery or share) or as a ZIP.
  Future<void> _exportSelected(List<ClipEntry> clips, Map<String, ViewerTag> labels) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.movie_outlined),
              title: Text(l10n.libraryExportJoinedGallery),
              onTap: () => Navigator.of(context).pop(0),
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: Text(l10n.libraryExportJoinedShare),
              onTap: () => Navigator.of(context).pop(1),
            ),
            ListTile(
              leading: const Icon(Icons.folder_zip_outlined),
              title: Text(l10n.libraryExportZip),
              onTap: () => Navigator.of(context).pop(2),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final picked = [
      for (final e in clips)
        if (_selected.contains(e.clip.id)) e,
    ]..sort((a, b) => a.clip.requestedAt.compareTo(b.clip.requestedAt));
    if (picked.isEmpty) return;
    final batch = [
      for (final e in picked)
        (
          path: e.clip.filePath,
          title: e.clip.title ?? clipName(
            l10n,
            e.tagIds.map((id) => labels[id]).nonNulls.firstOrNull,
            e.clip.requestedAt,
          ),
          tags: [
            for (final id in e.tagIds)
              if (labels[id] case final tag?) ClipOverlayTag(name: tag.label(l10n), color: tag.color),
          ],
          name: '${_safeName(e.clip.title ?? clipName(l10n, e.tagIds.map((id) => labels[id]).nonNulls.firstOrNull, e.clip.requestedAt))}.mp4',
          notes: e.clip.notes ?? '',
        ),
    ];
    // All of one tag: name the file after the session and that tag.
    final pickedTags = {for (final e in picked) e.tagIds.firstOrNull};
    final onlyTag = pickedTags.length == 1 ? labels[pickedTags.single] : null;
    final base = _safeName([_sessionName, ?onlyTag?.label(l10n)].join(' - '));
    final extension = choice == 2 ? '.zip' : '.mp4';
    final nameController = TextEditingController(text: base);
    final requestedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nombre del archivo'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: InputDecoration(labelText: 'Nombre', suffixText: extension),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, nameController.text.trim()), child: const Text('Continuar')),
        ],
      ),
    );
    nameController.dispose();
    if (requestedName == null || requestedName.trim().isEmpty || !mounted) return;
    final exportBase = _safeName(p.basename(requestedName.trim()).replaceFirst(RegExp(r'\.(mp4|zip)$', caseSensitive: false), ''));
    if (exportBase.isEmpty) return;
    if (choice == 0 && !await requestGallerySaveAccess()) {
      if (!mounted) return;
      final deniedBar = await gallerySaveDeniedSnackBar('No hay permiso para guardar en la galería.');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(deniedBar);
      return;
    }
    if (!mounted) return;
    final exportOptions = await showClipExportModeDialog(context, availableTags: labels.values.toList());
    if (exportOptions == null || !mounted) return;
    final introPathsByClip = await _introPathsFor(exportOptions, picked, labels);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    messenger.showSnackBar(SnackBar(content: Text(l10n.libraryExporting), duration: const Duration(minutes: 5)));
    final result = await switch (choice) {
      0 => ClipBatchExport.joined(batch, '$exportBase.mp4', share: false, introPathsByClip: introPathsByClip, applyTools: exportOptions.applyTools, showTitle: exportOptions.showTitle, showTags: exportOptions.showTags, includeNotesSlide: exportOptions.includeNotesSlide, notesAfterClip: exportOptions.notesAfterClip),
      1 => ClipBatchExport.joined(batch, '$exportBase.mp4', share: true, introPathsByClip: introPathsByClip, applyTools: exportOptions.applyTools, showTitle: exportOptions.showTitle, showTags: exportOptions.showTags, includeNotesSlide: exportOptions.includeNotesSlide, notesAfterClip: exportOptions.notesAfterClip),
      _ => ClipBatchExport.zip(batch, '$exportBase.zip', introPathsByClip: introPathsByClip, applyTools: exportOptions.applyTools, showTitle: exportOptions.showTitle, showTags: exportOptions.showTags, includeNotesSlide: exportOptions.includeNotesSlide, notesAfterClip: exportOptions.notesAfterClip),
    };
    messenger.hideCurrentSnackBar();
    if (!mounted) return;
    setState(() => _exporting = false);
    final message = switch (result) {
      ClipExportResult.done => choice == 0 ? l10n.viewerClipSavedToGallery : null,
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
      labelChoices: choices,
      siblingClips: siblingClips,
      onEditMetadata: (clipId) async {
        final target = siblings.where((entry) => entry.clip.id == clipId).firstOrNull;
        if (target == null) return null;
        return _editClip(target, labels);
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
    final usedTags = {for (final e in clips) ...e.tagIds};
    final tags = [for (final id in usedTags) ?labels[id]];
    final query = _search.trim().toLowerCase();
    final shown = [
      for (final e in clips)
        if ((_tag == null || e.tagIds.contains(_tag)) &&
            (query.isEmpty ||
                (e.clip.title ?? '').toLowerCase().contains(query) ||
                (e.clip.notes ?? '').toLowerCase().contains(query) ||
                e.tagIds.any((id) => (labels[id]?.label(l10n) ?? id).toLowerCase().contains(query))))
          e,
    ];
    shown.sort((a, b) => switch (_sort) {
      _ClipSort.newest => b.clip.requestedAt.compareTo(a.clip.requestedAt),
      _ClipSort.oldest => a.clip.requestedAt.compareTo(b.clip.requestedAt),
      _ClipSort.title => (a.clip.title ?? '').toLowerCase().compareTo((b.clip.title ?? '').toLowerCase()),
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
            if (!selecting)
              Tooltip(
                message: 'Configuración de exportación',
                child: TextButton.icon(
                  key: const ValueKey('library-configure-intros'),
                  icon: Icon(Icons.tune_rounded, color: Theme.of(context).colorScheme.primary),
                  label: const Text('Exportación'),
                  onPressed: _exporting ? null : () => _configureIntros(labels),
                ),
              ),
            if (selecting) ...[
              IconButton(
                tooltip: l10n.librarySelectAll,
                icon: const Icon(Icons.select_all),
                onPressed: () => setState(
                  () => _selected
                    ..clear()
                    ..addAll([for (final e in shown) e.clip.id]),
                ),
              ),
              IconButton(
                key: const ValueKey('library-upload-selected-drive'),
                tooltip: 'Subir selección a Google Drive',
                icon: _exporting
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.cloud_upload_outlined),
                onPressed: _exporting ? null : () => _uploadSelectedToDrive(clips, labels),
              ),
              if (ref.watch(capabilitiesProvider).canShare)
                IconButton(
                  key: const ValueKey('library-export-selected'),
                  tooltip: l10n.libraryExport,
                  icon: _exporting
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.ios_share),
                  onPressed: _exporting ? null : () => _exportSelected(clips, labels),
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
              IconButton(
                tooltip: 'Editar sesión',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _editSession,
              ),
              IconButton(
                tooltip: _grid ? l10n.libraryViewList : l10n.libraryViewGrid,
                icon: Icon(_grid ? Icons.view_list : Icons.grid_view),
                onPressed: () => setState(() => _grid = !_grid),
              ),
              PopupMenuButton<_ClipSort>(
                tooltip: l10n.librarySort,
                icon: const Icon(Icons.sort),
                initialValue: _sort,
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (context) => [
                  PopupMenuItem(value: _ClipSort.newest, child: Text(l10n.librarySortNewest)),
                  PopupMenuItem(value: _ClipSort.oldest, child: Text(l10n.librarySortOldest)),
                  PopupMenuItem(value: _ClipSort.title, child: Text(l10n.librarySortTitle)),
                ],
              ),
              IconButton(
                tooltip: l10n.libraryDeleteSession,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    l10n.libraryDeleteSessionConfirm(_sessionName),
                    l10n.libraryDeleteSession,
                  );
                  if (!ok) return;
                  try {
                    await deleteLibrarySession(ref.read, widget.session.id);
                    if (context.mounted) Navigator.of(context).pop();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.libraryDeleteFailed)));
                    }
                  }
                },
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
                        : _grid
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
                                      subtitle: '${l10n.viewerClipDuration(seconds)} · ${DateFormat.yMMMd(l10n.localeName).format(c.requestedAt)}',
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
                                    subtitle: Text(
                                      [
                                        l10n.viewerClipDuration(seconds),
                                        DateFormat.yMMMd(l10n.localeName).add_Hm().format(c.requestedAt),
                                        if (clipTags.isNotEmpty) clipTags.map((t) => t.label(l10n)).join(', '),
                                      ].join(' · '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: selecting
                                        ? null
                                        : IconButton(
                                            tooltip: 'Editar clip',
                                            icon: const Icon(Icons.edit_outlined),
                                            onPressed: () => _editClip(e, labels),
                                          ),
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
  });

  final String filePath;
  final String title;
  final String subtitle;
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
          style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.w600, height: 1.1),
        ),
      );
}

/// A file name without characters Android or ZIP tools reject.
String _safeName(String name) {
  final s = name.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), ' ').trim();
  return s.isEmpty ? 'vincerehandball' : s;
}
