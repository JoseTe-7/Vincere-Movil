import 'dart:typed_data';

import 'package:vincere_handball/core/media/backend_media_store.dart';
import 'package:vincere_handball/core/media/media_store.dart';

/// In-memory [MediaBlobBackend] with a quota and atomic writes.
class FakeMediaBackend implements MediaBlobBackend {
  FakeMediaBackend({this.quota = 1 << 30});

  int quota;
  final files = <String, Uint8List>{};
  final revoked = <String>[];
  bool persisted = false;
  var _urls = 0;

  int get usage => files.values.fold(0, (sum, f) => sum + f.length);

  @override
  Future<int?> size(String key) async => files[key]?.length;

  @override
  Future<void> write(String key, Stream<List<int>> bytes) async {
    final out = <int>[];
    await for (final chunk in bytes) {
      out.addAll(chunk);
      if (usage + out.length > quota) throw const MediaQuotaExceededException();
    }
    files[key] = Uint8List.fromList(out);
  }

  @override
  Stream<List<int>> read(String key) => Stream.value(files[key]!);

  @override
  Future<List<String>> list(String dirKey) async => [
        for (final key in files.keys)
          if (key.startsWith('$dirKey/') && !key.substring(dirKey.length + 1).contains('/'))
            key.substring(dirKey.length + 1),
      ];

  @override
  Future<void> remove(String key) async => files.remove(key);

  @override
  Future<String> createUrl(String key) async => 'blob:${++_urls}';

  @override
  void revokeUrl(String url) => revoked.add(url);

  @override
  Future<({int usage, int quota})?> estimate() async => (usage: usage, quota: quota);

  @override
  Future<bool> persist() async => persisted = true;
}
