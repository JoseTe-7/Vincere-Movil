import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'clip_batch_export.dart';
import 'clip_export.dart';
import 'gallery_save_access.dart';

const _channel = MethodChannel('instant_replay/export');
const _album = 'VincereHandball';

Future<Directory> _workDir() async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/batch_export');
  if (await dir.exists()) await dir.delete(recursive: true);
  return dir.create(recursive: true);
}

Future<List<BatchClip>> _renderAll(List<BatchClip> clips, Directory dir, {Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) async {
  final rendered = <BatchClip>[];
  for (var i = 0; i < clips.length; i++) {
    final clip = clips[i];
    final output = '${dir.path}/overlay_$i.mp4';
    var exportPath = clip.path;
    if (!applyTools) {
      rendered.add(clip);
      continue;
    }
    final intros = introPathsByClip[clip.path] ?? const <String>[];
    final hasNotes = includeNotesSlide && clip.notes.trim().isNotEmpty;
    try {
      await _channel.invokeMethod<void>('overlay', {
        'input': clip.path,
        'output': output,
        'title': clip.title,
        'tags': [for (final tag in clip.tags) tag.toJson()],
        'introVideos': intros,
        'notes': hasNotes ? clip.notes : '',
        'notesAfterClip': notesAfterClip,
        'showTitle': showTitle,
        'showTags': showTags,
      });
      final file = File(output);
      if (await file.exists() && await file.length() > 0) {
        exportPath = output;
      } else {
        throw FileSystemException('No se ha generado el clip renderizado.', output);
      }
    } catch (_) {
      if (intros.isNotEmpty || hasNotes || showTitle || showTags) rethrow;
      // Keep the original recording in the batch if optional overlay rendering fails.
    }
    rendered.add((path: exportPath, name: clip.name, title: clip.title, tags: clip.tags, notes: clip.notes));
  }
  return rendered;
}


/// Creates the same concatenated, label-overlaid video as [joined], but leaves it in the temp
/// directory so another destination (for example Google Drive) can upload it.
Future<String> joinedFile(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) async {
  if (clips.isEmpty) throw ArgumentError('No hay clips para unificar.');
  final dir = await _workDir();
  final rendered = await _renderAll(clips, dir, introPathsByClip: introPathsByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);
  final out = '${dir.path}/$fileName';
  await _channel.invokeMethod<void>('concat', {
    'inputs': [for (final c in rendered) c.path],
    'output': out,
  });
  final file = File(out);
  if (!await file.exists() || await file.length() == 0) {
    throw FileSystemException('No se ha generado el vídeo unificado.', out);
  }
  return out;
}

Future<ClipExportResult> joined(List<BatchClip> clips, String fileName, {required bool share, Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) async {
  try {
    if (clips.isEmpty) return ClipExportResult.failed;
    final dir = await _workDir();
    final rendered = await _renderAll(clips, dir, introPathsByClip: introPathsByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);
    final out = '${dir.path}/$fileName';
    await _channel.invokeMethod<void>('concat', {
      'inputs': [for (final c in rendered) c.path],
      'output': out,
    });
    if (share) {
      await SharePlus.instance.share(ShareParams(files: [XFile(out, mimeType: 'video/mp4')]));
      return ClipExportResult.done;
    }
    if (!await ensureGalleryWriteAccess()) return ClipExportResult.denied;
    await Gal.putVideo(out, album: _album);
    return ClipExportResult.done;
  } on GalException catch (e) {
    return switch (e.type) {
      GalExceptionType.accessDenied => ClipExportResult.denied,
      GalExceptionType.notEnoughSpace => ClipExportResult.noSpace,
      _ => ClipExportResult.failed,
    };
  } catch (_) {
    return ClipExportResult.failed;
  }
}

Future<ClipExportResult> zip(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) async {
  try {
    if (clips.isEmpty) return ClipExportResult.failed;
    final dir = await _workDir();
    final rendered = await _renderAll(clips, dir, introPathsByClip: introPathsByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);
    final out = '${dir.path}/$fileName';
    final encoder = ZipFileEncoder()..create(out, level: ZipFileEncoder.store);
    final used = <String>{};
    for (final c in rendered) {
      await encoder.addFile(File(c.path), _unique(c.name, used), ZipFileEncoder.store);
    }
    await encoder.close();
    await SharePlus.instance.share(ShareParams(files: [XFile(out, mimeType: 'application/zip')]));
    return ClipExportResult.done;
  } catch (_) {
    return ClipExportResult.failed;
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
