import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/gallery_permissions.dart';
import '../../../l10n/app_localizations.dart';
import '../tags/tags.dart';

/// Persisted defaults for every clip export surface (review, library and Drive).
class ClipExportPreferences {
  ClipExportPreferences({
    this.useGeneralIntro = false,
    this.generalIntroPath,
    this.useTagIntros = true,
    Map<String, String>? tagIntroPaths,
    this.showTags = true,
    this.showTitle = true,
    this.includeNotesSlide = false,
    this.notesAfterClip = false,
  }) : tagIntroPaths = tagIntroPaths ?? <String, String>{};

  static const storageKey = 'vincerehandball.export.preferences.v2';
  static const legacyIntroKey = 'vincerehandball.clipTagIntros.v1';

  bool useGeneralIntro;
  String? generalIntroPath;
  bool useTagIntros;
  Map<String, String> tagIntroPaths;
  bool showTags;
  bool showTitle;
  bool includeNotesSlide;
  bool notesAfterClip;

  static Future<ClipExportPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final decoded = jsonDecode(prefs.getString(storageKey) ?? '{}');
      if (decoded is Map<String, dynamic>) {
        final paths = decoded['tagIntroPaths'];
        return ClipExportPreferences(
          useGeneralIntro: decoded['useGeneralIntro'] as bool? ?? false,
          generalIntroPath: decoded['generalIntroPath'] as String?,
          useTagIntros: decoded['useTagIntros'] as bool? ?? true,
          tagIntroPaths: paths is Map
              ? paths.map((key, value) => MapEntry(key.toString(), value.toString()))
              : _legacyPaths(prefs),
          showTags: decoded['showTags'] as bool? ?? true,
          showTitle: decoded['showTitle'] as bool? ?? true,
          includeNotesSlide: decoded['includeNotesSlide'] as bool? ?? false,
          notesAfterClip: decoded['notesAfterClip'] as bool? ?? false,
        );
      }
    } catch (_) {
      // A malformed preference must never block access to the library or export flow.
    }
    return ClipExportPreferences(tagIntroPaths: _legacyPaths(prefs));
  }

  static Map<String, String> _legacyPaths(SharedPreferences prefs) {
    try {
      final decoded = jsonDecode(prefs.getString(legacyIntroKey) ?? '{}');
      if (decoded is Map<String, dynamic>) {
        return decoded.map((key, value) => MapEntry(key, value.toString()));
      }
    } catch (_) {}
    return <String, String>{};
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode({
      'useGeneralIntro': useGeneralIntro,
      'generalIntroPath': generalIntroPath,
      'useTagIntros': useTagIntros,
      'tagIntroPaths': tagIntroPaths,
      'showTags': showTags,
      'showTitle': showTitle,
      'includeNotesSlide': includeNotesSlide,
      'notesAfterClip': notesAfterClip,
    }));
    // Keep old builds' saved tag intros readable during an app downgrade.
    await prefs.setString(legacyIntroKey, jsonEncode(tagIntroPaths));
  }

  List<String> introPathsFor(Iterable<ViewerTag> tags) {
    final result = <String>[];
    if (useGeneralIntro && generalIntroPath != null && generalIntroPath!.isNotEmpty) {
      result.add(generalIntroPath!);
    }
    if (useTagIntros) {
      for (final tag in tags) {
        final path = tagIntroPaths[tag.id];
        if (path != null && path.isNotEmpty && !result.contains(path)) result.add(path);
      }
    }
    return result;
  }
}

/// One export's quick choices. `applyTools == false` means the original, untouched video.
class ClipExportRunOptions {
  const ClipExportRunOptions.virgin()
      : applyTools = false,
        showTags = false,
        showTitle = false,
        includeNotesSlide = false,
        notesAfterClip = false,
        introPathsByTag = const {};

  const ClipExportRunOptions.tools({
    required this.showTags,
    required this.showTitle,
    required this.includeNotesSlide,
    required this.notesAfterClip,
    required this.introPathsByTag,
  }) : applyTools = true;

  final bool applyTools;
  final bool showTags;
  final bool showTitle;
  final bool includeNotesSlide;
  final bool notesAfterClip;
  final Map<String, List<String>> introPathsByTag;

