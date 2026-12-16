import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import 'clip_batch_export.dart';
import 'clip_drawings.dart';
import 'telestrator_bitmaps.dart';
import 'clip_export.dart';
import 'gallery_save_access.dart';

const _channel = MethodChannel('instant_replay/export');
const _album = 'VincereHandball';

Future<Directory> _workDir() async {
  final base = Directory('${(await getTemporaryDirectory()).path}/batch_export');
  // A UUID prevents two rapid exports from ever sharing or deleting the same temp folder.
  final dir = Directory('${base.path}/${Uuid().v4()}');
  return dir.create(recursive: true);
}

String _safeOutputName(String value, String extension) {
  final raw = value.split(RegExp(r'[/\\]')).last.trim();
  final cleaned = raw.replaceAll(RegExp(r'[<>:"|?*]'), '_');
  final stem = cleaned.isEmpty ? 'exportacion' : cleaned;
  return stem.toLowerCase().endsWith(extension) ? stem : '$stem$extension';
}

Future<void> _deleteWorkDir(Directory? dir) async {
  if (dir == null) return;
  try {
    if (await dir.exists()) await dir.delete(recursive: true);
  } catch (error) {
    debugPrint('VincereHandball: no se pudo limpiar la carpeta temporal ${dir.path}: $error');
  }
}

Future<List<BatchClip>> _renderAll(List<BatchClip> clips, Directory dir, {Map<String, List<String>> introPathsByClip = const {}, Map<String, List<Map<String, Object?>>> introSlidesByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false, bool includeDrawings = false, int drawingPauseSeconds = 3, bool includeWatermark = true, String notesTemplate = 'tactical_board', int notesBackgroundColor = 0xFF071426, int notesAccentColor = 0xFF25C3E8, int notesTextColor = 0xFFEAF2FA, String? notesBackgroundImagePath, String? notesLogoPath}) async {
  final rendered = <BatchClip>[];
  for (var i = 0; i < clips.length; i++) {
    final clip = clips[i];
    final output = '${dir.path}/overlay_$i.mp4';
    var exportPath = clip.path;
    final intros = applyTools ? (introPathsByClip[clip.path] ?? const <String>[]) : const <String>[];
    final introSlides = applyTools ? (introSlidesByClip[clip.path] ?? const <Map<String, Object?>>[]) : const <Map<String, Object?>>[];
    final hasNotes = applyTools && includeNotesSlide && clip.notes.trim().isNotEmpty;
    final drawings = applyTools && includeDrawings ? await ClipDrawingsStore.load(clip.path) : const <Map<String, dynamic>>[];
    // Text layers are rasterised in Dart and sent as `bitmaps` beside `drawings`.
    final bitmaps = applyTools && includeDrawings
        ? await telestratorBitmapsForClip(clip.path, await ClipDrawingsStore.loadElements(clip.path))
        : TelestratorBitmaps.empty;
    final renderTools = applyTools && (intros.isNotEmpty || introSlides.isNotEmpty || showTags || hasNotes || drawings.isNotEmpty || !bitmaps.isEmpty);
    final renderTitle = showTitle && clip.title.trim().isNotEmpty;
    if (!includeWatermark && !renderTools && !renderTitle) {
      await bitmaps.dispose();
      rendered.add(clip);
      continue;
    }
    try {
      final arguments = <String, Object?>{
        'input': clip.path,
        'output': output,
        'title': renderTitle ? clip.title : '',
        'tags': applyTools ? [for (final tag in clip.tags) tag.toJson()] : const [],
        'introVideos': intros,
        'introSlides': introSlides,
        'notes': hasNotes ? clip.notes : '',
        'notesAfterClip': notesAfterClip,
        'showTitle': renderTitle,
        'showTags': applyTools && showTags,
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
      final file = File(output);
      if (await file.exists() && await file.length() > 0) {
        exportPath = output;
      } else {
        throw FileSystemException('No se ha generado el clip renderizado.', output);
      }
    } catch (_) {
      if (includeWatermark || renderTools || renderTitle) rethrow;
      // Keep the original recording in the batch if optional overlay rendering fails.
    } finally {
      await bitmaps.dispose();
    }
    rendered.add((path: exportPath, name: clip.name, title: clip.title, tags: clip.tags, notes: clip.notes));
  }
  return rendered;
}


/// Creates the same concatenated, label-overlaid video as [joined], but leaves it in the temp
/// directory so another destination (for example Google Drive) can upload it.
Future<String> joinedFile(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, Map<String, List<Map<String, Object?>>> introSlidesByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false, bool includeDrawings = false, int drawingPauseSeconds = 3, bool includeWatermark = true, String notesTemplate = 'tactical_board', int notesBackgroundColor = 0xFF071426, int notesAccentColor = 0xFF25C3E8, int notesTextColor = 0xFFEAF2FA, String? notesBackgroundImagePath, String? notesLogoPath}) async {
  if (clips.isEmpty) throw ArgumentError('No hay clips para unificar.');
  final dir = await _workDir();
  try {
    final rendered = await _renderAll(clips, dir, introPathsByClip: introPathsByClip, introSlidesByClip: introSlidesByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);
    final out = '${dir.path}/${_safeOutputName(fileName, '.mp4')}';
    if (rendered.length == 1) {
      // A single already-rendered clip is the final MP4. Running it through Media3 concat
      // again needlessly decodes/re-encodes the whole file and doubles peak memory on phones.
      await File(rendered.single.path).copy(out);
    } else {
      await _channel.invokeMethod<void>('concat', {
        'inputs': [for (final c in rendered) c.path],
        'output': out,
      });
    }
    final file = File(out);
    if (!await file.exists() || await file.length() == 0) {
      throw FileSystemException('No se ha generado el vídeo unificado.', out);
    }
    return out;
  } catch (_) {
    await _deleteWorkDir(dir);
    rethrow;
  }
}

