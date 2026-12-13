import 'package:flutter/foundation.dart';

/// A file or folder of the shared storage.
@immutable
class PublicFile {
  const PublicFile({
    required this.id,
    required this.name,
    this.sizeBytes,
    this.mimeType,
    this.isFolder = false,
    this.modifiedTime,
    this.webViewLink,
  });
  final String id;
  final String name;
  final int? sizeBytes;
  final String? mimeType;
  final bool isFolder;
  final DateTime? modifiedTime;

  /// Link to open the file in the medium's own viewer (Drive), when it reports one.
  final String? webViewLink;

  static const googleDocMime = 'application/vnd.google-apps.document';

  bool get isVideo => !isFolder && (mimeType?.startsWith('video/') ?? false);

  /// Whether this is a Google Doc: it has no bytes to download, only [webViewLink] to open.
  bool get isGoogleDoc => !isFolder && mimeType == googleDocMime;

  /// 'video' | 'document' | 'image', or null for anything the library does not list.
  String? get kind => isFolder ? null : kindOfMime(mimeType);

  static String? kindOfMime(String? mime) {
    if (mime == null) return null;
    if (mime.startsWith('video/')) return 'video';
    if (mime == 'application/pdf' || mime == googleDocMime) return 'document';
    if (mime.startsWith('image/')) return 'image';
    return null;
  }
}

/// Every child of a folder (files and subfolders); [truncated] when the page cap cut the listing.
@immutable
class PublicListing {
  const PublicListing(this.children, {this.truncated = false});
  final List<PublicFile> children;
  final bool truncated;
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

  /// All direct children (files and folders, shortcuts to folders resolved to their target),
  /// following every page up to a cap.
  Future<PublicListing> listChildren(String folderId);

  /// Creates a folder in the account's own space (the administrator's first setup).
  Future<PublicFile> createRootFolder(String name);

  /// Uploads [path] and returns the new file id.
  Future<String> upload({required String path, required String name, required String mimeType, required String parentId});

  Future<void> download({required String fileId, required String destinationPath});

  Future<String> readText(String fileId);

  /// Where a player can stream [fileId] from (HTTP with Range), to use with [authHeaders].
  Uri streamUri(String fileId);

  /// Request headers that authorize a streaming request. Fresh on every call; [forceRefresh]
  /// discards the cached token (after the medium answered 401).
  Future<Map<String, String>> authHeaders({bool forceRefresh = false});

  /// Bytes of a small file such as a thumbnail.
  Future<List<int>> readBytes(String fileId);

  /// A preview the medium itself made of [fileId] (null when it has none): fallback for clips
  /// published without a thumbnail of their own.
  Future<List<int>?> generatedPreview(String fileId);

  /// Moves the file to the trash (not a permanent delete).
  Future<void> trash(String fileId);
}
