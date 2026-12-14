import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/gallery_permissions.dart';
import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../library/data/library_database.dart';
import '../library/labels.dart';
import '../library/library_providers.dart';
import '../viewer/clips/clip_intro_config.dart';
import '../viewer/clips/clip_template_carousel.dart';
import '../../core/capabilities.dart';
import '../viewer/clips/export_preferences.dart';
import '../viewer/tags/tags.dart';
import 'settings_panel.dart';

/// Every export default (overlays, intros, notes slide, drawings, branding) edited in place inside
/// Settings. There is no "Save" step: each change is written as soon as it is made, like the rest
/// of the Settings screen.
class ExportSettingsSection extends ConsumerStatefulWidget {
  const ExportSettingsSection({super.key, required this.availableTags});

  final List<ViewerTag> availableTags;

  @override
  ConsumerState<ExportSettingsSection> createState() => _ExportSettingsSectionState();
}

class _ExportSettingsSectionState extends ConsumerState<ExportSettingsSection> {
  ClipExportPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final loaded = await ClipExportPreferences.load();
    if (mounted) setState(() => _prefs = loaded);
  }

  /// Applies [change] and persists the result at once.
  void _update(VoidCallback change) {
    final prefs = _prefs;
    if (prefs == null) return;
    setState(change);
    unawaited(prefs.save().catchError((Object e) => debugPrint('Could not save export settings: $e')));
  }

  /// Copies the picked image into app storage under a fresh name, so the live preview never shows a
  /// cached older image, and removes the one it replaces.
  Future<String?> _pickImage({required String fileName, String? previous}) async {
    if (!await requestGalleryPermissions(forVideo: false)) return null;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (picked == null) return null;
    final appDir = await getApplicationSupportDirectory();
    final directory = await Directory(p.join(appDir.path, 'export_branding')).create(recursive: true);
    final ext = p.extension(picked.path).isEmpty ? '.png' : p.extension(picked.path);
    final destination = File(p.join(directory.path, '${fileName}_${DateTime.now().microsecondsSinceEpoch}$ext'));
    await File(picked.path).copy(destination.path);
    if (previous != null && previous != destination.path) unawaited(_deleteQuietly(previous));
    return destination.path;
  }

  static Future<void> _deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // A leftover branding image is harmless.
    }
  }

  Future<void> _pickIntro({String? tagId}) async {
    if (!await requestGalleryPermissions(forVideo: true)) return;
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    final appDir = await getApplicationSupportDirectory();
    final directory = await Directory(p.join(appDir.path, 'export_intros')).create(recursive: true);
    final ext = p.extension(picked.path).isEmpty ? '.mp4' : p.extension(picked.path);
    final destination = File(p.join(directory.path, tagId == null ? 'general$ext' : '$tagId$ext'));
    await File(picked.path).copy(destination.path);
    _update(() {
      if (tagId == null) {
        _prefs!.generalIntroPath = destination.path;
        _prefs!.useGeneralIntro = true;
      } else {
        _prefs!.tagIntroPaths[tagId] = destination.path;
      }
    });
  }

  void _updateHex(String value, void Function(int color) assign) {
    final raw = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$').hasMatch(raw)) return;
    final parsed = int.parse(raw.length == 6 ? 'FF$raw' : raw, radix: 16);
    _update(() => assign(parsed));
  }

  /// One card per tag folder (template); opening it shows only that folder's tags.
  Widget _templateIntroPicker(BuildContext context, ClipExportPreferences prefs, List<ViewerTag> tags, AppLocalizations l10n) {
    final theme = Theme.of(context);
    if (!ref.watch(libraryEnabledProvider)) return _tagIntroRows(prefs, tags, l10n, theme);
    final templates = ref.watch(libraryTemplatesProvider).value ?? const <TemplateRow>[];
    if (templates.isEmpty) return Text('Aún no hay carpetas de etiquetas.', style: theme.textTheme.bodySmall);
    final db = ref.read(libraryDatabaseProvider);
    return GroupedSection(
      header: 'Elige una carpeta de etiquetas',
      children: [
        for (final t in templates)
          GroupedTile(
            key: ValueKey('settings-intro-template-${t.id}'),
            icon: Icons.folder_outlined,
            title: templateLabel(l10n, t),
            chevron: true,
            onTap: () async {
              final content = await db.templateContent(t.id);
              if (content == null || !mounted) return;
              final ids = {for (final tag in content.tags.where((x) => !x.archived)) tag.id};
              final own = tags.where((tag) => ids.contains(tag.id)).toList();
              // ignore: use_build_context_synchronously
              await showAppSheet<void>(context, builder: (ctx) => StatefulBuilder(
                    builder: (ctx, setSheet) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(templateLabel(l10n, t), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('Intros de las etiquetas de esta carpeta.', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 12),
                        _tagIntroRows(prefs, own, l10n, theme, onChanged: () => setSheet(() {})),
                      ]),
                    ),
                  ));
              if (mounted) setState(() {});
            },
          ),
      ],
    );
  }

  Widget _tagIntroRows(ClipExportPreferences prefs, List<ViewerTag> tags, AppLocalizations l10n, ThemeData theme, {VoidCallback? onChanged}) {
    if (tags.isEmpty) return Text('Esta carpeta no tiene etiquetas.', style: theme.textTheme.bodySmall);
    return Column(children: [
      for (final tag in tags)
        ListTile(
          minTileHeight: 56,
          contentPadding: const EdgeInsetsDirectional.only(start: 4),
          leading: Icon(Icons.sell_outlined, color: tag.colour),
          title: Text(tag.label(l10n)),
          subtitle: Text(prefs.tagIntroPaths[tag.id] == null ? 'Sin intro asignada' : p.basename(prefs.tagIntroPaths[tag.id]!)),
          trailing: Wrap(children: [
            IconButton(
              tooltip: 'Elegir vídeo de intro',
              onPressed: () async {
                await _pickIntro(tagId: tag.id);
                onChanged?.call();
              },
              icon: const Icon(Icons.video_library_outlined),
            ),
            if (prefs.tagIntroPaths.containsKey(tag.id))
              IconButton(
                tooltip: 'Quitar intro',
                onPressed: () {
                  _update(() => prefs.tagIntroPaths.remove(tag.id));
                  onChanged?.call();
                },
                icon: const Icon(Icons.close),
              ),
          ]),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    if (prefs == null) {
      return const Padding(
        key: ValueKey('settings-export-loading'),
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    // The Web App keeps a library but cannot render video: nothing here would apply.
    final caps = ref.watch(capabilitiesProvider);
    if (caps.hasPersistentLibrary && !caps.canRenderClips) {
      return Padding(
        key: const ValueKey('settings-export-unavailable'),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
        child: Text(l10n.webLibExportUnavailable, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }
    final supportsDrawingExport = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final tags = [...widget.availableTags]..sort((a, b) => a.label(l10n).compareTo(b.label(l10n)));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SettingsPanel(
        key: const ValueKey('settings-export-overlays'),
        icon: Icons.title_rounded,
        title: 'Rótulos sobre el vídeo',
        subtitle: 'Qué se escribe en las esquinas del clip exportado.',
        child: Column(children: [
          SwitchListTile.adaptive(
            key: const ValueKey('settings-export-show-tags'),
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.north_west_rounded),
            title: const Text('Etiquetas en la esquina superior izquierda'),
            value: prefs.showTags,
            onChanged: (value) => _update(() => prefs.showTags = value),
          ),
          SwitchListTile.adaptive(
            key: const ValueKey('settings-export-show-title'),
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.north_east_rounded),
            title: const Text('Nombre del clip en la esquina superior derecha'),
            value: prefs.showTitle,
            onChanged: (value) => _update(() => prefs.showTitle = value),
          ),
        ]),
      ),
      SettingsPanel(
        key: const ValueKey('settings-export-intros'),
        icon: Icons.movie_filter_outlined,
        title: 'Introducciones',
        subtitle: 'Un vídeo que abre todos los clips, y otro distinto para cada etiqueta.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Añadir intro general'),
            subtitle: Text(
              prefs.generalIntroPath == null ? 'No hay ningún vídeo seleccionado' : p.basename(prefs.generalIntroPath!),
            ),
            value: prefs.useGeneralIntro && prefs.generalIntroPath != null,
            onChanged: prefs.generalIntroPath == null ? null : (value) => _update(() => prefs.useGeneralIntro = value),
          ),
          Wrap(spacing: 8, runSpacing: 4, children: [
            OutlinedButton.icon(
              key: const ValueKey('settings-export-pick-intro'),
              onPressed: _pickIntro,
              icon: const Icon(Icons.video_library_outlined),
              label: Text(prefs.generalIntroPath == null ? 'Elegir intro general' : 'Cambiar intro'),
            ),
            OutlinedButton.icon(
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
                  if (mounted) setState(() {});
                }
              },
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Personalizar intro'),
            ),
            if (prefs.generalIntroPath != null)
              IconButton(
                tooltip: 'Quitar intro general',
                onPressed: () => _update(() {
                  prefs.generalIntroPath = null;
                  prefs.useGeneralIntro = false;
                }),
                icon: const Icon(Icons.close),
              ),
          ]),
          const Divider(height: 24),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Usar intros asociadas a las etiquetas'),
            value: prefs.useTagIntros,
            onChanged: (value) => _update(() => prefs.useTagIntros = value),
          ),
          if (prefs.useTagIntros) _templateIntroPicker(context, prefs, tags, l10n),
        ]),
      ),
      SettingsPanel(
        key: const ValueKey('settings-export-notes'),
        icon: Icons.sticky_note_2_outlined,
        title: 'Diapositiva de notas',
        subtitle: 'Se añade al vídeo exportado; no modifica el clip original de la biblioteca.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SwitchListTile.adaptive(
            key: const ValueKey('settings-export-notes-switch'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Crear una diapositiva de 5 segundos cuando el clip tenga notas'),
            value: prefs.includeNotesSlide,
            onChanged: (value) => _update(() => prefs.includeNotesSlide = value),
          ),
          if (prefs.includeNotesSlide) ...[
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Antes del clip'), icon: Icon(Icons.first_page)),
                ButtonSegment(value: true, label: Text('Después del clip'), icon: Icon(Icons.last_page)),
              ],
              selected: {prefs.notesAfterClip},
              onSelectionChanged: (values) => _update(() => prefs.notesAfterClip = values.first),
            ),
            const SizedBox(height: 16),
            Text('Plantilla visual', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            ClipTemplateCarousel(
              value: prefs.notesTemplate,
              onChanged: (value) => _update(() => prefs.notesTemplate = value),
              kind: ClipSlideKind.notes,
              backgroundColor: prefs.notesBackgroundColor,
              accentColor: prefs.notesAccentColor,
              textColor: prefs.notesTextColor,
              backgroundImagePath: prefs.notesBackgroundImagePath,
              logoPath: prefs.notesLogoPath,
              onPickBackground: () async {
                final path = await _pickImage(fileName: 'notes_background', previous: prefs.notesBackgroundImagePath);
                if (path != null) _update(() => prefs.notesBackgroundImagePath = path);
              },
            ),
            const SizedBox(height: 8),
            Text('Colores (HEX)', style: theme.textTheme.titleSmall),
            ExportColorHexField(
              label: 'Fondo',
              value: prefs.notesBackgroundColor,
              onChanged: (v) => _updateHex(v, (c) => prefs.notesBackgroundColor = c),
            ),
            ExportColorHexField(
              label: 'Acento',
              value: prefs.notesAccentColor,
              onChanged: (v) => _updateHex(v, (c) => prefs.notesAccentColor = c),
            ),
            ExportColorHexField(
              label: 'Texto',
              value: prefs.notesTextColor,
              onChanged: (v) => _updateHex(v, (c) => prefs.notesTextColor = c),
            ),
          ],
        ]),
      ),
      SettingsPanel(
        key: const ValueKey('settings-export-branding'),
        icon: Icons.verified_outlined,
        title: 'Marca y logo',
        subtitle: 'La marca de agua oficial de VincereHandball se aplica siempre al exportar. Aquí añades '
            'el escudo de tu club y un fondo propio para la diapositiva de notas.',
        child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OutlinedButton.icon(
            key: const ValueKey('settings-export-logo'),
            onPressed: () async {
              final path = await _pickImage(fileName: 'notes_logo', previous: prefs.notesLogoPath);
              if (path != null) _update(() => prefs.notesLogoPath = path);
            },
            icon: const Icon(Icons.shield_outlined),
            label: Text(prefs.notesLogoPath == null ? 'Logo del club' : 'Cambiar logo'),
          ),
          if (prefs.notesLogoPath != null)
            IconButton(
              tooltip: 'Quitar logo personalizado',
              onPressed: () => _update(() => prefs.notesLogoPath = null),
              icon: const Icon(Icons.close),
            ),
          OutlinedButton.icon(
            key: const ValueKey('settings-export-background'),
            onPressed: () async {
              final path = await _pickImage(fileName: 'notes_background', previous: prefs.notesBackgroundImagePath);
              if (path != null) _update(() => prefs.notesBackgroundImagePath = path);
            },
            icon: const Icon(Icons.image_outlined),
            label: Text(prefs.notesBackgroundImagePath == null ? 'Fondo propio' : 'Cambiar fondo'),
          ),
          if (prefs.notesBackgroundImagePath != null)
            IconButton(
              tooltip: 'Quitar fondo propio',
              onPressed: () => _update(() => prefs.notesBackgroundImagePath = null),
              icon: const Icon(Icons.close),
            ),
        ]),
      ),
      if (supportsDrawingExport)
        SettingsPanel(
          key: const ValueKey('settings-export-drawings'),
          icon: Icons.draw_outlined,
          title: 'Dibujos del análisis',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Incluir dibujos guardados al revisar el vídeo'),
              subtitle: const Text('Añade una pausa con el dibujo visible en cada fotograma marcado.'),
              value: prefs.includeDrawings,
              onChanged: (value) => _update(() => prefs.includeDrawings = value),
            ),
            if (prefs.includeDrawings) ...[
              Text('Duración de cada pausa: ${prefs.drawingPauseSeconds} s', style: theme.textTheme.titleSmall),
              Slider(
                min: 1,
                max: 5,
                divisions: 4,
                value: prefs.drawingPauseSeconds.clamp(1, 5).toDouble(),
                label: '${prefs.drawingPauseSeconds} s',
                onChanged: (value) => _update(() => prefs.drawingPauseSeconds = value.round()),
              ),
            ],
          ]),
        ),
    ]);
  }
}
