import 'dart:async';
import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_auth.dart';
import 'google_drive_service.dart';
import 'google_gateway.dart';

/// [CloudAuth] over Google Sign-In. It persists who the user is (id, e-mail, name, photo) and
/// which level they granted, never a token.
class GoogleCloudAuth implements CloudAuth {
  GoogleCloudAuth({
    required GoogleGateway gateway,
    required SharedPreferences prefs,
    http.Client Function()? clientFactory,
    this.initTimeout = const Duration(seconds: 15),
  }) : _gateway = gateway,
       _prefs = prefs,
       _clientFactory = clientFactory ?? http.Client.new {
    final id = prefs.getString(idKey);
    final email = prefs.getString(emailKey);
    if (id != null && email != null) {
      _state = CloudAuthState(
        status: CloudAuthStatus.needsAuthorization,
        account: CloudAccount(
          id: id,
          email: email,
          displayName: prefs.getString(nameKey),
          photoUrl: prefs.getString(photoKey),
        ),
        granted: {
          if (prefs.getBool(appFilesKey) ?? false) DriveAccess.appFiles,
          if (prefs.getBool(fullDriveKey) ?? false) DriveAccess.fullDrive,
        },
      );
    }
    // Errors (a dismissed web prompt) are not sign-ins: nothing to do with them.
    _events = gateway.signIns.listen((account) => unawaited(_onSignIn(account)), onError: (_) {});
  }

  static const idKey = 'cloud.account.id';
  static const emailKey = 'cloud.account.email';
  static const nameKey = 'cloud.account.displayName';
  static const photoKey = 'cloud.account.photoUrl';
  static const appFilesKey = 'cloud.account.appFiles';
  static const fullDriveKey = 'cloud.account.fullDrive';

  /// Set on sign-out, so [probe] does not sign the user back in.
  static const signedOutKey = 'cloud.signedOut';

  static const _scopes = {
    DriveAccess.appFiles: 'https://www.googleapis.com/auth/drive.file',
    DriveAccess.fullDrive: googleDriveScope,
  };

  final GoogleGateway _gateway;
  final SharedPreferences _prefs;
  final http.Client Function() _clientFactory;
  final Duration initTimeout;
  late final StreamSubscription<CloudAccount> _events;
  final _changes = StreamController<CloudAuthState>.broadcast();

  var _state = const CloudAuthState(status: CloudAuthStatus.signedOut);
  Future<void>? _restoring;
  final _authorizing = <DriveAccess, Future<void>>{};
  final _fetching = <(DriveAccess, bool), Future<String>>{};

  @override
  CloudAuthState get state => _state;

  @override
  Stream<CloudAuthState> get changes => _changes.stream;

  void dispose() {
    _events.cancel();
    _changes.close();
  }

  void _emit(CloudAuthStatus status, {Set<DriveAccess>? granted}) {
    final next = CloudAuthState(status: status, account: _state.account, granted: granted ?? _state.granted);
    if (next == _state) return;
    _state = next;
    if (!_changes.isClosed) _changes.add(next);
  }

  /// Loads Google's SDK. Throws [CloudAuthException] when this build or network cannot.
  Future<void> ensureReady() async {
    if (!_gateway.isConfigured) {
      throw const CloudAuthException(
        CloudAuthError.notConfigured,
        'Falta el ID de cliente OAuth de Google en esta compilación (GOOGLE_SERVER_CLIENT_ID en móvil, '
        'GOOGLE_WEB_CLIENT_ID en web).',
      );
    }
    try {
      await _gateway.initialize().timeout(initTimeout);
    } catch (error) {
      throw CloudAuthException(CloudAuthError.unavailable, 'No se pudo cargar el acceso de Google: $error');
    }
  }

  @override
  Future<void> restore() => _restoring ??= _restore().whenComplete(() => _restoring = null);

  Future<void> _restore() async {
    if (!_gateway.isConfigured) return;
    try {
      await ensureReady();
      // Web: only who the user was; a token needs their tap.
      if (_gateway.requiresGesture) return;
      if (_state.account == null) return await _restorePreviousConnection();
      await _restoreUser();
    } catch (_) {
      // Restoring never fails loudly; the next gesture reports what is wrong.
    }
  }

  /// Mobile: installs that connected Drive before the account was persisted. Nothing with UI runs
  /// unless a token is already there, which only happens when this app was allowed into Drive; the
  /// lightweight restore then picks that account up by itself. When it cannot, the state stays
  /// signed out with [CloudAuthState.granted] filled, so the UI offers to connect.
  Future<void> _restorePreviousConnection() async {
    if (_prefs.getBool(signedOutKey) ?? false) return;
    if (await _gateway.cachedToken([_scopes[DriveAccess.fullDrive]!]) == null &&
        await _gateway.cachedToken([_scopes[DriveAccess.appFiles]!]) == null) {
      return;
    }
    try {
      await _restoreUser();
    } finally {
      if (_state.account == null) _emit(CloudAuthStatus.signedOut, granted: const {DriveAccess.appFiles});
    }
  }

