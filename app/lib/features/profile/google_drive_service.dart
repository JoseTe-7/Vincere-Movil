import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import 'drive_upload.dart';

const googleDriveScope = 'https://www.googleapis.com/auth/drive';
const _serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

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

class GoogleDriveService {
  GoogleDriveService({
    @visibleForTesting
    Future<String> Function({bool forceRefresh})? tokenProvider,
    @visibleForTesting http.Client Function()? clientFactory,
  }) : _tokenProvider = tokenProvider,
       _clientFactory = clientFactory ?? http.Client.new;

  final Future<String> Function({bool forceRefresh})? _tokenProvider;
  final http.Client Function() _clientFactory;

  static final GoogleDriveService instance = GoogleDriveService();
  static const scopes = [googleDriveScope];

  GoogleSignIn get _google => GoogleSignIn.instance;
  Future<void>? _initialized;
  GoogleSignInAccount? _account;

  GoogleSignInAccount? get account => _account;

  bool get isConfigured => _serverClientId.trim().isNotEmpty;

  Future<void> _initialize() {
    if (!isConfigured) {
      throw StateError(
        'Falta el ID de cliente OAuth web. En Android Studio añade '
        '--dart-define=GOOGLE_SERVER_CLIENT_ID=TU_ID_CLIENTE_WEB en '
        'Run > Edit Configurations > Additional run args. Consulta GOOGLE_DRIVE_SETUP.md.',
      );
    }
    return _initialized ??= _google.initialize(
      serverClientId: _serverClientId.trim(),
    );
  }

  /// Restores a previously authorised account if the platform can do so without UI.
  Future<GoogleSignInAccount?> restoreAccount() async {
    await _initialize();
    final future = _google.attemptLightweightAuthentication();
    if (future == null) return _account;
    try {
      _account = await future;
    } catch (_) {
      _account = null;
    }
    return _account;
  }

  /// Starts Google Sign-In and explicitly asks for Drive permission.
  ///
  /// Every failure is turned into a [GoogleDriveException] whose message says what is wrong and
  /// where to fix it (Cloud Console, SHA-1, test users), because the raw plugin errors
  /// ("canceled", "[16] Cannot find a matching credential") hide the real cause.
  Future<GoogleSignInAccount> connect() async {
    await _initialize();
    if (!_google.supportsAuthenticate()) {
      throw UnsupportedError(
        'El inicio de sesión de Google no está disponible en esta plataforma.',
      );
    }
    _account = null;
    try {
      final user = await _google.authenticate(scopeHint: scopes);
      // Bind subsequent refresh/upload operations to the account just chosen. Do this before the
      // REST verification so an error cannot leave the previous tester's account cached here.
      _account = user;
      await user.authorizationClient.authorizeScopes(scopes);
      // The user can untick the Drive permission on the consent screen, and Google can accept the
      // sign-in while the Drive API is disabled or the app blocked. Fail here, with the reason,
      // instead of on the first folder listing. This check uses the same 401-refresh path as the
      // regular API calls.
      await _verifyDriveAccess();
      _account = user;
      return user;
    } catch (error) {
      // Never leave the selected account cached as a working Drive account when its scope
      // verification failed. Also clear the Google identity session: the Profile page remains in
      // its disconnected state after a failed attempt, so a later retry must be able to choose a
      // different Test User instead of silently reusing the previous identity.
      _account = null;
      try {
        await _google.signOut();
      } catch (_) {}
      if (error is GoogleDriveException) rethrow;
      throw GoogleDriveException(describeGoogleError(error));
    }
  }

