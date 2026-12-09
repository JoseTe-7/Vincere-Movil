import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'clip_export.dart';
import 'clip_drawings.dart';
import 'telestrator_bitmaps.dart';
import 'clip_store.dart';
import 'gallery_save_access.dart';

const _album = 'VincereHandball';
const _channel = MethodChannel('instant_replay/export');

Future<File> _renderOverlay(
  StoredClip clip,
  String fileName, {
  required String title,
  required List<ClipOverlayTag> tags,
  required List<String> introVideoPaths,
  required String notes,
  required bool showTitle,
  required bool showTags,
  required bool includeNotesSlide,
  required bool notesAfterClip,
  required bool includeDrawings,
  required int drawingPauseSeconds,
  required bool includeWatermark,
  required String notesTemplate,
  required int notesBackgroundColor,
  required int notesAccentColor,
  required int notesTextColor,
  required String? notesBackgroundImagePath,
  required String? notesLogoPath,
}) async {
  final source = clip.filePath ?? (throw StateError('Clip ${clip.clipId} has no file'));
  final drawings = includeDrawings ? await ClipDrawingsStore.load(source) : const <Map<String, dynamic>>[];
  // Text layers are rasterised in Dart and sent as `bitmaps` beside `drawings`.
  TelestratorBitmaps bitmaps = TelestratorBitmaps.empty;
  var hasDrawings = drawings.isNotEmpty;
  String output = '';
  try {
    if (includeDrawings) {
      bitmaps = await telestratorBitmapsForClip(source, await ClipDrawingsStore.loadElements(source));
    }
    hasDrawings = drawings.isNotEmpty || !bitmaps.isEmpty;
    if (!includeWatermark && introVideoPaths.isEmpty && !(showTitle || showTags) && !(includeNotesSlide && notes.trim().isNotEmpty) && !hasDrawings) {
      return File(source);
    }
    final dir = await Directory('${(await getTemporaryDirectory()).path}/clip_export').create(recursive: true);
    final safeName = p.basename(fileName);
    output = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    final arguments = <String, Object?>{
      'input': source,
      'output': output,
      'title': title,
      'tags': [for (final tag in tags) tag.toJson()],
      'introVideos': introVideoPaths,
      'notes': includeNotesSlide ? notes : '',
      'notesAfterClip': notesAfterClip,
      'showTitle': showTitle,
      'showTags': showTags,
      'drawings': drawings,
      'drawingPauseSeconds': drawingPauseSeconds.clamp(1, 5),
      'includeWatermark': includeWatermark,
      'notesTemplate': notesTemplate,
      'notesBackgroundColor': notesBackgroundColor,
      'notesAccentColor': notesAccentColor,
      'notesTextColor': notesTextColor,
      'notesBackgroundImagePath': notesBackgroundImagePath,
      'notesLogoPath': notesLogoPath,
    };
    bitmaps.addTo(arguments);
    await _channel.invokeMethod<void>('overlay', arguments);
    final rendered = File(output);
    if (await rendered.exists() && await rendered.length() > 0) return rendered;
    throw FileSystemException('El renderizador no ha generado el vídeo exportado.', output);
  } catch (error, stackTrace) {
    debugPrint('VincereHandball: error al renderizar las herramientas del clip: $error\n$stackTrace');
    // An explicitly selected intro must never be silently omitted from an export.
    if (includeWatermark || introVideoPaths.isNotEmpty || showTitle || showTags || (includeNotesSlide && notes.trim().isNotEmpty) || hasDrawings) rethrow;
    // Never make an existing recording unavailable because the optional overlay renderer failed.
  } finally {
    await bitmaps.dispose();
  }
  // Safe fallback: export the original recording unchanged instead of failing or losing it.
  return File(source);
}

Future<ClipExportResult> saveToGallery(
  StoredClip clip,
  String fileName, {
  required String title,
  List<ClipOverlayTag> tags = const [],
  List<String> introVideoPaths = const [],
  String notes = '',
  bool showTitle = true,
  bool showTags = true,
  bool includeNotesSlide = false,
  bool notesAfterClip = false,
  bool includeDrawings = false,
  int drawingPauseSeconds = 3,
  bool includeWatermark = true,
  String notesTemplate = 'tactical_board',
  int notesBackgroundColor = 0xFF071426,
  int notesAccentColor = 0xFF25C3E8,
  int notesTextColor = 0xFFEAF2FA,
  String? notesBackgroundImagePath,
  String? notesLogoPath,
}) async {
  File? rendered;
  File? namedFile;
  try {
    // Android 8.1–10 need WRITE_EXTERNAL_STORAGE; Android 11+ saves without any permission.
    if (!await ensureGalleryWriteAccess()) return ClipExportResult.denied;
    rendered = await _renderOverlay(clip, fileName, title: title, tags: tags, introVideoPaths: introVideoPaths, notes: notes, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);
    final exportDir = await Directory('${(await getTemporaryDirectory()).path}/clip_export/${DateTime.now().microsecondsSinceEpoch}').create(recursive: true);
    namedFile = await rendered.copy(p.join(exportDir.path, p.basename(fileName)));
    await Gal.putVideo(namedFile.path, album: _album);
    return ClipExportResult.done;
  } on GalException catch (e) {
    return switch (e.type) {
      GalExceptionType.accessDenied => ClipExportResult.denied,
      GalExceptionType.notEnoughSpace => ClipExportResult.noSpace,
      _ => ClipExportResult.failed,
    };
  } catch (error, stackTrace) {
    debugPrint('VincereHandball: error al guardar el clip en la galería: $error\n$stackTrace');
    return ClipExportResult.failed;
  } finally {
    if (namedFile != null && await namedFile.exists()) {
      final parent = namedFile.parent;
      await namedFile.delete();
      if (await parent.exists()) await parent.delete();
    }
    if (rendered != null && rendered.path != clip.filePath && await rendered.exists()) {
      await rendered.delete();
    }
  }
}

Future<ClipExportResult> share(
  StoredClip clip,
  String fileName, {
  required String title,
  List<ClipOverlayTag> tags = const [],
  List<String> introVideoPaths = const [],
  String notes = '',
  bool showTitle = true,
  bool showTags = true,
  bool includeNotesSlide = false,
  bool notesAfterClip = false,
  bool includeDrawings = false,
  int drawingPauseSeconds = 3,
  bool includeWatermark = true,
  String notesTemplate = 'tactical_board',
  int notesBackgroundColor = 0xFF071426,
  int notesAccentColor = 0xFF25C3E8,
  int notesTextColor = 0xFFEAF2FA,
  String? notesBackgroundImagePath,
  String? notesLogoPath,
}) async {
  File? rendered;
  try {
    rendered = await _renderOverlay(clip, fileName, title: title, tags: tags, introVideoPaths: introVideoPaths, notes: notes, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(rendered.path, mimeType: 'video/mp4')],
      fileNameOverrides: [fileName],
    ));
    return ClipExportResult.done;
  } catch (error, stackTrace) {
    debugPrint('VincereHandball: error al compartir el clip: $error\n$stackTrace');
    return ClipExportResult.failed;
  } finally {
    if (rendered != null && rendered.path != clip.filePath && await rendered.exists()) {
      await rendered.delete();
    }
  }
}
