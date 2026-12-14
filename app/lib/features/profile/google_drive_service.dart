import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'cloud_auth.dart';
import 'drive_upload.dart';
import 'google_cloud_auth.dart';
import 'google_gateway.dart';

const googleDriveScope = 'https://www.googleapis.com/auth/drive';

class DriveFolder {
  const DriveFolder({required this.id, required this.name});
  final String? id;
  final String name;
}

class DriveFile {
  const DriveFile({
    required this.id,
    required this.name,
    required this.mimeType,
    this.sizeBytes,
    this.modifiedTime,
    this.thumbnailLink,
    this.webViewLink,
    this.shortcutTargetId,
    this.shortcutTargetMimeType,
  });
  final String id;
  final String name;
  final String mimeType;
  final int? sizeBytes;
  final DateTime? modifiedTime;
  final String? thumbnailLink;
  final String? webViewLink;
  final String? shortcutTargetId;
  final String? shortcutTargetMimeType;
}

/// Drive REST calls. Sign-in and tokens belong to [CloudAuth]. Calls use whatever the user has
/// granted; only browsing their Drive ([listFolders], [getFolder]) asks for [DriveAccess.fullDrive],
/// and on mobile it asks for it on the spot (those calls come from a tap).
class GoogleDriveService {
  GoogleDriveService({
    CloudAuth? auth,
    @visibleForTesting
    this._tokenProvider,
    @visibleForTesting http.Client Function()? clientFactory,
    this.uploadChunkBytes = 8 * 1024 * 1024,
    @visibleForTesting Future<void> Function(Duration)? delay,
  }) : _auth = auth ?? const DisabledCloudAuth(),
       _clientFactory = clientFactory ?? http.Client.new,
       _delay = delay ?? Future<void>.delayed;

  final CloudAuth _auth;
  final Future<String> Function({bool forceRefresh})? _tokenProvider;
  final http.Client Function() _clientFactory;
  final Future<void> Function(Duration) _delay;

  /// Size of each resumable upload request. Drive requires multiples of 256 KiB.
  final int uploadChunkBytes;

  CloudAccount? get account => _auth.state.account;

  /// Google's time minus this device's, from the `Date` header of the last answer that had one
  /// (browsers only show it when the server exposes it).
  int? get clockOffsetMs => _clockOffsetMs;
  int? _clockOffsetMs;

  void _measureClock(http.Response response) {
    final header = response.headers['date'];
    if (header == null) return;
    try {
      // The header drops the milliseconds: take the middle of that second.
      _clockOffsetMs = parseHttpDate(header).millisecondsSinceEpoch + 500 - DateTime.now().millisecondsSinceEpoch;
    } on FormatException {
      // Not a date: keep what was known.
    }
  }

  bool get isConfigured => kGoogleServerClientId.trim().isNotEmpty;

  /// The signed-in account, restoring it without asking when possible; null when there is none.
  Future<CloudAccount?> restoreAccount() async {
    final auth = _auth;
    await auth.restore();
    if (auth.state.account == null && auth is GoogleCloudAuth) await auth.probe();
    return auth.state.account;
  }

  /// Asks for a Drive level. Must be called from a tap.
  Future<void> requestAccess(DriveAccess access) => _auth.authorize(access);

  Future<void> disconnect() => _auth.signOut();

  Future<String> _accessToken({bool forceRefresh = false, DriveAccess access = DriveAccess.appFiles}) async {
    final override = _tokenProvider;
    if (override != null) return override(forceRefresh: forceRefresh);
    try {
      return await _auth.accessToken(access, forceRefresh: forceRefresh);
    } on CloudAuthException catch (error) {
      // The web only opens Google's popup from a tap of its own, never from here.
      if (kIsWeb || access != DriveAccess.fullDrive || !error.needsGesture) rethrow;
      await _auth.authorize(access);
      return _auth.accessToken(access);
    }
  }