Future<ClipExportResult> joined(List<BatchClip> clips, String fileName, {required bool share, Map<String, List<String>> introPathsByClip = const {}, Map<String, List<Map<String, Object?>>> introSlidesByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false, bool includeDrawings = false, int drawingPauseSeconds = 3, bool includeWatermark = true, String notesTemplate = 'tactical_board', int notesBackgroundColor = 0xFF071426, int notesAccentColor = 0xFF25C3E8, int notesTextColor = 0xFFEAF2FA, String? notesBackgroundImagePath, String? notesLogoPath}) async {
  Directory? dir;
  try {
    if (clips.isEmpty) return ClipExportResult.failed;
    dir = await _workDir();
    final rendered = await _renderAll(clips, dir, introPathsByClip: introPathsByClip, introSlidesByClip: introSlidesByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);
    final out = '${dir.path}/${_safeOutputName(fileName, '.mp4')}';
    if (rendered.length == 1) {
      // Preserve the first renderer's output bit-for-bit; the second Transformer pass is
      // needed only when multiple clips actually have to be joined.
      await File(rendered.single.path).copy(out);
    } else {
      await _channel.invokeMethod<void>('concat', {
        'inputs': [for (final c in rendered) c.path],
        'output': out,
      });
    }
    final resultFile = File(out);
    if (!await resultFile.exists() || await resultFile.length() == 0) {
      throw FileSystemException('La exportación unificada no ha generado un MP4 válido.', out);
    }
    if (share) {
      await SharePlus.instance.share(ShareParams(files: [XFile(out, mimeType: 'video/mp4')]));
      return ClipExportResult.done;
    }
    if (!await ensureGalleryWriteAccess()) return ClipExportResult.denied;
    await Gal.putVideo(out, album: _album);
    return ClipExportResult.done;
  } on GalException catch (e) {
    debugPrint('VincereHandball: Gal no pudo guardar el vídeo unificado: $e');
    return switch (e.type) {
      GalExceptionType.accessDenied => ClipExportResult.denied,
      GalExceptionType.notEnoughSpace => ClipExportResult.noSpace,
      _ => ClipExportResult.failed,
    };
  } catch (error, stackTrace) {
    debugPrint('VincereHandball: error al exportar clips unificados: $error\n$stackTrace');
    return ClipExportResult.failed;
  } finally {
    await _deleteWorkDir(dir);
  }
}

