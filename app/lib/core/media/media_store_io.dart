import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'media_store.dart';

MediaStore createMediaStore() => IoMediaStore();

/// Files under `<app files>/`, the same layout the library already uses.
class IoMediaStore implements MediaStore {
  IoMediaStore({Future<String> Function()? root}) : _root = root ?? _appFiles;

  final Future<String> Function() _root;

  static Future<String> _appFiles() async => (await getApplicationSupportDirectory()).path;

  @override
  Future<bool> exists(String ref) => File(ref).exists();

  @override
  Future<int> length(String ref) => File(ref).length();

  @override
  Future<String> write(String key, Stream<List<int>> bytes) async {
    final target = File('${await _root()}/$key');
    await target.parent.create(recursive: true);
    final partial = File('${target.path}.part');
    final sink = partial.openWrite();
    try {
      await sink.addStream(bytes);
      await sink.close();
    } catch (_) {
      try {
        await sink.close();
      } catch (_) {}
      if (await partial.exists()) await partial.delete();
      rethrow;
    }
    await partial.rename(target.path);
    return target.path;
  }

  @override
  Stream<List<int>> read(String ref) => File(ref).openRead();

  @override
  Future<String> playableUri(String ref) async => Uri.file(ref).toString();

  @override
  Future<void> delete(String ref) async {
    final file = File(ref);
    final dir = file.parent;
    if (!await dir.exists()) return;
    final name = file.uri.pathSegments.last;
    await for (final entry in dir.list()) {
      if (entry is! File) continue;
      final other = entry.uri.pathSegments.last;
      if (other == name || other.startsWith('$name.')) await entry.delete();
    }
  }

  @override
  Future<String?> readSidecar(String ref, String suffix) async {
    final file = File('$ref$suffix');
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<void> writeSidecar(String ref, String suffix, String text) async {
    final partial = File('$ref$suffix.tmp');
    await partial.writeAsString(text, flush: true);
    await partial.rename('$ref$suffix');
  }
}