  /// `Authorization: Bearer` header for direct Drive requests made outside this service (streaming
  /// a video in the player). Ask for a fresh one each time a request starts: the token expires.
  Future<Map<String, String>> authHeaders({
    bool forceRefresh = false,
  }) async => {
    'Authorization': 'Bearer ${await _accessToken(forceRefresh: forceRefresh)}',
  };

  /// URL that serves the bytes of [fileId] (supports HTTP Range, which seeking in a player needs).
  /// Pair it with [authHeaders].
  Uri streamUri(String fileId) => Uri.https(
    'www.googleapis.com',
    '/drive/v3/files/$fileId',
    {'alt': 'media', 'supportsAllDrives': 'true'},
  );

  /// Runs an authorized JSON request and retries it once with a fresh token on 401.
  Future<http.Response> _authorized(
    Future<http.Response> Function(String token) request, {
    DriveAccess access = DriveAccess.appFiles,
  }) async {
    var response = await request(await _accessToken(access: access));
    if (response.statusCode == 401) {
      response = await request(await _accessToken(forceRefresh: true, access: access));
    }
    _measureClock(response);
    return response;
  }

  Future<List<DriveFolder>> listFolders(String? parentId) async {
    final parent = parentId ?? 'root';
    final folders = <DriveFolder>[];
    String? pageToken;
    do {
      final query =
          "mimeType = 'application/vnd.google-apps.folder' and trashed = false and '$parent' in parents";
      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
        'q': query,
        'pageSize': '1000',
        'orderBy': 'name',
        'fields': 'nextPageToken,files(id,name)',
        'pageToken': ?pageToken,
      });
      final response = await _authorized(
        (token) => http.get(uri, headers: {'Authorization': 'Bearer $token'}),
        access: DriveAccess.fullDrive,
      );
      final data = _decodeResponse(response);
      for (final item in (data['files'] as List<dynamic>? ?? const [])) {
        if (item is Map<String, dynamic> &&
            item['id'] is String &&
            item['name'] is String) {
          folders.add(
            DriveFolder(id: item['id'] as String, name: item['name'] as String),
          );
        }
      }
      pageToken = data['nextPageToken'] as String?;
    } while (pageToken != null);
    return folders;
  }

  /// Lists files directly inside a Drive folder (not recursive).
  Future<List<DriveFile>> listFiles(String folderId) async {
    final files = <DriveFile>[];
    String? pageToken;
    do {
      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
        'q': "'$folderId' in parents and trashed = false",
        'pageSize': '1000',
        'orderBy': 'name',
        'fields': 'nextPageToken,files(id,name,mimeType,size,modifiedTime)',
        'pageToken': ?pageToken,
      });
      final response = await _authorized(
        (token) => http.get(uri, headers: {'Authorization': 'Bearer $token'}),
      );
      final data = _decodeResponse(response);
      for (final item in data['files'] as List<dynamic>? ?? const []) {
        if (item is! Map<String, dynamic> ||
            item['id'] is! String ||
            item['name'] is! String) {
          continue;
        }
        files.add(
          DriveFile(
            id: item['id'] as String,
            name: item['name'] as String,
            mimeType: item['mimeType'] as String? ?? 'application/octet-stream',
            sizeBytes: int.tryParse(item['size']?.toString() ?? ''),
            modifiedTime: DateTime.tryParse(
              item['modifiedTime'] as String? ?? '',
            ),
          ),
        );
      }
      pageToken = data['nextPageToken'] as String?;
    } while (pageToken != null);
    return files;
  }

  /// Every direct child (files, folders and shortcuts) of [folderId] with minimal fields, following
  /// `nextPageToken` up to [maxPages] pages. [truncated] reports that the cap cut the listing.
  Future<({List<DriveFile> files, bool truncated})> listChildren(String folderId, {int maxPages = 10}) async {
    final files = <DriveFile>[];
    String? pageToken;
    var pages = 0;
    do {
      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
        'q': "'$folderId' in parents and trashed = false",
        'pageSize': '1000',
        'orderBy': 'name',
        'fields': 'nextPageToken,files(id,name,mimeType,size,thumbnailLink,webViewLink,modifiedTime,shortcutDetails(targetId,targetMimeType))',
        'pageToken': ?pageToken,
      });
      final response = await _authorized(
        (token) => http.get(uri, headers: {'Authorization': 'Bearer $token'}),
      );
      final data = _decodeResponse(response);
      pages++;
      for (final item in data['files'] as List<dynamic>? ?? const []) {
        if (item is! Map<String, dynamic> || item['id'] is! String || item['name'] is! String) continue;
        final shortcut = item['shortcutDetails'];
        files.add(
          DriveFile(
            id: item['id'] as String,
            name: item['name'] as String,
            mimeType: item['mimeType'] as String? ?? 'application/octet-stream',
            sizeBytes: int.tryParse(item['size']?.toString() ?? ''),
            modifiedTime: DateTime.tryParse(item['modifiedTime'] as String? ?? ''),
            thumbnailLink: item['thumbnailLink'] as String?,
            webViewLink: item['webViewLink'] as String?,
            shortcutTargetId: shortcut is Map<String, dynamic> ? shortcut['targetId'] as String? : null,
            shortcutTargetMimeType: shortcut is Map<String, dynamic> ? shortcut['targetMimeType'] as String? : null,
          ),
        );
      }
      pageToken = data['nextPageToken'] as String?;
    } while (pageToken != null && pages < maxPages);
    return (files: files, truncated: pageToken != null);
  }

  /// Downloads a Drive file to disk without keeping the complete video in memory.
  Future<void> downloadFile({
    required String fileId,
    required String destinationPath,
  }) async {
    var token = await _accessToken();
    final target = File(destinationPath);
    await target.parent.create(recursive: true);
    final partial = File('$destinationPath.part');
    final client = http.Client();
    try {
      Future<http.StreamedResponse> send(String accessToken) => client.send(
        http.Request(
          'GET',
          Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
            'alt': 'media',
          }),
        )..headers['Authorization'] = 'Bearer $accessToken',
      );
      var response = await send(token);
      if (response.statusCode == 401) {
        await response.stream.drain<void>();
        token = await _accessToken(forceRefresh: true);
        response = await send(token);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GoogleDriveException.fromResponse(response.statusCode, await response.stream.bytesToString());
      }
      final sink = partial.openWrite();
      try {
        await response.stream.pipe(sink);
      } catch (_) {
        await sink.close();
        rethrow;
      }
      if (await partial.length() <= 0) {
        throw const FileSystemException('Drive devolvió un archivo vacío.');
      }
      if (await target.exists()) await target.delete();
      await partial.rename(target.path);
    } catch (_) {
      if (await partial.exists()) await partial.delete();
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Reads a small text/JSON file stored in Drive. Intended for the session manifest only.
  Future<String> downloadText(String fileId) async {
    final response = await _authorized(
      (token) => http.get(
        Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
          'alt': 'media',
        }),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GoogleDriveException.fromResponse(response.statusCode, response.body);
    }
    // `response.body` assumes Latin-1 when Drive sends no charset.
    return utf8.decode(response.bodyBytes, allowMalformed: true);
  }

  /// Bytes of a small file (a thumbnail). Refuses anything above [maxBytes] without buffering it:
  /// the declared Content-Length is checked first and the stream is cut as soon as it overflows.
  Future<List<int>> downloadBytes(
    String fileId, {
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    const tooBig = FormatException(
      'El archivo es demasiado grande para una miniatura.',
    );
    final client = _clientFactory();
    try {
      Future<http.StreamedResponse> send(String token) => client.send(
        http.Request('GET', streamUri(fileId))
          ..headers['Authorization'] = 'Bearer $token',
      );
      var response = await send(await _accessToken());
      if (response.statusCode == 401) {
        await response.stream.drain<void>();
        response = await send(await _accessToken(forceRefresh: true));
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.stream.drain<void>();
        throw GoogleDriveException.fromResponse(response.statusCode, response.reasonPhrase ?? '');
      }
      final declared = response.contentLength;
      if (declared != null && declared > maxBytes) throw tooBig;
      final out = <int>[];
      await for (final chunk in response.stream) {
        out.addAll(chunk);
        if (out.length > maxBytes) throw tooBig;
      }
      return out;
    } finally {
      client.close();
    }
  }

  /// The preview Drive generated for [fileId] (about 320 px), or null when it has none yet. Used as
  /// a fallback for clips published without their own thumbnail.
  Future<List<int>?> driveThumbnail(String fileId) async {
    final meta = await _authorized(
      (token) => http.get(
        Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
          'fields': 'thumbnailLink',
          'supportsAllDrives': 'true',
        }),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    final link = _decodeResponse(meta)['thumbnailLink'];
    if (link is! String || link.isEmpty) return null;
    final sized = link.replaceFirst(RegExp(r'=s\d+$'), '=s320');
    final image = await http.get(
      Uri.parse(sized),
      headers: await authHeaders(),
    );
    if (image.statusCode < 200 ||
        image.statusCode >= 300 ||
        image.bodyBytes.isEmpty) {
      return null;
    }
    return image.bodyBytes;
  }

  Future<DriveFolder> createFolder(String name, {String? parentId}) async {
    final body = <String, Object>{
      'name': name,
      'mimeType': 'application/vnd.google-apps.folder',
      if (parentId != null && parentId.isNotEmpty) 'parents': [parentId],
    };
    final response = await _authorized(
      (token) => http.post(
        Uri.https('www.googleapis.com', '/drive/v3/files', {
          'fields': 'id,name',
        }),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(body),
      ),
    );
    final data = _decodeResponse(response);
    if (data['id'] is! String) {
      throw const FormatException(
        'Drive no devolvió el identificador de la carpeta.',
      );
    }
    return DriveFolder(
      id: data['id'] as String,
      name: data['name'] as String? ?? name,
    );
  }

  /// Reads a folder by id (also one shared with this account), proving it can be reached.
  Future<DriveFolder> getFolder(String folderId) async {
    final response = await _authorized(
      (token) => http.get(
        Uri.https('www.googleapis.com', '/drive/v3/files/$folderId', {
          'fields': 'id,name,mimeType,trashed',
        }),
        headers: {'Authorization': 'Bearer $token'},
      ),
      access: DriveAccess.fullDrive,
    );
    final data = _decodeResponse(response);
    if (data['mimeType'] != 'application/vnd.google-apps.folder' ||
        data['trashed'] == true) {
      throw const GoogleDriveException(
        'El elemento indicado no es una carpeta de Drive.',
        statusCode: 404,
      );
    }
    return DriveFolder(
      id: data['id'] as String? ?? folderId,
      name: data['name'] as String? ?? '',
    );
  }

  /// The subfolder of [parentId] called [name], or null when there is none.
  Future<DriveFolder?> findChildFolder(String parentId, String name) async {
    final escaped = name.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q':
          "mimeType = 'application/vnd.google-apps.folder' and trashed = false and '$parentId' in parents "
          "and name = '$escaped'",
      'pageSize': '1',
      'fields': 'files(id,name)',
    });
    final response = await _authorized(
      (token) => http.get(uri, headers: {'Authorization': 'Bearer $token'}),
    );
    final files =
        _decodeResponse(response)['files'] as List<dynamic>? ?? const [];
    for (final item in files) {
      if (item is Map<String, dynamic> && item['id'] is String) {
        return DriveFolder(
          id: item['id'] as String,
          name: item['name'] as String? ?? name,
        );
      }
    }
    return null;
  }

  /// Moves a file to the Drive trash (recoverable by the owner).
  Future<void> trashFile(String fileId) async {
    final response = await _authorized(
      (token) => http.patch(
        Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
          'fields': 'id',
        }),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'trashed': true}),
      ),
    );
    _decodeResponse(response);
  }

  /// Uploads a file and returns its Drive id (null when Drive did not report it).
  Future<String?> upload({
    required String filePath,
    required String fileName,
    required String mimeType,
    String? parentFolderId,
  }) async {
    final arguments = (
      filePath: filePath,
      fileName: fileName,
      mimeType: mimeType,
      parentFolderId: parentFolderId,
    );
    Future<String?> run(String token) => uploadDriveFile(
      accessToken: token,
      filePath: arguments.filePath,
      fileName: arguments.fileName,
      mimeType: arguments.mimeType,
      parentFolderId: arguments.parentFolderId,
    );
    final token = await _accessToken();
    try {
      return await run(token);
    } on HttpException catch (error) {
      // The resumable upload may be rejected before or during transfer if its bearer token expired.
      // Restart it once with an authorization token that was explicitly evicted from the cache.
      if (!error.message.contains('(401)')) rethrow;
      return await run(await _accessToken(forceRefresh: true));
    }
  }

  Future<({String id, String? headRevisionId, DateTime? createdTime, DateTime? modifiedTime})> fileMeta(String id) async {
    final response = await _authorized(
      (token) => _send(
        http.Request(
          'GET',
          Uri.https('www.googleapis.com', '/drive/v3/files/$id', {
            'fields': 'id,headRevisionId,createdTime,modifiedTime',
            'supportsAllDrives': 'true',
          }),
        )..headers['Authorization'] = 'Bearer $token',
      ),
    );
    final data = _decodeResponse(response);
    return (
      id: data['id'] as String? ?? id,
      headRevisionId: data['headRevisionId'] as String?,
      createdTime: DateTime.tryParse(data['createdTime'] as String? ?? ''),
      modifiedTime: DateTime.tryParse(data['modifiedTime'] as String? ?? ''),
    );
  }

  /// Creates (no [fileId]) or overwrites a text file in [parentId]; returns its id. [onWritten]
  /// receives the revision this very write produced.
  Future<String> writeText({
    String? fileId,
    required String name,
    required String parentId,
    required String content,
    void Function(String? headRevisionId, DateTime? modifiedTime)? onWritten,
  }) async {
    final type = name.endsWith('.json') ? 'application/json; charset=UTF-8' : 'text/plain; charset=UTF-8';
    final boundary = 'vincere${Random().nextInt(1 << 32).toRadixString(16)}';
    final query = {'fields': 'id,headRevisionId,modifiedTime', 'supportsAllDrives': 'true'};
    final response = await _authorized((token) {
      final http.Request request;
      if (fileId == null) {
        final metadata = jsonEncode({'name': name, 'parents': [parentId]});
        request = http.Request('POST', Uri.https('www.googleapis.com', '/upload/drive/v3/files', {...query, 'uploadType': 'multipart'}))
          ..headers['Content-Type'] = 'multipart/related; boundary=$boundary'
          ..bodyBytes = utf8.encode(
            '--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$metadata\r\n'
            '--$boundary\r\nContent-Type: $type\r\n\r\n$content\r\n--$boundary--',
          );
      } else {
        request = http.Request('PATCH', Uri.https('www.googleapis.com', '/upload/drive/v3/files/$fileId', {...query, 'uploadType': 'media'}))
          ..headers['Content-Type'] = type
          ..bodyBytes = utf8.encode(content);
      }
      request.headers['Authorization'] = 'Bearer $token';
      return _send(request);
    });
    final id = _decodeId(response);
    final data = _decodeResponse(response);
    onWritten?.call(data['headRevisionId'] as String?, DateTime.tryParse(data['modifiedTime'] as String? ?? ''));
    return id;
  }

  /// Resumable upload in [uploadChunkBytes] pieces, so only one piece is held in memory (also in
  /// the browser, whose HTTP client cannot stream a request body). Returns the Drive id.
  Future<String> uploadStream({
    required Stream<List<int>> bytes,
    required int length,
    required String name,
    required String mimeType,
    required String parentId,
    void Function(int sent)? onProgress,
  }) async {
    final started = await _authorized(
      (token) => _send(
        http.Request('POST', Uri.https('www.googleapis.com', '/upload/drive/v3/files', {
          'uploadType': 'resumable',
          'fields': 'id',
          'supportsAllDrives': 'true',
        }))
          ..headers.addAll({
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json; charset=UTF-8',
            'X-Upload-Content-Type': mimeType,
            'X-Upload-Content-Length': '$length',
          })
          ..bodyBytes = utf8.encode(jsonEncode({'name': name, 'parents': [parentId]})),
      ),
    );
    if (started.statusCode < 200 || started.statusCode >= 300) {
      throw GoogleDriveException.fromResponse(started.statusCode, started.body);
    }
    final location = started.headers['location'];
    if (location == null || location.isEmpty) {
      throw const GoogleDriveException('Drive no devolvió la dirección de subida.');
    }
    final session = Uri.parse(location);
    final buffer = BytesBuilder(copy: true);
    var offset = 0;
    await for (final piece in bytes) {
      buffer.add(piece);
      // The last piece is kept back: it must be sent once the stream is known to be complete.
      while (buffer.length >= uploadChunkBytes && offset + uploadChunkBytes < length) {
        final all = buffer.takeBytes();
        buffer.add(Uint8List.sublistView(all, uploadChunkBytes));
        await _putChunk(session, Uint8List.sublistView(all, 0, uploadChunkBytes), offset, length);
        offset += uploadChunkBytes;
        onProgress?.call(offset);
      }
    }
    final rest = buffer.takeBytes();
    if (offset + rest.length != length) {
      throw GoogleDriveException('El archivo cambió durante la subida: ${offset + rest.length} de $length bytes.');
    }
    final id = await _putChunk(session, rest, offset, length);
    if (id == null) throw const GoogleDriveException('Drive no confirmó la subida.');
    onProgress?.call(length);
    return id;
  }

  /// Sends one piece, resuming after a transient failure. Returns the file id on the last one.
  Future<String?> _putChunk(Uri session, Uint8List chunk, int start, int length) async {
    final end = start + chunk.length;
    var from = start;
    var failures = 0;
    var refresh = false;
    var query = false;
    while (true) {
      final token = await _accessToken(forceRefresh: refresh);
      refresh = false;
      // After a failure, first ask how much arrived (`bytes */length`).
      final asking = query;
      final request = http.Request('PUT', session)..headers['Authorization'] = 'Bearer $token';
      if (length > 0) {
        request.headers['Content-Range'] = asking ? 'bytes */$length' : 'bytes $from-${end - 1}/$length';
      }
      if (!asking) request.bodyBytes = Uint8List.sublistView(chunk, from - start);
      http.Response? response;
      try {
        response = await _send(request);
      } on http.ClientException {
        if (failures >= 4) rethrow;
      } on SocketException {
        if (failures >= 4) rethrow;
      }
      final status = response?.statusCode;
      if (status == 200 || status == 201) return _decodeId(response!);
      if (status == 308) {
        query = false;
        final range = RegExp(r'-(\d+)$').firstMatch(response!.headers['range'] ?? '');
        // Without the header (hidden by CORS) a sent piece counts as received whole, and an
        // answered question as nothing new.
        final received = range != null ? int.parse(range[1]!) + 1 : (asking ? from : end);
        if (received >= end && end < length) return null;
        if (received < start) throw const GoogleDriveException('Drive perdió parte de la subida. Vuelve a intentarlo.');
        if (received > from) {
          failures = 0;
        } else if (!asking && ++failures > 4) {
          throw const GoogleDriveException('La subida a Drive no avanza.');
        }
        from = min(received, end - 1);
        continue;
      }
      final transient = status == null || status == 429 || status >= 500;
      if (status == 401) {
        refresh = true;
      } else if (!transient) {
        throw GoogleDriveException.fromResponse(status, response!.body);
      }
      if (++failures > 4) {
        if (status == null) throw const GoogleDriveException('Se perdió la conexión durante la subida.');
        throw GoogleDriveException.fromResponse(status, response!.body);
      }
      if (transient) {
        query = length > 0;
        await _delay(Duration(seconds: 1 << failures) + Duration(milliseconds: Random().nextInt(500)));
      }
    }
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    final client = _clientFactory();
    try {
      return await http.Response.fromStream(await client.send(request));
    } finally {
      client.close();
    }
  }

  String _decodeId(http.Response response) {
    final id = _decodeResponse(response)['id'];
    if (id is! String) throw const FormatException('Drive no devolvió el identificador del archivo.');
    return id;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final body = response.body;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GoogleDriveException.fromResponse(
        response.statusCode,
        body.isEmpty ? (response.reasonPhrase ?? '') : body,
      );
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respuesta inesperada de Google Drive.');
    }
    return decoded;
  }
}