Future<String> zipFile(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, Map<String, List<Map<String, Object?>>> introSlidesByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false, bool includeDrawings = false, int drawingPauseSeconds = 3, bool includeWatermark = true, String notesTemplate = 'tactical_board', int notesBackgroundColor = 0xFF071426, int notesAccentColor = 0xFF25C3E8, int notesTextColor = 0xFFEAF2FA, String? notesBackgroundImagePath, String? notesLogoPath}) async {
  if (clips.isEmpty) throw ArgumentError('No hay clips para empaquetar.');
  final dir = await _workDir();
  try {
    final rendered = await _renderAll(clips, dir, introPathsByClip: introPathsByClip, introSlidesByClip: introSlidesByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);
    final out = '${dir.path}/${_safeOutputName(fileName, '.zip')}';
    final encoder = ZipFileEncoder()..create(out, level: ZipFileEncoder.store);
    final used = <String>{};
    var closed = false;
    try {
      for (final clip in rendered) {
        final source = File(clip.path);
        if (!await source.exists() || await source.length() <= 0) {
          throw FileSystemException('No se encuentra el clip que se va a incluir en el ZIP.', clip.path);
        }
        final entryName = clip.name.split(RegExp(r'[/\\]')).last;
        await encoder.addFile(source, _unique(entryName, used), ZipFileEncoder.store);
      }
      await encoder.close();
      closed = true;
    } finally {
      if (!closed) { try { await encoder.close(); } catch (_) {} }
    }
    final archiveFile = File(out);
    if (!await archiveFile.exists() || await archiveFile.length() <= 0) {
      throw FileSystemException('No se ha generado un archivo ZIP válido.', out);
    }
    return out;
  } catch (_) {
    await _deleteWorkDir(dir);
    rethrow;
  }
}

Future<ClipExportResult> zip(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, Map<String, List<Map<String, Object?>>> introSlidesByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false, bool includeDrawings = false, int drawingPauseSeconds = 3, bool includeWatermark = true, String notesTemplate = 'tactical_board', int notesBackgroundColor = 0xFF071426, int notesAccentColor = 0xFF25C3E8, int notesTextColor = 0xFFEAF2FA, String? notesBackgroundImagePath, String? notesLogoPath}) async {
  Directory? dir;
  try {
    if (clips.isEmpty) return ClipExportResult.failed;
    dir = await _workDir();
    final rendered = await _renderAll(clips, dir, introPathsByClip: introPathsByClip, introSlidesByClip: introSlidesByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);
    final out = '${dir.path}/${_safeOutputName(fileName, '.zip')}';
    final encoder = ZipFileEncoder()..create(out, level: ZipFileEncoder.store);
    final used = <String>{};
    var encoderClosed = false;
    try {
      for (final c in rendered) {
        final source = File(c.path);
        if (!await source.exists() || await source.length() <= 0) {
          throw FileSystemException('No se encuentra el clip que se va a incluir en el ZIP.', c.path);
        }
        final entryName = c.name.split(RegExp(r'[/\\]')).last;
        await encoder.addFile(source, _unique(entryName, used), ZipFileEncoder.store);
      }
      await encoder.close();
      encoderClosed = true;
    } finally {
      if (!encoderClosed) {
        try { await encoder.close(); } catch (_) {}
      }
    }
    final zipFile = File(out);
    if (!await zipFile.exists() || await zipFile.length() <= 0) {
      throw FileSystemException('No se ha generado un archivo ZIP válido.', out);
    }
    await SharePlus.instance.share(ShareParams(files: [XFile(out, mimeType: 'application/zip')]));
    return ClipExportResult.done;
  } catch (error, stackTrace) {
    debugPrint('VincereHandball: error al crear o compartir el ZIP de clips: $error\n$stackTrace');
    return ClipExportResult.failed;
  } finally {
    await _deleteWorkDir(dir);
  }
}
String _unique(String name, Set<String> used) {
  final dot = name.lastIndexOf('.');
  final (base, ext) = dot > 0 ? (name.substring(0, dot), name.substring(dot)) : (name, '');
  var candidate = name;
  for (var i = 2; !used.add(candidate); i++) {
    candidate = '$base ($i)$ext';
  }
  return candidate;
}
