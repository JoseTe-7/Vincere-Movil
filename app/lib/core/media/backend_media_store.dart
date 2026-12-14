import 'dart:convert';

import 'media_store.dart';

/// The file primitives [BackendMediaStore] needs. Keys are relative, `/`-separated paths.
abstract interface class MediaBlobBackend {
  /// Size in bytes, or null when there is no such file.
  Future<int?> size(String key);

  /// Replaces the file atomically: when [bytes] fails nothing changes.
  Future<void> write(String key, Stream<List<int>> bytes);

  Stream<List<int>> read(String key);

  /// File names (not paths) directly inside [dirKey]; empty when it does not exist.
  Future<List<String>> list(String dirKey);

  /// Removes one file. A missing file is fine.
  Future<void> remove(String key);

  Future<String> createUrl(String key);
  void revokeUrl(String url);

  Future<({int usage, int quota})?> estimate();
  Future<bool> persist();
}

/// [MediaStore] over a [MediaBlobBackend] with refs `opfs:<key>`. Pure Dart, so it runs in tests.
class BackendMediaStore implements MediaStore, MediaStorageInfo {
  BackendMediaStore(this.backend);

  static const prefix = 'opfs:';

  final MediaBlobBackend backend;

  /// One URL per key, reused until the file changes or goes away.
  final _urls = <String, Future<String>>{};

  /// The key behind [ref], or null when [ref] is not one of this store's (a native path, or the
  /// empty path of a clip whose file is on another device).
  static String? keyOf(String ref) {
    if (!ref.startsWith(prefix)) return null;
    final key = ref.substring(prefix.length);
    return isValidKey(key) ? key : null;
  }

  static bool isValidKey(String key) =>
      !key.contains(r'\') && key.split('/').every((s) => s.isNotEmpty && s != '.' && s != '..');

  static String _require(String ref) => keyOf(ref) ?? (throw ArgumentError.value(ref, 'ref', 'Not a stored media ref'));

  @override
  Future<bool> exists(String ref) async {
    final key = keyOf(ref);
    return key != null && await backend.size(key) != null;
  }

  @override
  Future<int> length(String ref) async =>
      await backend.size(_require(ref)) ?? (throw StateError('No media at $ref'));

  @override
  Future<String> write(String key, Stream<List<int>> bytes) async {
    if (!isValidKey(key)) throw ArgumentError.value(key, 'key');
    await backend.write(key, bytes);
    _forget(key);
    return '$prefix$key';
  }

  @override
  Stream<List<int>> read(String ref) => backend.read(_require(ref));

  @override
  Future<String> playableUri(String ref) async {
    final key = _require(ref);
    if (await backend.size(key) == null) throw StateError('No media at $ref');
    return _urls[key] ??= backend.createUrl(key);
  }

  @override
  Future<void> delete(String ref) async {
    final key = keyOf(ref);
    if (key == null) return;
    final slash = key.lastIndexOf('/');
    final dir = slash < 0 ? '' : key.substring(0, slash);
    final name = key.substring(slash + 1);
    for (final other in await backend.list(dir)) {
      if (other != name && !other.startsWith('$name.')) continue;
      final otherKey = dir.isEmpty ? other : '$dir/$other';
      _forget(otherKey);
      await backend.remove(otherKey);
    }
  }

  @override
  Future<String?> readSidecar(String ref, String suffix) async {
    final key = keyOf(ref);
    if (key == null || await backend.size('$key$suffix') == null) return null;
    final bytes = <int>[];
    await for (final chunk in backend.read('$key$suffix')) {
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }

  @override
  Future<void> writeSidecar(String ref, String suffix, String text) =>
      backend.write('${_require(ref)}$suffix', Stream.value(utf8.encode(text)));

  @override
  Future<({int usage, int quota})?> estimate() => backend.estimate();

  @override
  Future<bool> requestPersistence() => backend.persist();

  void _forget(String key) {
    final url = _urls.remove(key);
    url?.then(backend.revokeUrl, onError: (_) {});
  }
}