/// No Google in this build (LAN Viewer): never initializes the plugin nor asks for a token.
///
/// It `implements` rather than extends on purpose: no code of [GoogleDriveService] is then
/// reachable, so the compiler drops it (and its Google URLs) from the LAN web bundle.
class DisabledGoogleDriveService implements GoogleDriveService {
  @override
  bool get isConfigured => false;

  @override
  CloudAccount? get account => null;

  @override
  int? get clockOffsetMs => null;

  @override
  Future<CloudAccount?> restoreAccount() async => null;

  @override
  Future<void> disconnect() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Google Drive is not available in this build.');
}

enum DriveErrorKind { unauthorized, forbidden, rateLimited, storageFull, notFound, server, other }

class GoogleDriveException implements Exception {
  const GoogleDriveException(this.message, {this.statusCode, this.kind = DriveErrorKind.other});

  /// Classifies a failed REST call; Drive answers 403 for quota problems too, told apart by the
  /// `reason` in the body.
  factory GoogleDriveException.fromResponse(int status, String body) {
    final lower = body.toLowerCase();
    final kind = switch (status) {
      401 => DriveErrorKind.unauthorized,
      403 when lower.contains('storagequotaexceeded') => DriveErrorKind.storageFull,
      403 when lower.contains('ratelimitexceeded') || lower.contains('quotaexceeded') => DriveErrorKind.rateLimited,
      403 => DriveErrorKind.forbidden,
      404 => DriveErrorKind.notFound,
      429 => DriveErrorKind.rateLimited,
      >= 500 => DriveErrorKind.server,
      _ => DriveErrorKind.other,
    };
    return GoogleDriveException(describeDriveHttpError(status, body), statusCode: status, kind: kind);
  }

