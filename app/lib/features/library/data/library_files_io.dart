import 'dart:io';

/// Stages video and thumbnail files by renaming them before their database rows are removed.
/// A failed rename rolls earlier moves back, preserving the visible clips and their metadata.
Future<void> deleteClipFiles(Iterable<String> paths) async {
  final clipPaths = paths.toList(growable: false);
  final staged = <(File original, File pending)>[];
  try {
    for (final path in clipPaths) {
      for (final sourcePath in [
        path,
        '$path.drawings.json',
        '$path.drawings.json.tmp',
        '$path.drawings.json.bak',
        '$path.analysis.json',
        '$path.analysis.json.tmp',
        '$path.analysis.json.bak',
        '$path.thumb.jpg',
        '$path.thumb.jpg.part',
      ]) {
        final source = File(sourcePath);
        final pending = File('$sourcePath.vh-delete-pending');
        if (await pending.exists()) {
          if (!await source.exists()) {
            // Recover cleanup left halfway through by a process interruption.
            staged.add((source, pending));
            continue;
          }
          await pending.delete();
        }
        if (!await source.exists()) continue;
        await source.rename(pending.path);
        staged.add((source, pending));
      }
    }
  } catch (_) {
    // Restore all already-staged files if any remaining file could not be staged.
    for (final (original, pending) in staged.reversed) {
      try {
        if (await pending.exists()) await pending.rename(original.path);
      } on FileSystemException {
        // Keep the pending file rather than destroying the only remaining copy.
      }
    }
    rethrow;
  }

  // The live paths are now clear and the database can safely drop its rows. Cleanup failures
  // leave only hidden pending files, never a database entry pointing at a half-deleted video.
  for (final (_, pending) in staged) {
    try {
      if (await pending.exists()) await pending.delete();
    } on FileSystemException {
      // Best effort: the media has already been detached from its library path.
    }
  }

  // Remove empty session directories, but never fail a clip deletion for directory cleanup.
  for (final path in clipPaths) {
    try {
      final dir = File(path).parent;
      if (await dir.exists() && await dir.list().isEmpty) await dir.delete();
    } on FileSystemException {
      // Another clip may still be using the directory.
    }
  }
}

/// Best effort: removes `<library root>/notes/`, where the removed voice quick notes were kept.
Future<void> deleteLegacyNotesDir(String root) async {
  try {
    final dir = Directory('$root/notes');
    if (await dir.exists()) await dir.delete(recursive: true);
  } catch (_) {
    // Strays are harmless; nothing reads this folder any more.
  }
}
