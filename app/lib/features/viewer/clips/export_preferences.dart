import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/preferences.dart';
import '../../../core/gallery_permissions.dart';
import '../../../l10n/app_localizations.dart';
import '../tags/tags.dart';
import 'clip_intro_config.dart';
import 'clip_template_carousel.dart';
import 'clip_visual_options.dart';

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
    this.includeDrawings = false,
    this.drawingPauseSeconds = 3,
    this.notesTemplate = 'tactical_board',
    this.notesBackgroundColor = 0xFF071426,
    this.notesAccentColor = 0xFF25C3E8,
    this.notesTextColor = 0xFFEAF2FA,
    this.notesBackgroundImagePath,
    this.notesLogoPath,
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
  bool includeDrawings;
  int drawingPauseSeconds;
  String notesTemplate;
  int notesBackgroundColor;
  int notesAccentColor;
  int notesTextColor;
  String? notesBackgroundImagePath;
  String? notesLogoPath;

  static Future<ClipExportPreferences> load() async {
    final prefs = await appPreferences();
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
          includeDrawings: decoded['includeDrawings'] as bool? ?? false,
          drawingPauseSeconds: ((decoded['drawingPauseSeconds'] as num?)?.toInt() ?? 3).clamp(1, 5).toInt(),
          notesTemplate: decoded['notesTemplate'] as String? ?? 'tactical_board',
          notesBackgroundColor: (decoded['notesBackgroundColor'] as num?)?.toInt() ?? 0xFF071426,
          notesAccentColor: (decoded['notesAccentColor'] as num?)?.toInt() ?? 0xFF25C3E8,
          notesTextColor: (decoded['notesTextColor'] as num?)?.toInt() ?? 0xFFEAF2FA,
          notesBackgroundImagePath: decoded['notesBackgroundImagePath'] as String?,
          notesLogoPath: decoded['notesLogoPath'] as String?,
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
    final prefs = await appPreferences();
    await prefs.setString(storageKey, jsonEncode({
      'useGeneralIntro': useGeneralIntro,
      'generalIntroPath': generalIntroPath,
      'useTagIntros': useTagIntros,
      'tagIntroPaths': tagIntroPaths,
      'showTags': showTags,
      'showTitle': showTitle,
      'includeNotesSlide': includeNotesSlide,
      'notesAfterClip': notesAfterClip,
      'includeDrawings': includeDrawings,
      'drawingPauseSeconds': drawingPauseSeconds.clamp(1, 5),
      'notesTemplate': notesTemplate,
      'notesBackgroundColor': notesBackgroundColor,
      'notesAccentColor': notesAccentColor,
      'notesTextColor': notesTextColor,
      'notesBackgroundImagePath': notesBackgroundImagePath,
      'notesLogoPath': notesLogoPath,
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

/// One export's quick choices. `applyTools == false` skips clip tools; the official watermark
/// remains enabled independently so every exported video carries the Vincere brand.
class ClipExportRunOptions {
  const ClipExportRunOptions.virgin({this.showTitle = false})
      : applyTools = false,
        showTags = false,
        includeNotesSlide = false,
        notesAfterClip = false,
        includeDrawings = false,
        drawingPauseSeconds = 3,
        includeWatermark = true,
        notesTemplate = 'tactical_board',
        notesBackgroundColor = 0xFF071426,
        notesAccentColor = 0xFF25C3E8,
        notesTextColor = 0xFFEAF2FA,
        notesBackgroundImagePath = null,
        notesLogoPath = null,
        introPathsByTag = const {};

  const ClipExportRunOptions.tools({
    required this.showTags,
    required this.showTitle,
    required this.includeNotesSlide,
    required this.notesAfterClip,
    required this.introPathsByTag,
    this.includeDrawings = false,
    this.drawingPauseSeconds = 3,
    this.includeWatermark = true,
    this.notesTemplate = 'tactical_board',
    this.notesBackgroundColor = 0xFF071426,
    this.notesAccentColor = 0xFF25C3E8,
    this.notesTextColor = 0xFFEAF2FA,
    this.notesBackgroundImagePath,
    this.notesLogoPath,
  }) : applyTools = true;

  final bool applyTools;
  final bool showTags;
  final bool showTitle;
  final bool includeNotesSlide;
  final bool notesAfterClip;
  final bool includeDrawings;
  final int drawingPauseSeconds;
  final bool includeWatermark;
  final String notesTemplate;
  final int notesBackgroundColor;
  final int notesAccentColor;
  final int notesTextColor;
  final String? notesBackgroundImagePath;
  final String? notesLogoPath;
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

class ExportColorHexField extends StatelessWidget {
  const ExportColorHexField({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final int value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final hex = (value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: TextFormField(
        key: ValueKey('color-$label-$hex'),
        initialValue: '#$hex',
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Padding(
            padding: const EdgeInsets.all(12),
            child: DecoratedBox(decoration: BoxDecoration(color: Color(value), shape: BoxShape.circle)),
          ),
          suffixIcon: IconButton(
            tooltip: 'Abrir selector de color',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () async {
              final picked = await showClipColorPickerDialog(
                context,
                initialColor: value,
                title: 'Color de $label',
              );
              if (picked == null) return;
              onChanged('#${(picked.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}');
            },
          ),
        ),
        textCapitalization: TextCapitalization.characters,
        onChanged: onChanged,
      ),
    );
  }
}

Future<void> showClipExportSettingsDialog(
  BuildContext context, {
  required List<ViewerTag> availableTags,
}) async {
  final settings = await ClipExportPreferences.load();
  if (!context.mounted) return;
  final supportsDrawingExport = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final replacedImages = <String>[];
  final tags = [...availableTags]..sort(
      (a, b) => a.label(AppLocalizations.of(context)).compareTo(b.label(AppLocalizations.of(context))),
    );
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) {
        /// Copies the picked image into app storage under a fresh name, so the live preview never shows
        /// a cached older image.
        Future<String?> pickImage({required String fileName, String? previous}) async {
          final permissionGranted = await requestGalleryPermissions(forVideo: false);
          if (!permissionGranted) return null;
          final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 95);
          if (picked == null) return null;
          final appDir = await getApplicationSupportDirectory();
          final directory = await Directory(p.join(appDir.path, 'export_branding')).create(recursive: true);
          final ext = p.extension(picked.path).isEmpty ? '.png' : p.extension(picked.path);
          final destination = File(p.join(directory.path, '${fileName}_${DateTime.now().microsecondsSinceEpoch}$ext'));
          await File(picked.path).copy(destination.path);
          // The old file is deleted only once the settings are saved (Cancel keeps it in use).
          if (previous != null && previous != destination.path) replacedImages.add(previous);
          return destination.path;
        }

        void updateHex(String value, void Function(int color) update) {
          final raw = value.trim().replaceFirst('#', '');
          if (!RegExp(r'^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$').hasMatch(raw)) return;
          final parsed = int.parse(raw.length == 6 ? 'FF$raw' : raw, radix: 16);
          refresh(() => update(parsed));
        }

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
            width: (MediaQuery.sizeOf(context).width - 64).clamp(260, 540).toDouble(),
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
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () async {
                      final initial = await ClipIntroRepository.load(ClipIntroRepository.generalKey);
                      if (!context.mounted) return;
                      final config = await showClipIntroConfigDialog(
                        context,
                        title: 'Intro general predeterminada',
                        initial: initial,
                      );
                      if (config != null) {
                        await ClipIntroRepository.save(ClipIntroRepository.generalKey, config);
                        refresh(() {});
                      }
                    },
                    icon: const Icon(Icons.movie_filter_outlined),
                    label: const Text('Personalizar intro general'),
                  ),
                ),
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
                if (settings.includeNotesSlide) ...[
                  const SizedBox(height: 12),
                  Text('Plantilla visual', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  ClipTemplateCarousel(
                    value: settings.notesTemplate,
                    onChanged: (value) => refresh(() => settings.notesTemplate = value),
                    kind: ClipSlideKind.notes,
                    backgroundColor: settings.notesBackgroundColor,
                    accentColor: settings.notesAccentColor,
                    textColor: settings.notesTextColor,
                    backgroundImagePath: settings.notesBackgroundImagePath,
                    logoPath: settings.notesLogoPath,
                    onPickBackground: () async {
                      final path = await pickImage(fileName: 'notes_background', previous: settings.notesBackgroundImagePath);
                      if (path != null) refresh(() => settings.notesBackgroundImagePath = path);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text('Colores (HEX)', style: Theme.of(context).textTheme.titleSmall),
                  ExportColorHexField(label: 'Fondo', value: settings.notesBackgroundColor, onChanged: (v) => updateHex(v, (c) => settings.notesBackgroundColor = c)),
                  ExportColorHexField(label: 'Acento', value: settings.notesAccentColor, onChanged: (v) => updateHex(v, (c) => settings.notesAccentColor = c)),
                  ExportColorHexField(label: 'Texto', value: settings.notesTextColor, onChanged: (v) => updateHex(v, (c) => settings.notesTextColor = c)),
                  Wrap(alignment: WrapAlignment.end, children: [
                    TextButton.icon(
                      onPressed: () async {
                        final path = await pickImage(fileName: 'notes_background', previous: settings.notesBackgroundImagePath);
                        if (path != null) refresh(() => settings.notesBackgroundImagePath = path);
                      },
                      icon: const Icon(Icons.image_outlined),
                      label: Text(settings.notesBackgroundImagePath == null ? 'Fondo propio' : 'Cambiar fondo'),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final path = await pickImage(fileName: 'notes_logo', previous: settings.notesLogoPath);
                        if (path != null) refresh(() => settings.notesLogoPath = path);
                      },
                      icon: const Icon(Icons.verified_outlined),
                      label: Text(settings.notesLogoPath == null ? 'Logo del club' : 'Cambiar logo'),
                    ),
                    if (settings.notesBackgroundImagePath != null)
                      IconButton(tooltip: 'Quitar fondo propio', onPressed: () => refresh(() => settings.notesBackgroundImagePath = null), icon: const Icon(Icons.close)),
                    if (settings.notesLogoPath != null)
                      IconButton(tooltip: 'Quitar logo personalizado', onPressed: () => refresh(() => settings.notesLogoPath = null), icon: const Icon(Icons.close)),
                  ]),
                ],
                if (supportsDrawingExport) ...[
                  const Divider(),
                  Text('Dibujos del análisis', style: Theme.of(context).textTheme.titleSmall),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Incluir dibujos guardados al revisar el vídeo'),
                    subtitle: const Text('Añade una pausa con el dibujo visible en cada fotograma marcado.'),
                    value: settings.includeDrawings,
                    onChanged: (value) => refresh(() => settings.includeDrawings = value),
                  ),
                  if (settings.includeDrawings) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Duración de cada pausa'),
                      subtitle: Text('${settings.drawingPauseSeconds} segundos por dibujo'),
                    ),
                    Slider(
                      min: 1,
                      max: 5,
                      divisions: 4,
                      value: settings.drawingPauseSeconds.clamp(1, 5).toDouble(),
                      label: '${settings.drawingPauseSeconds} s',
                      onChanged: (value) => refresh(() => settings.drawingPauseSeconds = value.round()),
                    ),
                  ],
                ],
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: () async {
                await settings.save();
                for (final path in replacedImages) {
                  if (path == settings.notesBackgroundImagePath || path == settings.notesLogoPath) continue;
                  try {
                    final stale = File(path);
                    if (await stale.exists()) await stale.delete();
                  } catch (_) {
                    // A leftover branding image is harmless.
                  }
                }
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

/// Fast per-export confirmation. The original option skips analysis overlays but keeps the watermark.
Future<ClipExportRunOptions?> showClipExportModeDialog(
  BuildContext context, {
  required List<ViewerTag> availableTags,
  bool includeArchiveFormat = false,
  ValueChanged<int>? onFormatSelected,
}) async {
  final settings = await ClipExportPreferences.load();
  if (!context.mounted) return null;
  var showTags = settings.showTags;
  var showTitle = settings.showTitle;
  var includeNotes = settings.includeNotesSlide;
  var notesAfter = settings.notesAfterClip;
  var useGeneralIntro = settings.useGeneralIntro;
  var useTagIntros = settings.useTagIntros;
  final supportsDrawingExport = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  var includeDrawings = supportsDrawingExport && settings.includeDrawings;
  var drawingPauseSeconds = settings.drawingPauseSeconds.clamp(1, 5).toInt();
  var outputFormat = 0;
  final result = await showDialog<ClipExportRunOptions>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        title: const Text('¿Cómo quieres exportar?'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (includeArchiveFormat) ...[
              Text('Formato de salida', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Vídeo MP4'), icon: Icon(Icons.movie_outlined)),
                  ButtonSegment(value: 1, label: Text('ZIP'), icon: Icon(Icons.folder_zip_outlined)),
                ],
                selected: {outputFormat},
                onSelectionChanged: (selection) => refresh(() => outputFormat = selection.first),
              ),
              const Divider(),
            ],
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
            if (supportsDrawingExport) ...[
              const Divider(),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Incluir dibujos del análisis'),
                subtitle: const Text('Inserta una pausa en cada fotograma dibujado.'),
                value: includeDrawings,
                onChanged: (v) => refresh(() => includeDrawings = v ?? false),
              ),
              if (includeDrawings) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pausa por dibujo'),
                  subtitle: Text('$drawingPauseSeconds segundos'),
                ),
                Slider(
                  min: 1,
                  max: 5,
                  divisions: 4,
                  value: drawingPauseSeconds.toDouble(),
                  label: '$drawingPauseSeconds s',
                  onChanged: (value) => refresh(() => drawingPauseSeconds = value.round()),
                ),
              ],
            ],
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          OutlinedButton.icon(
            onPressed: () {
              onFormatSelected?.call(outputFormat);
              Navigator.pop(dialogContext, ClipExportRunOptions.virgin(showTitle: showTitle));
            },
            icon: const Icon(Icons.cleaning_services_outlined),
            label: const Text('Exportar clip original'),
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
              onFormatSelected?.call(outputFormat);
              Navigator.pop(dialogContext, ClipExportRunOptions.tools(
                showTags: showTags,
                showTitle: showTitle,
                includeNotesSlide: includeNotes,
                notesAfterClip: notesAfter,
                introPathsByTag: introMap,
                includeDrawings: includeDrawings,
                drawingPauseSeconds: drawingPauseSeconds,
                includeWatermark: true,
                notesTemplate: settings.notesTemplate,
                notesBackgroundColor: settings.notesBackgroundColor,
                notesAccentColor: settings.notesAccentColor,
                notesTextColor: settings.notesTextColor,
                notesBackgroundImagePath: settings.notesBackgroundImagePath,
                notesLogoPath: settings.notesLogoPath,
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