  final String message;

  /// HTTP status of the failed Drive call, when there was one.
  final int? statusCode;
  final DriveErrorKind kind;
  @override
  String toString() => message;
}

/// Turns a Google Sign-In / authorization failure into text that names the likely cause.
///
/// The Android plugin reports very different problems with the same few codes. What each one
/// usually means for an app in "Testing" mode that works for its owner but not for other accounts:
///  * `clientConfigurationError`: the installed APK's package + SHA-1 do not match any Android
///    OAuth client of the project, or the web client ID is from another project. Typical when the
///    tester's APK was signed with a different key than the one registered (debug vs CI vs Play).
///  * `canceled`: the user closed the dialog, but Android also reports it when the phone has no
///    Google account or Credential Manager cannot show the chooser.
///  * `access_denied` in the message: the account is not listed under Test users, or the
///    Workspace admin blocks the app.
String describeGoogleError(Object error) {
  if (error is GoogleSignInException) {
    final suffix = '\n\nDetalle técnico: $error';
    switch (error.code.name) {
      case 'canceled':
        return 'Se canceló el inicio de sesión. Si no has cerrado tú la ventana, comprueba que el móvil '
            'tiene una cuenta de Google añadida y que Google Play Services está actualizado, y vuelve a '
            'intentarlo.$suffix';
      case 'interrupted':
        return 'El inicio de sesión se interrumpió (cambio de pantalla o de red). Vuelve a intentarlo.$suffix';
      case 'uiUnavailable':
        return 'Android no puede mostrar la ventana de Google ahora. Abre la app en primer plano y reintenta.$suffix';
      case 'userMismatch':
        return 'La cuenta elegida no coincide con la que ya estaba conectada. Desconecta Google Drive y conéctalo de nuevo.$suffix';
      case 'clientConfigurationError':
      case 'providerConfigurationError':
        return 'Google rechaza esta instalación de la app: el paquete y la huella SHA-1 de su firma no están '
            'registrados en el cliente OAuth «Android» del proyecto de Google Cloud, o el ID de cliente web '
            'pertenece a otro proyecto. Abre Perfil > Diagnóstico de conexión, copia la huella SHA-1 de esta '
            'instalación y regístrala (GOOGLE_DRIVE_SETUP.md, sección 7).$suffix';
    }
    return 'Google devolvió un error de inicio de sesión (${error.code.name}).$suffix';
  }
  final text = '$error';
  final lower = text.toLowerCase();
  if (lower.contains('access_denied') ||
      lower.contains('access blocked') ||
      lower.contains('403')) {
    return 'Google ha denegado el acceso a esta cuenta. Comprueba que su dirección exacta está en '
        '«Usuarios de prueba» (Google Auth Platform > Público) y que no es una cuenta de Workspace '
        'que bloquee apps de terceros.\n\nDetalle técnico: $text';
  }
  if (lower.contains('12500') ||
      lower.contains('developer_error') ||
      lower.contains('apiexception: 10')) {
    return 'Error de configuración de Google (SHA-1 o ID de cliente incorrectos). Mira Perfil > '
        'Diagnóstico de conexión y GOOGLE_DRIVE_SETUP.md.\n\nDetalle técnico: $text';
  }
  if (lower.contains('socketexception') ||
      lower.contains('network') ||
      lower.contains('timeout')) {
    return 'No hay conexión con Google. Comprueba el acceso a internet del móvil y reintenta.\n\nDetalle técnico: $text';
  }
  return text;
}

