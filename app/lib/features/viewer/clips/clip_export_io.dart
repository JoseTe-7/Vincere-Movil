import 'dart:io';

import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'clip_export.dart';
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
}) async {
  final source = clip.filePath ?? (throw StateError('Clip ${clip.clipId} has no file'));
  if (introVideoPaths.isEmpty && !(showTitle || showTags) && !(includeNotesSlide && notes.trim().isNotEmpty)) {
    return File(source);
  }
  final dir = await Directory('${(await getTemporaryDirectory()).path}/clip_export').create(recursive: true);
  final safeName = p.basename(fileName);
  final output = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
  try {
    await _channel.invokeMethod<void>('overlay', {
      'input': source,
      'output': output,
      'title': title,
      'tags': [for (final tag in tags) tag.toJson()],
      'introVideos': introVideoPaths,
      'notes': includeNotesSlide ? notes : '',
      'notesAfterClip': notesAfterClip,
      'showTitle': showTitle,
      'showTags': showTags,
    });
    final rendered = File(output);
    if (await rendered.exists() && await rendered.length() > 0) return rendered;
    throw FileSystemException('El renderizador no ha generado el vídeo exportado.', output);
  } catch (_) {
    // An explicitly selected intro must never be silently omitted from an export.
    if (introVideoPaths.isNotEmpty || showTitle || showTags || (includeNotesSlide && notes.trim().isNotEmpty)) rethrow;
    // Never make an existing recording unavailable because the optional overlay renderer failed.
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
}) async {
  File? rendered;
  File? namedFile;
  try {
    // Android 8.1–10 need WRITE_EXTERNAL_STORAGE; Android 11+ saves without any permission.
    if (!await ensureGalleryWriteAccess()) return ClipExportResult.denied;
    rendered = await _renderOverlay(clip, fileName, title: title, tags: tags, introVideoPaths: introVideoPaths, notes: notes, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);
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
  } catch (_) {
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
}) async {
  File? rendered;
  try {
    rendered = await _renderOverlay(clip, fileName, title: title, tags: tags, introVideoPaths: introVideoPaths, notes: notes, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(rendered.path, mimeType: 'video/mp4')],
      fileNameOverrides: [fileName],
    ));
    return ClipExportResult.done;
  } catch (_) {
    return ClipExportResult.failed;
  } finally {
    if (rendered != null && rendered.path != clip.filePath && await rendered.exists()) {
      await rendered.delete();
    }
  }
}
