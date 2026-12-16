import 'library_files_io.dart' if (dart.library.js_interop) 'library_files_web.dart' as platform;

/// Removes clip files the library no longer lists. Missing files are fine.
///
/// Empty paths (clips that only exist in the cloud) are skipped.
Future<void> deleteClipFiles(Iterable<String> paths) =>
    platform.deleteClipFiles([for (final p in paths) if (p.isNotEmpty) p]);

/// Removes the leftovers of the removed voice quick notes (`<root>/notes/`). Never throws.
Future<void> deleteLegacyNotesDir(String root) => platform.deleteLegacyNotesDir(root);
