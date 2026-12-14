import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'media_store_web.dart' if (dart.library.io) 'media_store_io.dart' as platform;

/// Where media bytes live. A *ref* is what gets saved in `Clips.filePath`: a native path on
/// Android/iOS, `opfs:<key>` on web. Core code: it does not import features.
abstract class MediaStore {
  Future<bool> exists(String ref);
  Future<int> length(String ref);

  /// Stores [bytes] under [key] (relative, `/`-separated, e.g. `clips/<session>/<id>.mp4`),
  /// replacing what was there, and returns the ref. A failed write leaves nothing behind.
  Future<String> write(String key, Stream<List<int>> bytes);

  Stream<List<int>> read(String ref);

  /// A URI a video player can open. On web it may be a temporary object URL.
  Future<String> playableUri(String ref);

  /// Removes the media and its sidecars. Missing files are fine.
  Future<void> delete(String ref);

  /// Text stored beside [ref]; [suffix] includes the dot (e.g. `.drawings.json`). Null if none.
  Future<String?> readSidecar(String ref, String suffix);
  Future<void> writeSidecar(String ref, String suffix, String text);
}

/// Implemented by stores with a limited, evictable space (the browser).
abstract interface class MediaStorageInfo {
  /// Bytes used and granted to this origin; null when the platform does not tell.
  Future<({int usage, int quota})?> estimate();

  /// Asks the platform not to evict the media under storage pressure. True when granted.
  Future<bool> requestPersistence();
}

/// A write that did not fit in the space granted to the app.
class MediaQuotaExceededException implements Exception {
  const MediaQuotaExceededException();

  @override
  String toString() => 'MediaQuotaExceededException';
}

final mediaStoreProvider = Provider<MediaStore>((ref) => platform.createMediaStore());
