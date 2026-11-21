import 'drive_upload_io.dart' if (dart.library.js_interop) 'drive_upload_web.dart' as platform;

/// Uploads a local file without loading the whole video into memory.
Future<void> uploadDriveFile({
  required String accessToken,
  required String filePath,
  required String fileName,
  required String mimeType,
  String? parentFolderId,
}) => platform.uploadDriveFile(
      accessToken: accessToken,
      filePath: filePath,
      fileName: fileName,
      mimeType: mimeType,
      parentFolderId: parentFolderId,
    );
