import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';

import '../../../core/media/media_store.dart';
import '../data/library_database.dart';
import '../data/author_stamp.dart';

/// Lets the user choose local videos.
final videoFilePickerProvider = Provider<Future<List<XFile>> Function()>(
  (_) => () => ImagePicker().pickMultiVideo(),
);

/// The duration of the video at a playable URI, or null when it cannot be read.
final videoDurationProbeProvider = Provider<Future<int?> Function(String uri)>((_) => _probeDuration);

Future<int?> _probeDuration(String uri) async {
  final controller = VideoPlayerController.networkUrl(Uri.parse(uri));
  try {
    await controller.initialize().timeout(const Duration(seconds: 10));
    final ms = controller.value.duration.inMilliseconds;
    return ms > 0 ? ms : null;
  } catch (_) {
    return null;
  } finally {
    await controller.dispose();
  }
}

bool isImportableVideo(XFile file) =>
    file.mimeType == 'video/mp4' || RegExp(r'\.(mp4|m4v)$', caseSensitive: false).hasMatch(file.name);

/// Share of the browser's space in use above which the import warns.
const mediaSpaceWarning = 0.8;

/// The fraction of the granted space in use; null when the platform does not tell.
Future<double?> mediaSpaceUsed(MediaStore store) async {
  if (store is! MediaStorageInfo) return null;
  final estimate = await (store as MediaStorageInfo).estimate();
  return estimate == null || estimate.quota <= 0 ? null : estimate.usage / estimate.quota;
}

/// Copies [files] into [store] as clips of session [sessionId] and returns how many were added.
/// Throws [MediaQuotaExceededException] when one does not fit; the ones before it stay.
Future<int> importVideos({
  required LibraryDatabase db,
  required MediaStore store,
  required String sessionId,
  required List<XFile> files,
  Future<int?> Function(String uri)? durationOf,
  AuthorStamp? author,
  void Function(int index)? onProgress,
}) async {
  if (store is MediaStorageInfo) await (store as MediaStorageInfo).requestPersistence();
  var added = 0;
  for (final (index, file) in files.indexed) {
    onProgress?.call(index);
    final size = await file.length();
    if (store is MediaStorageInfo) {
      final space = await (store as MediaStorageInfo).estimate();
      if (space != null && size > space.quota - space.usage) throw const MediaQuotaExceededException();
    }
    final clipId = const Uuid().v4();
    final digest = _DigestSink();
    final hash = sha256.startChunkedConversion(digest);
    final ref = await store.write(
      'clips/$sessionId/$clipId.mp4',
      file.openRead().map((chunk) {
        hash.add(chunk);
        return chunk;
      }),
    );
    hash.close();
    try {
      DateTime recordedAt;
      try {
        recordedAt = await file.lastModified();
      } catch (_) {
        recordedAt = DateTime.now();
      }
      final duration = durationOf == null ? null : await durationOf(await store.playableUri(ref));
      final now = DateTime.now();
      final name = file.name.replaceFirst(RegExp(r'\.[^.]+$'), '').trim();
      await db.addClip(ClipsCompanion.insert(
        id: clipId,
        sessionId: sessionId,
        requestedAt: recordedAt,
        durationMs: Value(duration),
        filePath: ref,
        sizeBytes: size,
        sha256: Value(digest.value.toString()),
        title: Value(name.isEmpty ? null : name),
        createdAt: now,
        updatedAt: now,
        authorName: Value(author?.name),
        authorRole: Value(author?.role),
        authorDeviceId: Value(author?.deviceId),
      ));
    } catch (_) {
      await store.delete(ref);
      rethrow;
    }
    added++;
  }
  return added;
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