  List<String> introsFor(Iterable<ViewerTag> tags) {
    final paths = <String>[];
    for (final tag in tags) {
      for (final path in introPathsByTag[tag.id] ?? const <String>[]) {
        if (!paths.contains(path)) paths.add(path);
      }
    }
    // General intro paths are stored under the reserved key so batch exporters can prepend them
    // even when a clip has no labels.
    for (final path in introPathsByTag['__general__'] ?? const <String>[]) {
      if (!paths.contains(path)) paths.insert(0, path);
    }
    return paths;
  }
}

Future<void> showClipExportSettingsDialog(
  BuildContext context, {
  required List<ViewerTag> availableTags,
}) async {
  final settings = await ClipExportPreferences.load();
  if (!context.mounted) return;
  final tags = [...availableTags]..sort(
      (a, b) => a.label(AppLocalizations.of(context)).compareTo(b.label(AppLocalizations.of(context))),
    );
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) {
        Future<void> pickIntro({String? tagId}) async {
          final permissionGranted = await requestGalleryPermissions(forVideo: true);
          if (!permissionGranted) return;
          final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
          if (picked == null) return;
          final appDir = await getApplicationSupportDirectory();
          final directory = await Directory(p.join(appDir.path, 'export_intros')).create(recursive: true);
          final ext = p.extension(picked.path).isEmpty ? '.mp4' : p.extension(picked.path);
          final destination = File(p.join(directory.path, tagId == null ? 'general$ext' : '$tagId$ext'));
          await File(picked.path).copy(destination.path);
          if (tagId == null) {
            settings.generalIntroPath = destination.path;
            settings.useGeneralIntro = true;
          } else {
            settings.tagIntroPaths[tagId] = destination.path;
          }
          refresh(() {});
        }

        return AlertDialog(
          title: Row(children: [
            Icon(Icons.tune_rounded, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            const Expanded(child: Text('Configuración de exportación')),
          ]),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Rótulos sobre el vídeo', style: Theme.of(context).textTheme.titleSmall),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mostrar etiquetas en la esquina superior izquierda'),
                  value: settings.showTags,
                  onChanged: (value) => refresh(() => settings.showTags = value),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mostrar nombre del clip en la esquina superior derecha'),
                  value: settings.showTitle,
                  onChanged: (value) => refresh(() => settings.showTitle = value),
                ),
                const Divider(),
                Text('Introducciones', style: Theme.of(context).textTheme.titleSmall),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Añadir intro general'),
                  subtitle: Text(settings.generalIntroPath == null ? 'No hay ningún vídeo seleccionado' : p.basename(settings.generalIntroPath!)),
                  value: settings.useGeneralIntro && settings.generalIntroPath != null,
                  onChanged: (value) => refresh(() => settings.useGeneralIntro = value),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(children: [
                    TextButton.icon(
                      onPressed: () => pickIntro(),
                      icon: const Icon(Icons.video_library_outlined),
                      label: const Text('Elegir intro general'),
                    ),
                    if (settings.generalIntroPath != null)
                      IconButton(
                        tooltip: 'Quitar intro general',
                        onPressed: () => refresh(() {
                          settings.generalIntroPath = null;
                          settings.useGeneralIntro = false;
                        }),
                        icon: const Icon(Icons.close),
                      ),
                  ]),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usar intros asociadas a las etiquetas'),
                  value: settings.useTagIntros,
                  onChanged: (value) => refresh(() => settings.useTagIntros = value),
                ),
                if (settings.useTagIntros && tags.isNotEmpty) ...[
                  for (final tag in tags)
                    ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(start: 12),
                      dense: true,
                      leading: Icon(Icons.sell_outlined, color: tag.colour),
                      title: Text(tag.label(AppLocalizations.of(context))),
                      subtitle: Text(settings.tagIntroPaths[tag.id] == null ? 'Sin intro asignada' : p.basename(settings.tagIntroPaths[tag.id]!)),
                      trailing: Wrap(children: [
                        IconButton(
                          tooltip: 'Elegir vídeo de intro',
                          onPressed: () => pickIntro(tagId: tag.id),
                          icon: const Icon(Icons.video_library_outlined),
                        ),
                        if (settings.tagIntroPaths.containsKey(tag.id))
                          IconButton(
                            tooltip: 'Quitar intro',
                            onPressed: () => refresh(() => settings.tagIntroPaths.remove(tag.id)),
                            icon: const Icon(Icons.close),
                          ),
                      ]),
                    ),
                ],
                const Divider(),
                Text('Diapositiva de notas', style: Theme.of(context).textTheme.titleSmall),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Crear una diapositiva de 5 segundos cuando el clip tenga notas'),
                  subtitle: const Text('Se añadirá al vídeo exportado, no modifica el clip original de la biblioteca.'),
                  value: settings.includeNotesSlide,
                  onChanged: (value) => refresh(() => settings.includeNotesSlide = value),
                ),
                if (settings.includeNotesSlide)
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Antes del clip'), icon: Icon(Icons.first_page)),
                      ButtonSegment(value: true, label: Text('Después del clip'), icon: Icon(Icons.last_page)),
                    ],
                    selected: {settings.notesAfterClip},
                    onSelectionChanged: (values) => refresh(() => settings.notesAfterClip = values.first),
                  ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: () async {
                await settings.save();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Configuración de exportación guardada.')));
                }
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar ajustes'),
            ),
          ],
        );
      },
    ),
  );
}

