import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/gallery_permissions.dart';
import 'clip_template_carousel.dart';
import 'clip_visual_options.dart';

/// Intro owned by a team, player or the general export defaults.
/// Images are turned into five-second branded slides by the native export pipeline.
class ClipIntroConfig {
  const ClipIntroConfig({
    required this.mediaPath,
    required this.isVideo,
    this.template = 'tactical_board',
    this.backgroundColor = 0xFF071426,
    this.accentColor = 0xFF25C3E8,
    this.textColor = 0xFFEAF2FA,
    this.logoPath,
    this.title = 'Presentación',
  });

  final String mediaPath;
  final bool isVideo;
  final String template;
  final int backgroundColor;
  final int accentColor;
  final int textColor;
  final String? logoPath;
  final String title;

  Map<String, Object?> toJson() => {
        'mediaPath': mediaPath,
        'isVideo': isVideo,
        'template': template,
        'backgroundColor': backgroundColor,
        'accentColor': accentColor,
        'textColor': textColor,
        'logoPath': logoPath,
        'title': title,
      };

  factory ClipIntroConfig.fromJson(Map<String, dynamic> json) => ClipIntroConfig(
        mediaPath: json['mediaPath'] as String? ?? '',
        isVideo: json['isVideo'] as bool? ?? true,
        template: json['template'] as String? ?? 'tactical_board',
        backgroundColor: (json['backgroundColor'] as num?)?.toInt() ?? 0xFF071426,
        accentColor: (json['accentColor'] as num?)?.toInt() ?? 0xFF25C3E8,
        textColor: (json['textColor'] as num?)?.toInt() ?? 0xFFEAF2FA,
        logoPath: json['logoPath'] as String?,
        title: json['title'] as String? ?? 'Presentación',
      );

  Map<String, Object?> toNativeMap() => {
        'path': mediaPath,
        'isVideo': isVideo,
        'template': template,
        'backgroundColor': backgroundColor,
        'accentColor': accentColor,
        'textColor': textColor,
        'logoPath': logoPath,
        'title': title,
      };
}

abstract final class ClipIntroRepository {
  static const storageKey = 'vincerehandball.clipIntros.v1';
  static const generalKey = 'general';
  static String teamKey(String teamId) => 'team:$teamId';
  static String playerKey(String teamId, String playerId) => 'player:$teamId:$playerId';

  static Future<Map<String, ClipIntroConfig>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final decoded = jsonDecode(prefs.getString(storageKey) ?? '{}');
      if (decoded is! Map) return <String, ClipIntroConfig>{};
      return {
        for (final entry in decoded.entries)
          if (entry.value is Map)
            entry.key.toString(): ClipIntroConfig.fromJson(Map<String, dynamic>.from(entry.value as Map)),
      };
    } catch (_) {
      return <String, ClipIntroConfig>{};
    }
  }

  static Future<ClipIntroConfig?> load(String key) async => (await loadAll())[key];

  static Future<void> save(String key, ClipIntroConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    final all = Map<String, ClipIntroConfig>.from(await loadAll())..[key] = config;
    await prefs.setString(storageKey, jsonEncode({
      for (final entry in all.entries) entry.key: entry.value.toJson(),
    }));
  }

  static Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final all = Map<String, ClipIntroConfig>.from(await loadAll())..remove(key);
    await prefs.setString(storageKey, jsonEncode({
      for (final entry in all.entries) entry.key: entry.value.toJson(),
    }));
  }

  /// Player → team → general priority. An absent/empty config is treated as not configured.
  static Future<ClipIntroConfig?> resolve({String? teamId, String? playerId}) async {
    final all = await loadAll();
    final keys = <String>[
      if (teamId != null && playerId != null) playerKey(teamId, playerId),
      if (teamId != null) teamKey(teamId),
      generalKey,
    ];
    for (final key in keys) {
      final candidate = all[key];
      if (candidate != null && candidate.mediaPath.trim().isNotEmpty && File(candidate.mediaPath).existsSync()) {
        return candidate;
      }
    }
    return null;
  }
}