  /// Mobile: looks for a session made before the account was persisted (what the app has always
  /// done when opening the Profile page). May show Android's account sheet.
  Future<void> probe() async {
    if (_gateway.requiresGesture || _state.account != null || !_gateway.isConfigured) return;
    if (_prefs.getBool(signedOutKey) ?? false) return;
    try {
      await ensureReady();
      await _restoreUser();
    } catch (_) {}
  }

  Future<void> _restoreUser() async {
    if (_gateway.hasUser) return _checkSilently();
    final account = await _gateway.restore();
    if (account != null) await _onSignIn(account);
  }

  Future<void> _onSignIn(CloudAccount account) async {
    final same = _state.account?.id == account.id;
    // Published before the writes: the plugin reports one sign-in twice (result and event).
    final next = CloudAuthState(
      status: same && _state.status == CloudAuthStatus.ready ? _state.status : CloudAuthStatus.needsAuthorization,
      account: account,
      granted: same ? _state.granted : const {},
    );
    if (next != _state) {
      _state = next;
      if (!_changes.isClosed) _changes.add(next);
    }
    if (!same) {
      await _prefs.remove(appFilesKey);
      await _prefs.remove(fullDriveKey);
    }
    await _prefs.remove(signedOutKey);
    await _prefs.setString(idKey, account.id);
    await _prefs.setString(emailKey, account.email);
    await _setOrRemove(nameKey, account.displayName);
    await _setOrRemove(photoKey, account.photoUrl);
    await _checkSilently();
  }

  Future<void> _setOrRemove(String key, String? value) =>
      value == null || value.isEmpty ? _prefs.remove(key) : _prefs.setString(key, value);

  /// Tokens can be asked for silently. On web the plugin only knows the account after its button,
  /// but its token cache is still ours: it only ever holds grants verified by [_verify].
  bool get _canAskSilently => _gateway.requiresGesture || _gateway.hasUser;

  /// Levels able to serve [access]: a full grant also serves [DriveAccess.appFiles].
  List<DriveAccess> _serving(DriveAccess access) => switch (access) {
    DriveAccess.fullDrive => const [DriveAccess.fullDrive],
    DriveAccess.appFiles => _state.granted.contains(DriveAccess.fullDrive)
        ? const [DriveAccess.fullDrive, DriveAccess.appFiles]
        : const [DriveAccess.appFiles, DriveAccess.fullDrive],
  };

  Future<String?> _silentToken(DriveAccess access) async {
    for (final level in _serving(access)) {
      final token = await _gateway.cachedToken([_scopes[level]!]);
      if (token != null) {
        await _grant(level);
        return token;
      }
    }
    return null;
  }

  Future<void> _checkSilently() async {
    if (!_canAskSilently) return;
    try {
      if (await _silentToken(DriveAccess.appFiles) == null) _emit(CloudAuthStatus.needsAuthorization);
    } catch (_) {
      _emit(CloudAuthStatus.needsAuthorization);
    }
  }

  Future<void> _grant(DriveAccess level) async {
    await _prefs.setBool(appFilesKey, true);
    if (level == DriveAccess.fullDrive) await _prefs.setBool(fullDriveKey, true);
    _emit(CloudAuthStatus.ready, granted: {..._state.granted, DriveAccess.appFiles, level});
  }

  @override
  Future<void> signIn() async {
    await ensureReady();
    if (_gateway.requiresGesture) {
      throw const CloudAuthException(CloudAuthError.failed, 'En la web se inicia sesión con el botón de Google.');
    }
    await _guard(() async => _onSignIn(await _gateway.authenticate([_scopes[DriveAccess.appFiles]!])));
    await authorize(DriveAccess.appFiles);
  }

  @override
  Future<void> authorize(DriveAccess access) =>
      // Block bodies: `remove` returns the very future being completed, and awaiting it would hang.
      _authorizing[access] ??= _authorize(access).whenComplete(() {
        _authorizing.remove(access);
      });

  Future<void> _authorize(DriveAccess access) async {
    await ensureReady();
    await _guard(() async {
      if (_gateway.requiresGesture) {
        if (_state.account == null) throw _needsSignIn;
      } else {
        if (!_gateway.hasUser) await _restoreUser();
        if (!_gateway.hasUser) await _onSignIn(await _gateway.authenticate([_scopes[access]!]));
      }
      // Already granted (Android keeps what it gave before): no consent screen.
      if (await _silentToken(access) != null) return;
      // Resuming asks for the level the user had, so the club keeps working.
      final level = _state.granted.contains(DriveAccess.fullDrive) ? DriveAccess.fullDrive : access;
      final token = await _gateway.requestToken([_scopes[level]!]);
      await _verify(token);
      await _grant(level);
    });
  }