/// Fast per-export confirmation. The two explicit actions keep the "virgin" export untouched.
Future<ClipExportRunOptions?> showClipExportModeDialog(
  BuildContext context, {
  required List<ViewerTag> availableTags,
}) async {
  final settings = await ClipExportPreferences.load();
  if (!context.mounted) return null;
  var showTags = settings.showTags;
  var showTitle = settings.showTitle;
  var includeNotes = settings.includeNotesSlide;
  var notesAfter = settings.notesAfterClip;
  var useGeneralIntro = settings.useGeneralIntro;
  var useTagIntros = settings.useTagIntros;
  final result = await showDialog<ClipExportRunOptions>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        title: const Text('¿Cómo quieres exportar?'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Con herramientas', style: Theme.of(context).textTheme.titleMedium),
            const Text('Aplica las preferencias guardadas. Puedes ajustar qué elementos incluir solo en esta exportación.'),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Intro general'),
              value: useGeneralIntro && settings.generalIntroPath != null,
              onChanged: settings.generalIntroPath == null ? null : (v) => refresh(() => useGeneralIntro = v ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Intros por etiqueta'),
              value: useTagIntros,
              onChanged: (v) => refresh(() => useTagIntros = v ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Diapositiva de notas (5 s)'),
              value: includeNotes,
              onChanged: (v) => refresh(() => includeNotes = v ?? false),
            ),
            if (includeNotes)
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Antes')),
                  ButtonSegment(value: true, label: Text('Después')),
                ],
                selected: {notesAfter},
                onSelectionChanged: (v) => refresh(() => notesAfter = v.first),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Etiquetas sobre el vídeo'),
              value: showTags,
              onChanged: (v) => refresh(() => showTags = v ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Nombre del clip en el vídeo'),
              value: showTitle,
              onChanged: (v) => refresh(() => showTitle = v ?? false),
            ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(dialogContext, const ClipExportRunOptions.virgin()),
            icon: const Icon(Icons.cleaning_services_outlined),
            label: const Text('Exportar clip virgen'),
          ),
          FilledButton.icon(
            onPressed: () {
              final introMap = <String, List<String>>{};
              if (useGeneralIntro && settings.generalIntroPath != null) {
                introMap['__general__'] = [settings.generalIntroPath!];
              }
              if (useTagIntros) {
                for (final tag in availableTags) {
                  final path = settings.tagIntroPaths[tag.id];
                  if (path != null) introMap[tag.id] = [path];
                }
              }
              Navigator.pop(dialogContext, ClipExportRunOptions.tools(
                showTags: showTags,
                showTitle: showTitle,
                includeNotesSlide: includeNotes,
                notesAfterClip: notesAfter,
                introPathsByTag: introMap,
              ));
            },
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Exportar con herramientas'),
          ),
        ],
      ),
    ),
  );
  return result;
}
