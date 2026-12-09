import 'package:flutter/foundation.dart';

/// A file or folder of the shared storage.
@immutable
class PublicFile {
  const PublicFile({required this.id, required this.name, this.sizeBytes});
  final String id;
  final String name;
  final int? sizeBytes;
}

/// The few file operations the public library needs from its medium. Implementations throw
/// `ClubPublicException` (never a raw transport error), so the repository does not depend on Drive.
abstract class PublicStorage {
  /// Proves the folder can be read with this account and returns it.
  Future<PublicFile> folderInfo(String folderId);

  Future<PublicFile?> findFolder(String parentId, String name);

  /// The subfolder [name] of [parentId], created when missing.
  Future<PublicFile> ensureFolder(String parentId, String name);

  Future<List<PublicFile>> listFolders(String parentId);

  Future<List<PublicFile>> listFiles(String folderId);

  /// Creates a folder in the account's own space (the administrator's first setup).
  Future<PublicFile> createRootFolder(String name);

  /// Uploads [path] and returns the new file id.
  Future<String> upload({required String path, required String name, required String mimeType, required String parentId});

  Future<void> download({required String fileId, required String destinationPath});

  Future<String> readText(String fileId);

  /// Moves the file to the trash (not a permanent delete).
  Future<void> trash(String fileId);
}