  /// The user can untick Drive on the consent screen, pick another account in the web popup or hit
  /// a disabled API: one cheap call catches the three before anything is marked as granted.
  Future<void> _verify(String token) async {
    final client = _clientFactory();
    try {
      final response = await client.get(
        Uri.https('www.googleapis.com', '/drive/v3/about', {'fields': 'user(emailAddress)'}),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await _gateway.clearToken(token);
        throw CloudAuthException(
          CloudAuthError.driveRejected,
          describeDriveHttpError(response.statusCode, response.body),
        );
      }
      final body = jsonDecode(response.body);
      final user = body is Map ? body['user'] : null;
      final email = user is Map ? user['emailAddress'] as String? : null;
      final expected = _state.account?.email;
      if (email != null && expected != null && email.toLowerCase() != expected.toLowerCase()) {
        await _gateway.clearToken(token);
        throw CloudAuthException(
          CloudAuthError.accountMismatch,
          'Has autorizado $email, pero la sesión es de $expected. Cierra sesión para cambiar de cuenta.',
          email: email,
        );
      }
    } finally {
      client.close();
    }
  }

  static const _needsSignIn = CloudAuthException(
    CloudAuthError.needsSignIn,
    'Conecta Google Drive desde Perfil.',
  );

  static const _needsAuthorization = CloudAuthException(
    CloudAuthError.needsAuthorization,
    'El permiso de Google Drive ha caducado o no se ha concedido. Vuelve a permitirlo desde Perfil.',
  );

  @override
  Future<String> accessToken(DriveAccess access, {bool forceRefresh = false}) {
    final key = (access, forceRefresh);
    return _fetching[key] ??= _fetch(access, forceRefresh).whenComplete(() {
      _fetching.remove(key);
    });
  }

  Future<String> _fetch(DriveAccess access, bool forceRefresh) async {
    await ensureReady();
    return _guard(() async {
      if (_state.account == null) await restore();
      if (_state.account == null) throw _needsSignIn;
      if (!_gateway.requiresGesture && !_gateway.hasUser) await _restoreUser();
      if (_canAskSilently) {
        if (forceRefresh) {
          // Drive rejected the token: evict it, or the SDK may hand back the same one.
          for (final level in _serving(access)) {
            final stale = await _gateway.cachedToken([_scopes[level]!]);
            if (stale != null) await _gateway.clearToken(stale);
          }
        }
        final token = await _silentToken(access);
        if (token != null) return token;
      }
      // A missing upgrade to full access does not pause what already works.
      if (access != DriveAccess.fullDrive || _state.granted.contains(DriveAccess.fullDrive)) {
        _emit(CloudAuthStatus.needsAuthorization);
      }
      throw _needsAuthorization;
    });
  }

  @override
  Future<void> signOut() async {
    try {
      await ensureReady();
      if (_canAskSilently) {
        for (final scope in _scopes.values) {
          final token = await _gateway.cachedToken([scope]);
          if (token != null) await _gateway.clearToken(token);
        }
      }
    } catch (_) {
      // Signing out must complete even if Google already revoked or forgot the token.
    }
    try {
      await ensureReady();
      await _gateway.signOut();
    } catch (_) {}
    for (final key in [idKey, emailKey, nameKey, photoKey, appFilesKey, fullDriveKey]) {
      await _prefs.remove(key);
    }
    await _prefs.setBool(signedOutKey, true);
    _state = const CloudAuthState(status: CloudAuthStatus.signedOut);
    if (!_changes.isClosed) _changes.add(_state);
  }

  /// Turns plugin failures into [CloudAuthException].
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on CloudAuthException {
      rethrow;
    } on GoogleSignInException catch (error) {
      final denied = '$error'.toLowerCase().contains('access_denied');
      throw CloudAuthException(
        denied
            ? CloudAuthError.accessDenied
            : switch (error.code) {
                GoogleSignInExceptionCode.canceled => CloudAuthError.canceled,
                GoogleSignInExceptionCode.uiUnavailable =>
                  _gateway.requiresGesture ? CloudAuthError.popupBlocked : CloudAuthError.failed,
                _ => CloudAuthError.failed,
              },
        describeGoogleError(error),
      );
    } catch (error) {
      throw CloudAuthException(CloudAuthError.failed, describeGoogleError(error));
    }
  }
}
