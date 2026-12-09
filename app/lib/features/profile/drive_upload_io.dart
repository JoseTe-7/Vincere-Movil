import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Drive's resumable upload protocol: create a session, then stream the MP4/ZIP into it.
/// This keeps memory use low even for long training recordings.
Future<String?> uploadDriveFile({
  required String accessToken,
  required String filePath,
  required String fileName,
  required String mimeType,
  String? parentFolderId,
}) async {
  final file = File(filePath);
  if (!await file.exists()) throw FileSystemException('No existe el archivo a subir', filePath);
  final length = await file.length();
  if (length <= 0) throw FileSystemException('El archivo está vacío', filePath);

  final metadata = <String, Object>{'name': fileName};
  if (parentFolderId != null && parentFolderId.isNotEmpty) metadata['parents'] = [parentFolderId];

  final client = http.Client();
  try {
    final start = http.Request(
      'POST',
      Uri.https('www.googleapis.com', '/upload/drive/v3/files', {'uploadType': 'resumable', 'fields': 'id,name,webViewLink'}),
    )
      ..headers.addAll({
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json; charset=UTF-8',
        'X-Upload-Content-Type': mimeType,
        'X-Upload-Content-Length': '$length',
      })
      ..body = jsonEncode(metadata);
    final started = await client.send(start);
    final startBody = await started.stream.bytesToString();
    if (started.statusCode < 200 || started.statusCode >= 300) {
      throw HttpException('Drive no pudo iniciar la subida (${started.statusCode}): $startBody');
    }
    final location = started.headers['location'];
    if (location == null || location.isEmpty) throw const HttpException('Drive no devolvió la dirección de subida.');

    final upload = http.StreamedRequest('PUT', Uri.parse(location))
      ..contentLength = length
      ..headers.addAll({
        'Authorization': 'Bearer $accessToken',
        'Content-Type': mimeType,
        'Content-Range': 'bytes 0-${length - 1}/$length',
      });
    final responseFuture = client.send(upload);
    await upload.sink.addStream(file.openRead());
    await upload.sink.close();
    final response = await responseFuture;
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Drive no pudo guardar el archivo (${response.statusCode}): $body');
    }
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded['id'] as String? : null;
    } catch (_) {
      return null;
    }
  } finally {
    client.close();
  }
}
