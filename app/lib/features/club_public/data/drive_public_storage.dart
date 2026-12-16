import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../profile/cloud_auth.dart';
import '../../profile/google_drive_service.dart';
import '../domain/club_publish_repository.dart';
import 'public_storage.dart';

/// [PublicStorage] on the club's shared Google Drive folder. The account connected from Profile is
/// used (scope `drive`), so a folder shared with it by the administrator is reachable by id.
class DrivePublicStorage implements PublicStorage {
  DrivePublicStorage(this._drive);

  final GoogleDriveService _drive;

  Future<T> _run<T>(Future<T> Function() op) async {
    try {
      return await op();
    } on ClubPublicException {
      rethrow;
    } catch (error) {
      throw mapDriveError(error);
    }
  }

  @override
  Future<PublicFile> folderInfo(String folderId) => _run(() async {
        final f = await _drive.getFolder(folderId);
        return PublicFile(id: f.id ?? folderId, name: f.name);
      });

  @override
  Future<PublicFile?> findFolder(String parentId, String name) => _run(() async {
        final f = await _drive.findChildFolder(parentId, name);
        return f?.id == null ? null : PublicFile(id: f!.id!, name: f.name);
      });

  @override
  Future<PublicFile> ensureFolder(String parentId, String name) async {
    final existing = await findFolder(parentId, name);
    if (existing != null) return existing;
    return _run(() async {
      final f = await _drive.createFolder(name, parentId: parentId);
      return PublicFile(id: f.id!, name: f.name);
    });
  }

  @override
  Future<PublicFile> createRootFolder(String name) => _run(() async {
        final f = await _drive.createFolder(name);
        return PublicFile(id: f.id!, name: f.name);
      });

  @override
  Future<List<PublicFile>> listFolders(String parentId) => _run(() async => [
        for (final f in await _drive.listFolders(parentId))
          if (f.id != null) PublicFile(id: f.id!, name: f.name),
      ]);

  @override
  Future<List<PublicFile>> listFiles(String folderId) => _run(() async => [
        for (final f in await _drive.listFiles(folderId))
          if (f.mimeType != 'application/vnd.google-apps.folder')
            PublicFile(id: f.id, name: f.name, sizeBytes: f.sizeBytes),
      ]);

  static const _folderMime = 'application/vnd.google-apps.folder';
  static const _shortcutMime = 'application/vnd.google-apps.shortcut';

  @override
  Future<PublicListing> listChildren(String folderId) => _run(() async {
        final res = await _drive.listChildren(folderId);
        final out = <PublicFile>[];
        for (final f in res.files) {
          if (f.mimeType == _shortcutMime) {
            // Only shortcuts to folders are followed; the visited set of the walk breaks loops.
            if (f.shortcutTargetMimeType == _folderMime && f.shortcutTargetId != null) {
              out.add(PublicFile(id: f.shortcutTargetId!, name: f.name, mimeType: _folderMime, isFolder: true));
            }
            continue;
          }
          out.add(PublicFile(
            id: f.id,
            name: f.name,
            sizeBytes: f.sizeBytes,
            mimeType: f.mimeType,
            isFolder: f.mimeType == _folderMime,
            modifiedTime: f.modifiedTime,
            webViewLink: f.webViewLink,
          ));
        }
        return PublicListing(out, truncated: res.truncated);
      });

  @override
  Future<String> upload({
    required String path,
    required String name,
    required String mimeType,
    required String parentId,
  }) =>
      _run(() async {
        final id = await _drive.upload(filePath: path, fileName: name, mimeType: mimeType, parentFolderId: parentId);
        if (id == null) throw const ClubPublicException(ClubPublicErrorKind.unknown, 'Drive no devolvió el id del archivo.');
        return id;
      });

  @override
  Future<void> download({required String fileId, required String destinationPath}) =>
      _run(() => _drive.downloadFile(fileId: fileId, destinationPath: destinationPath));

  @override
  Future<String> readText(String fileId) => _run(() => _drive.downloadText(fileId));

  @override
  Uri streamUri(String fileId) => _drive.streamUri(fileId);

  @override
  Future<Map<String, String>> authHeaders({bool forceRefresh = false}) =>
      _run(() => _drive.authHeaders(forceRefresh: forceRefresh));

  @override
  Future<List<int>> readBytes(String fileId) => _run(() => _drive.downloadBytes(fileId));

  @override
  Future<List<int>?> generatedPreview(String fileId) => _run(() => _drive.driveThumbnail(fileId));

  @override
  Future<void> trash(String fileId) => _run(() => _drive.trashFile(fileId));
}

/// Turns anything the Drive stack throws into a [ClubPublicException] of the right kind.
ClubPublicException mapDriveError(Object error) {
  if (error is ClubPublicException) return error;
  if (error is CloudAuthException) return ClubPublicException(ClubPublicErrorKind.notConnected, error.message);
  if (error is GoogleDriveException) {
    final status = error.statusCode;
    // Drive answers 403 also for "too many requests": that is a retry, not a missing permission.
    if (status == 403 && error.message.toLowerCase().contains('ratelimit')) {
      return ClubPublicException(ClubPublicErrorKind.offline, error.message);
    }
    return switch (status) {
      401 => ClubPublicException(ClubPublicErrorKind.notConnected, error.message),
      403 => ClubPublicException(ClubPublicErrorKind.noPermission, error.message),
      404 => ClubPublicException(ClubPublicErrorKind.notFound, error.message),
      final s? when s >= 500 || s == 429 => ClubPublicException(ClubPublicErrorKind.offline, error.message),
      _ => ClubPublicException(ClubPublicErrorKind.unknown, error.message),
    };
  }
  if (error is SocketException || error is http.ClientException || error is TimeoutException || error is HandshakeException) {
    return ClubPublicException(ClubPublicErrorKind.offline, '$error');
  }
  if (error is HttpException) {
    final m = error.message;
    if (m.contains('(401)')) return ClubPublicException(ClubPublicErrorKind.notConnected, m);
    if (m.contains('(403)')) return ClubPublicException(ClubPublicErrorKind.noPermission, m);
    if (m.contains('(404)')) return ClubPublicException(ClubPublicErrorKind.notFound, m);
    if (RegExp(r'\((5\d\d|429)\)').hasMatch(m)) return ClubPublicException(ClubPublicErrorKind.offline, m);
    return ClubPublicException(ClubPublicErrorKind.unknown, m);
  }
  // `StateError`: no Google account connected, or the build has no Google client id.
  if (error is StateError) return ClubPublicException(ClubPublicErrorKind.notConnected, error.message);
  if (error is UnsupportedError) return ClubPublicException(ClubPublicErrorKind.notConnected, error.message);
  return ClubPublicException(ClubPublicErrorKind.unknown, '$error');
}
