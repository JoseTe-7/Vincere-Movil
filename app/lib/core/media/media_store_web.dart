import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'backend_media_store.dart';
import 'media_store.dart';

/// One store per page, so object URLs are shared by every screen.
final _store = BackendMediaStore(_OpfsBackend());

MediaStore createMediaStore() => _store;

extension _DirectoryKeys on web.FileSystemDirectoryHandle {
  external _AsyncIterator keys();
}

extension type _AsyncIterator._(JSObject _) implements JSObject {
  external JSPromise<_IteratorResult> next();
}

extension type _IteratorResult._(JSObject _) implements JSObject {
  external bool get done;
  external JSString? get value;
}

/// The browser's Origin Private File System (Chrome/Edge; needs a secure context).
class _OpfsBackend implements MediaBlobBackend {
  static const _chunk = 1 << 20;

  Future<web.FileSystemDirectoryHandle> _root() async {
    final navigator = web.window.navigator as JSObject;
    if (!web.window.isSecureContext || !navigator.has('storage')) {
      throw UnsupportedError('Browser media storage needs HTTPS');
    }
    return web.window.navigator.storage.getDirectory().toDart;
  }

  /// The directory [path] (`a/b`), or null when missing and not [create].
  Future<web.FileSystemDirectoryHandle?> _dir(String path, {bool create = false}) async {
    var dir = await _root();
    for (final segment in path.split('/').where((s) => s.isNotEmpty)) {
      try {
        dir = await dir.getDirectoryHandle(segment, web.FileSystemGetDirectoryOptions(create: create)).toDart;
      } catch (_) {
        if (create) rethrow;
        return null;
      }
    }
    return dir;
  }

  (String, String) _split(String key) {
    final slash = key.lastIndexOf('/');
    return slash < 0 ? ('', key) : (key.substring(0, slash), key.substring(slash + 1));
  }

  Future<web.File?> _file(String key) async {
    final (path, name) = _split(key);
    final dir = await _dir(path);
    if (dir == null) return null;
    try {
      final handle = await dir.getFileHandle(name).toDart;
      return await handle.getFile().toDart;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int?> size(String key) async => (await _file(key))?.size;

  @override
  Future<void> write(String key, Stream<List<int>> bytes) async {
    final (path, name) = _split(key);
    final existed = await _file(key) != null;
    final dir = (await _dir(path, create: true))!;
    try {
      final handle = await dir.getFileHandle(name, web.FileSystemGetFileOptions(create: true)).toDart;
      // The browser writes to a swap file and only publishes it on close.
      final writable = await handle.createWritable().toDart;
      try {
        await for (final chunk in bytes) {
          final data = chunk is Uint8List ? chunk : Uint8List.fromList(chunk);
          await writable.write(data.toJS).toDart;
        }
        await writable.close().toDart;
      } catch (_) {
        try {
          await writable.abort().toDart;
        } catch (_) {}
        rethrow;
      }
    } catch (e) {
      if (!existed) await remove(key);
      if ('$e'.contains('QuotaExceeded')) throw const MediaQuotaExceededException();
      rethrow;
    }
  }

  @override
  Stream<List<int>> read(String key) async* {
    final file = await _file(key) ?? (throw StateError('No media at $key'));
    for (var at = 0; at < file.size; at += _chunk) {
      final slice = file.slice(at, math.min(at + _chunk, file.size));
      yield (await slice.arrayBuffer().toDart).toDart.asUint8List();
    }
  }

  @override
  Future<List<String>> list(String dirKey) async {
    final dir = await _dir(dirKey);
    if (dir == null) return const [];
    final names = <String>[];
    final iterator = dir.keys();
    while (true) {
      final next = await iterator.next().toDart;
      if (next.done) return names;
      if (next.value case final name?) names.add(name.toDart);
    }
  }

  @override
  Future<void> remove(String key) async {
    final (path, name) = _split(key);
    final dir = await _dir(path);
    if (dir == null) return;
    try {
      await dir.removeEntry(name).toDart;
    } catch (_) {
      // Already gone.
    }
  }

  @override
  Future<String> createUrl(String key) async {
    final file = await _file(key) ?? (throw StateError('No media at $key'));
    // A File from OPFS is disk backed: the URL does not load the video into memory.
    return web.URL.createObjectURL(file);
  }

  @override
  void revokeUrl(String url) => web.URL.revokeObjectURL(url);

  @override
  Future<({int usage, int quota})?> estimate() async {
    try {
      final estimate = await web.window.navigator.storage.estimate().toDart;
      return (usage: estimate.usage, quota: estimate.quota);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> persist() async {
    try {
      final storage = web.window.navigator.storage;
      if ((await storage.persisted().toDart).toDart) return true;
      return (await storage.persist().toDart).toDart;
    } catch (_) {
      return false;
    }
  }
}