Future<ClipIntroConfig?> showClipIntroConfigDialog(
  BuildContext context, {
  required String title,
  ClipIntroConfig? initial,
}) async {
  var mediaPath = initial?.mediaPath;
  var isVideo = initial?.isVideo ?? true;
  var template = initial?.template ?? 'tactical_board';
  var backgroundColor = initial?.backgroundColor ?? 0xFF071426;
  var accentColor = initial?.accentColor ?? 0xFF25C3E8;
  var textColor = initial?.textColor ?? 0xFFEAF2FA;
  var logoPath = initial?.logoPath;
  var introTitle = initial?.title ?? 'Presentación';

  Future<String?> copyToAppStorage(XFile picked, String prefix) async {
    final root = await getApplicationSupportDirectory();
    final directory = await Directory(p.join(root.path, 'intro_branding')).create(recursive: true);
    final extension = p.extension(picked.path).isEmpty ? (isVideo ? '.mp4' : '.png') : p.extension(picked.path);
    final file = File(p.join(directory.path, '${prefix}_${DateTime.now().microsecondsSinceEpoch}$extension'));
    await File(picked.path).copy(file.path);
    return file.path;
  }

  void setColor(String value, ValueChanged<int> setValue, StateSetter refresh) {
    final raw = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$').hasMatch(raw)) return;
    final parsed = int.parse(raw.length == 6 ? 'FF$raw' : raw, radix: 16);
    refresh(() => setValue(parsed));
  }

  return showDialog<ClipIntroConfig>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, refresh) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: (MediaQuery.sizeOf(dialogContext).width - 64).clamp(260, 520).toDouble(),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text('Contenido de la intro', style: Theme.of(dialogContext).textTheme.titleSmall),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Vídeo'), icon: Icon(Icons.video_library_outlined)),
                  ButtonSegment(value: false, label: Text('Imagen'), icon: Icon(Icons.image_outlined)),
                ],
                selected: {isVideo},
                onSelectionChanged: (selection) => refresh(() => isVideo = selection.first),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final granted = await requestGalleryPermissions(forVideo: isVideo);
                  if (!granted) return;
                  final picker = ImagePicker();
                  final picked = isVideo
                      ? await picker.pickVideo(source: ImageSource.gallery)
                      : await picker.pickImage(source: ImageSource.gallery, imageQuality: 95);
                  if (picked == null) return;
                  final copied = await copyToAppStorage(picked, isVideo ? 'intro_video' : 'intro_image');
                  refresh(() => mediaPath = copied);
                },
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(mediaPath == null ? 'Seleccionar ${isVideo ? 'vídeo' : 'imagen'}' : 'Cambiar contenido'),
              ),
              if (mediaPath != null) Text(p.basename(mediaPath!), style: Theme.of(dialogContext).textTheme.bodySmall),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: introTitle,
                decoration: const InputDecoration(labelText: 'Título de la intro'),
                onChanged: (value) => refresh(() => introTitle = value),
              ),
              if (!isVideo) ...[
                const SizedBox(height: 12),
                Text('Plantilla visual', style: Theme.of(dialogContext).textTheme.titleSmall),
                ClipTemplateCarousel(
                  value: template,
                  onChanged: (value) => refresh(() => template = value),
                  kind: ClipSlideKind.intro,
                  backgroundColor: backgroundColor,
                  accentColor: accentColor,
                  textColor: textColor,
                  backgroundImagePath: mediaPath,
                  logoPath: logoPath,
                  title: introTitle,
                ),
                _IntroColorInput(label: 'Fondo', color: backgroundColor, onChanged: (value) => setColor(value, (color) => backgroundColor = color, refresh)),
                _IntroColorInput(label: 'Acento', color: accentColor, onChanged: (value) => setColor(value, (color) => accentColor = color, refresh)),
                _IntroColorInput(label: 'Texto', color: textColor, onChanged: (value) => setColor(value, (color) => textColor = color, refresh)),
              ],
              Text('Escudo / logo personalizado', style: Theme.of(dialogContext).textTheme.titleSmall),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(children: [
                  TextButton.icon(
                    onPressed: () async {
                      final granted = await requestGalleryPermissions(forVideo: false);
                      if (!granted) return;
                      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 95);
                      if (picked == null) return;
                      final copied = await copyToAppStorage(picked, 'intro_logo');
                      refresh(() => logoPath = copied);
                    },
                    icon: const Icon(Icons.verified_outlined),
                    label: Text(logoPath == null ? 'Logo personalizado' : 'Cambiar logo'),
                  ),
                  if (logoPath != null) IconButton(tooltip: 'Quitar logo', onPressed: () => refresh(() => logoPath = null), icon: const Icon(Icons.close)),
                ]),
              ),

            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton.icon(
            onPressed: mediaPath == null || mediaPath!.trim().isEmpty
                ? null
                : () => Navigator.pop(dialogContext, ClipIntroConfig(
                      mediaPath: mediaPath!,
                      isVideo: isVideo,
                      template: template,
                      backgroundColor: backgroundColor,
                      accentColor: accentColor,
                      textColor: textColor,
                      logoPath: logoPath,
                      title: introTitle.trim().isEmpty ? 'Presentación' : introTitle.trim(),
                    )),
            icon: const Icon(Icons.save_outlined),
            label: const Text('Guardar intro'),
          ),
        ],
      ),
    ),
  );
}

class _IntroColorInput extends StatelessWidget {
  const _IntroColorInput({required this.label, required this.color, required this.onChanged});
  final String label;
  final int color;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final hex = (color & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
    return TextFormField(
      key: ValueKey('intro-color-$label-$hex'),
      initialValue: '#$hex',
      textCapitalization: TextCapitalization.characters,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: DecoratedBox(decoration: BoxDecoration(color: Color(color), shape: BoxShape.circle)),
        ),
        suffixIcon: IconButton(
          tooltip: 'Abrir selector de color',
          icon: const Icon(Icons.palette_outlined),
          onPressed: () async {
            final picked = await showClipColorPickerDialog(
              context,
              initialColor: color,
              title: 'Color de $label',
            );
            if (picked == null) return;
            onChanged('#${(picked.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}');
          },
        ),
      ),
      onChanged: onChanged,
    );
  }
}
