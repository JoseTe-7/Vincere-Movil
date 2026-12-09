import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

/// On-disk cache of the small thumbnails of the public library, in the system temp directory.
///
/// Self-cleaning: after [prune] the folder never holds more than [maxBytes], dropping the least
/// recently used files first (reading a file touches its `lastModified`). It is derived data: the
/// OS may delete it at any time and it is downloaded again on demand.
class ClubThumbnailCache {
  ClubThumbnailCache({required Future<Directory> Function() tempRoot, this.maxBytes = defaultMaxBytes})
      : _tempRoot = tempRoot;

  static const defaultMaxBytes = 50 * 1024 * 1024;
  static const folderName = 'club_thumbs';

  /// Folder where an old version cached whole videos to play them; nothing writes there any more.
  static const legacyVideoFolder = 'club_public';

  final Future<Directory> Function() _tempRoot;
  final int maxBytes;

  final _inFlight = <String, Future<File?>>{};

  /// `.part` paths being written right now: [prune] must not delete them.
  final _writing = <String>{};

  Future<Directory> _dir() async => Directory(p.join((await _tempRoot()).path, folderName));

  static String _fileName(String key) => '${key.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.jpg';

  /// The cached file for [key] (marked as recently used), else the bytes [fetch] returns, stored.
  /// Null when there is nothing to show or the fetch failed (the caller shows a placeholder).
  /// Concurrent requests for the same key share one fetch.
  Future<File?> get(String key, Future<List<int>?> Function() fetch) =>
      _inFlight[key] ??= _get(key, fetch).whenComplete(() {
        _inFlight.remove(key);
      });

  Future<File?> _get(String key, Future<List<int>?> Function() fetch) async {
    try {
      final dir = await _dir();
      final file = File(p.join(dir.path, _fileName(key)));
      if (await file.exists() && await file.length() > 0) {
        await file.setLastModified(DateTime.now());
        return file;
      }
      final bytes = await fetch();
      if (bytes == null || bytes.isEmpty || bytes.length > maxBytes) return null;
      await dir.create(recursive: true);
      final part = File('${file.path}.part');
      _writing.add(part.path);
      try {
        await part.writeAsBytes(bytes, flush: true);
        await part.rename(file.path);
      } finally {
        _writing.remove(part.path);
      }
      await prune();
      return file;
    } catch (_) {
      return null;
    }
  }

  /// Total size of the cached thumbnails.
  Future<int> sizeBytes() async {
    final dir = await _dir();
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final e in dir.list()) {
      if (e is File) total += await e.length();
    }
    return total;
  }

  /// Deletes least recently used files until the folder fits in [maxBytes] (leftover `.part`
  /// files of an interrupted write go first). Best effort: never throws.
  Future<void> prune() async {
    try {
      final dir = await _dir();
      if (!await dir.exists()) return;
      final busy = {for (final k in _inFlight.keys) _fileName(k)};
      final files = <({File file, int size, DateTime used})>[];
      var total = 0;
      await for (final e in dir.list()) {
        if (e is! File) continue;
        if (e.path.endsWith('.part')) {
          // Leftover of an interrupted write only: never one another call is writing right now.
          if (!_writing.contains(e.path)) await e.delete();
          continue;
        }
        final stat = await e.stat();
        total += stat.size;
        // A file whose key is being fetched/served right now counts but is never evicted.
        if (busy.contains(p.basename(e.path))) continue;
        files.add((file: e, size: stat.size, used: stat.modified));
      }
      if (total <= maxBytes) return;
      files.sort((a, b) => a.used.compareTo(b.used));
      for (final f in files) {
        if (total <= maxBytes) break;
        await f.file.delete();
        total -= f.size;
      }
    } catch (_) {}
  }

  /// Removes what older versions left behind: whole videos downloaded to play them.
  Future<void> deleteLegacyVideoCache() async {
    try {
      final legacy = Directory(p.join((await _tempRoot()).path, legacyVideoFolder));
      if (await legacy.exists()) await legacy.delete(recursive: true);
    } catch (_) {}
  }

  /// Start-up and post-refresh housekeeping.
  Future<void> housekeeping() async {
    await deleteLegacyVideoCache();
    await prune();
  }

  Future<void> clear() async {
    try {
      final dir = await _dir();
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}