/// Explains a failed Drive REST call. The body of Google's error JSON carries a `reason` that tells
/// scope problems from a disabled API from an expired session.
String describeDriveHttpError(int status, String body) {
  String? reason;
  String? message;
  try {
    final decoded = jsonDecode(body);
    final error = decoded is Map<String, dynamic> ? decoded['error'] : null;
    if (error is Map<String, dynamic>) {
      message = error['message'] as String?;
      final errors = error['errors'];
      if (errors is List &&
          errors.isNotEmpty &&
          errors.first is Map<String, dynamic>) {
        reason = (errors.first as Map<String, dynamic>)['reason'] as String?;
      }
      reason ??= error['status'] as String?;
    }
  } catch (_) {}
  final technical =
      'Drive $status${reason == null ? '' : ' ($reason)'}${message == null ? '' : ': $message'}';
  if (status == 401) {
    return 'Google sigue rechazando la sesión después de renovar el token. En modo de pruebas, el permiso '
        'de autorización puede caducar a los 7 días; desconecta y vuelve a conectar Drive desde Perfil.\n\n$technical';
  }
  if (reason == 'insufficientPermissions' ||
      reason == 'ACCESS_TOKEN_SCOPE_INSUFFICIENT') {
    return 'Falta el permiso de Drive. Al conectar, deja marcada la casilla de acceso a Google Drive '
        'en la pantalla de permisos de Google.\n\n$technical';
  }
  if (reason == 'accessNotConfigured' || reason == 'SERVICE_DISABLED') {
    return 'La API de Google Drive no está activada en el proyecto de Google Cloud de la app '
        '(APIs y servicios > Biblioteca > Google Drive API > Activar).\n\n$technical';
  }
  if (status == 403) {
    return 'Google Drive rechaza la petición. Suele ser un límite de cuota o que la app no está '
        'autorizada para esta cuenta.\n\n$technical';
  }
  return 'Error de Google Drive. $technical';
}