  /// A cheap Drive call that proves the token carries the Drive scope and the API answers.
  Future<void> _verifyDriveAccess() async {
    final response = await _authorized(
      (token) => http.get(
        Uri.https('www.googleapis.com', '/drive/v3/about', {
          'fields': 'user(emailAddress)',
        }),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw GoogleDriveException(
      describeDriveHttpError(response.statusCode, response.body),
    );
  }

  Future<void> disconnect() async {
    await _initialize();
    final user = _account;
    // Clear the in-memory reference immediately so no concurrent Drive operation can keep using
    // the account while sign-out is in progress.
    _account = null;
    if (user != null) {
      try {
        final cached = await user.authorizationClient.authorizationForScopes(
          scopes,
        );
        if (cached != null) {
          await user.authorizationClient.clearAuthorizationToken(
            accessToken: cached.accessToken,
          );
        }
      } catch (_) {
        // Sign-out must still complete if Google has already revoked or forgotten this token.
      }
    }
    await _google.signOut();
  }

  /// Access token for Drive. [forceRefresh] asks Google for a new one (the cached token lasts about
  /// an hour; a 401 after that must not surface as "Drive failed").
  ///
  /// Single-flight: concurrent callers share one token/consent request (a second consent prompt
  /// while the first is open fails or double-prompts). A forced refresh never joins a plain request.
  Future<String> _accessToken({bool forceRefresh = false}) {
    final override = _tokenProvider;
    if (override != null) return override(forceRefresh: forceRefresh);
    if (forceRefresh) {
      return _refreshingToken ??= _fetchAccessToken(
        forceRefresh: true,
      ).whenComplete(() => _refreshingToken = null);
    }
    return _pendingToken ??= _fetchAccessToken().whenComplete(
      () => _pendingToken = null,
    );
  }

  Future<String>? _pendingToken;
  Future<String>? _refreshingToken;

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

  Future<String> _fetchAccessToken({bool forceRefresh = false}) async {
    await _initialize();
    final user = _account ?? await restoreAccount();
    if (user == null)
      throw StateError('Conecta Google Drive desde Perfil antes de exportar.');
    try {
      if (forceRefresh) {
        // google_sign_in may keep returning an access token cached by the authorization client.
        // Merely calling authorizeScopes again is not sufficient when Drive has invalidated that
        // token (a common symptom after switching between OAuth test accounts). Explicitly evict
        // it before requesting authorization again. Cache eviction is best-effort: even if the
        // old token is already unknown, still give Google a chance to authorize a fresh one.
        try {
          final cached = await user.authorizationClient.authorizationForScopes(
            scopes,
          );
          if (cached != null) {
            await user.authorizationClient.clearAuthorizationToken(
              accessToken: cached.accessToken,
            );
          }
        } catch (_) {}
      } else {
        final existing = await user.authorizationClient.authorizationForScopes(
          scopes,
        );
        if (existing != null) return existing.accessToken;
      }
      final authorization = await user.authorizationClient.authorizeScopes(
        scopes,
      );
      return authorization.accessToken;
    } catch (error) {
      throw GoogleDriveException(describeGoogleError(error));
    }
  }

  /// Runs an authorized JSON request and retries it once with a fresh token on 401.
  Future<http.Response> _authorized(
    Future<http.Response> Function(String token) request,
  ) async {
    var response = await request(await _accessToken());
    if (response.statusCode == 401)
      response = await request(await _accessToken(forceRefresh: true));
    return response;
  }

  Future<List<DriveFolder>> listFolders(String? parentId) async {
    final parent = parentId == null ? 'root' : parentId;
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
        if (pageToken != null) 'pageToken': pageToken,
      });
      final response = await _authorized(
        (token) => http.get(uri, headers: {'Authorization': 'Bearer $token'}),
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
        if (pageToken != null) 'pageToken': pageToken,
      });
      final response = await _authorized(
        (token) => http.get(uri, headers: {'Authorization': 'Bearer $token'}),
      );
      final data = _decodeResponse(response);
      for (final item in data['files'] as List<dynamic>? ?? const []) {
        if (item is! Map<String, dynamic> ||
            item['id'] is! String ||
            item['name'] is! String)
          continue;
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
        if (pageToken != null) 'pageToken': pageToken,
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
        final body = await response.stream.bytesToString();
        throw HttpException(
          'Drive no pudo descargar el archivo (${response.statusCode}): $body',
        );
      }
      final sink = partial.openWrite();
      try {
        await response.stream.pipe(sink);
      } catch (_) {
        await sink.close();
        rethrow;
      }
      if (await partial.length() <= 0)
        throw const FileSystemException('Drive devolvió un archivo vacío.');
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
      throw HttpException(
        'Drive no pudo leer los metadatos (${response.statusCode}): ${response.body}',
      );
    }
    return response.body;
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
        throw GoogleDriveException(
          describeDriveHttpError(
            response.statusCode,
            response.reasonPhrase ?? '',
          ),
          statusCode: response.statusCode,
        );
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
        image.bodyBytes.isEmpty)
      return null;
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
    if (data['id'] is! String)
      throw const FormatException(
        'Drive no devolvió el identificador de la carpeta.',
      );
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

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final body = response.body;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GoogleDriveException(
        describeDriveHttpError(
          response.statusCode,
          body.isEmpty ? (response.reasonPhrase ?? '') : body,
        ),
        statusCode: response.statusCode,
      );
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>)
      throw const FormatException('Respuesta inesperada de Google Drive.');
    return decoded;
  }
}

class GoogleDriveException implements Exception {
  const GoogleDriveException(this.message, {this.statusCode});
  final String message;

  /// HTTP status of the failed Drive call, when there was one.
  final int? statusCode;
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
