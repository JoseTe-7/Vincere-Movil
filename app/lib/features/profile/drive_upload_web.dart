Future<String?> uploadDriveFile({
  required String accessToken,
  required String filePath,
  required String fileName,
  required String mimeType,
  String? parentFolderId,
}) async {
  throw UnsupportedError('La subida de archivos locales a Google Drive está disponible en Android.');
}
