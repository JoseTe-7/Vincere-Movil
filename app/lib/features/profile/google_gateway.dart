import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/google_config.dart';
import 'cloud_auth.dart';

/// Android/iOS id of the OAuth client of type "Web application" (`serverClientId`).
const kGoogleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

/// The few things [CloudAuth] needs from `google_sign_in`, so tests can fake them.
abstract class GoogleGateway {
  bool get isConfigured;

  /// Web: tokens can only be asked for from a user gesture and are kept in memory for an hour.
  bool get requiresGesture;

  /// The plugin holds the account object, so tokens are bound to it.
  bool get hasUser;

  /// Accounts signed in by the plugin, including through Google's own web button.
  Stream<CloudAccount> get signIns;

  Future<void> initialize();

  /// Lightweight restore of a previous session. Not used on web (it would show One Tap).
  Future<CloudAccount?> restore();
  Future<CloudAccount> authenticate(List<String> scopeHint);

  /// A token available without any UI, or null.
  Future<String?> cachedToken(List<String> scopes);

  /// May open the consent screen.
  Future<String> requestToken(List<String> scopes);
  Future<void> clearToken(String token);
  Future<void> signOut();
}

class PluginGoogleGateway implements GoogleGateway {
  GoogleSignIn get _google => GoogleSignIn.instance;
  GoogleSignInAccount? _user;
  Future<void>? _initialized;

  @override
  bool get isConfigured => (kIsWeb ? kGoogleWebClientId : kGoogleServerClientId).trim() != '';

  @override
  bool get requiresGesture => kIsWeb;

  @override
  bool get hasUser => _user != null;

  @override
  Stream<CloudAccount> get signIns => _google.authenticationEvents
      .where((event) => event is GoogleSignInAuthenticationEventSignIn)
      .map((event) => _keep((event as GoogleSignInAuthenticationEventSignIn).user));

  CloudAccount _keep(GoogleSignInAccount user) {
    _user = user;
    return CloudAccount(id: user.id, email: user.email, displayName: user.displayName, photoUrl: user.photoUrl);
  }

  // `initialize` must run exactly once, so its future is kept even if the caller times out.
  // Web rejects `serverClientId`.
  @override
  Future<void> initialize() => _initialized ??= kIsWeb
      ? _google.initialize(clientId: kGoogleWebClientId.trim())
      : _google.initialize(serverClientId: kGoogleServerClientId.trim());

  @override
  Future<CloudAccount?> restore() async {
    final user = await _google.attemptLightweightAuthentication();
    return user == null ? null : _keep(user);
  }

  @override
  Future<CloudAccount> authenticate(List<String> scopeHint) async =>
      _keep(await _google.authenticate(scopeHint: scopeHint));

  GoogleSignInAuthorizationClient get _authorization => _user?.authorizationClient ?? _google.authorizationClient;

  @override
  Future<String?> cachedToken(List<String> scopes) async =>
      (await _authorization.authorizationForScopes(scopes))?.accessToken;

  @override
  Future<String> requestToken(List<String> scopes) async => (await _authorization.authorizeScopes(scopes)).accessToken;

  @override
  Future<void> clearToken(String token) => _authorization.clearAuthorizationToken(accessToken: token);

  @override
  Future<void> signOut() async {
    _user = null;
    await _google.signOut();
  }
}
