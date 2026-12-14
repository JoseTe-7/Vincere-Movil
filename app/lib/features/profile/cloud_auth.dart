import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/build_flavor.dart';
import '../../core/google_config.dart';
import '../../core/preferences.dart';
import 'google_cloud_auth.dart';
import 'google_gateway.dart';

/// Drive permission level, asked for incrementally: [appFiles] (`drive.file`) when connecting,
/// [fullDrive] (`drive`) only when turning on the club or importing.
enum DriveAccess { appFiles, fullDrive }

/// [unavailable]: this build or platform has no cloud sign-in. [needsAuthorization]: signed in,
/// but a token needs a user gesture.
enum CloudAuthStatus { unavailable, signedOut, needsAuthorization, ready }

@immutable
class CloudAccount {
  const CloudAccount({required this.id, required this.email, this.displayName, this.photoUrl});

  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;

  @override
  bool operator ==(Object other) =>
      other is CloudAccount &&
      other.id == id &&
      other.email == email &&
      other.displayName == displayName &&
      other.photoUrl == photoUrl;

  @override
  int get hashCode => Object.hash(id, email, displayName, photoUrl);
}

@immutable
class CloudAuthState {
  const CloudAuthState({this.status = CloudAuthStatus.unavailable, this.account, this.granted = const {}});

  final CloudAuthStatus status;
  final CloudAccount? account;

  /// Levels the user has granted. With [CloudAuthStatus.needsAuthorization] these are the ones to
  /// resume (the token expired or the page was reloaded); empty means Drive was never allowed.
  /// Non-empty with [CloudAuthStatus.signedOut]: Drive was connected before, but the account could
  /// not be restored silently.
  final Set<DriveAccess> granted;

  @override
  bool operator ==(Object other) =>
      other is CloudAuthState && other.status == status && other.account == account && setEquals(other.granted, granted);

  @override
  int get hashCode => Object.hash(status, account, Object.hashAllUnordered(granted));
}

enum CloudAuthError {
  notConfigured,
  needsSignIn,
  needsAuthorization,
  canceled,
  popupBlocked,
  accessDenied,
  accountMismatch,
  unavailable,
  driveRejected,
  failed,
}

/// What [CloudAuth] throws. [message] is the diagnostic text (Spanish, like the Drive errors); the
/// UI picks its wording from [code].
class CloudAuthException implements Exception {
  const CloudAuthException(this.code, this.message, {this.email});

  final CloudAuthError code;
  final String message;

  /// The other account the user picked, for [CloudAuthError.accountMismatch].
  final String? email;

  /// A tap (sign in, "allow Drive", "resume") can fix it.
  bool get needsGesture => code == CloudAuthError.needsSignIn || code == CloudAuthError.needsAuthorization;

  @override
  String toString() => message;
}

abstract class CloudAuth {
  CloudAuthState get state;
  Stream<CloudAuthState> get changes;

  /// Restores the last account without any UI.
  Future<void> restore();

  /// Must be called from a user gesture.
  Future<void> signIn();

  /// Must be called from a user gesture.
  Future<void> authorize(DriveAccess access);

  /// Never opens UI by itself. Tokens are never persisted in preferences.
  Future<String> accessToken(DriveAccess access, {bool forceRefresh = false});
  Future<void> signOut();
}

/// For builds without cloud: the LAN Viewer and a web build without `GOOGLE_WEB_CLIENT_ID`.
class DisabledCloudAuth implements CloudAuth {
  const DisabledCloudAuth();

  @override
  CloudAuthState get state => const CloudAuthState();

  @override
  Stream<CloudAuthState> get changes => const Stream.empty();

  @override
  Future<void> restore() async {}

  @override
  Future<void> signIn() async => throw UnsupportedError('Cloud sign-in is not available.');

  @override
  Future<void> authorize(DriveAccess access) async => throw UnsupportedError('Cloud sign-in is not available.');

  @override
  Future<String> accessToken(DriveAccess access, {bool forceRefresh = false}) async =>
      throw UnsupportedError('Cloud sign-in is not available.');

  @override
  Future<void> signOut() async {}
}

bool get _platformHasGoogle =>
    kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

final cloudAuthProvider = Provider<CloudAuth>((ref) {
  // Compile-time constants first, so the LAN bundle drops the whole implementation.
  if (kIsLanViewer) return const DisabledCloudAuth();
  if (kIsWeb && kGoogleWebClientId == '') return const DisabledCloudAuth();
  if (!_platformHasGoogle) return const DisabledCloudAuth();
  final auth = GoogleCloudAuth(gateway: PluginGoogleGateway(), prefs: ref.watch(sharedPreferencesProvider));
  ref.onDispose(auth.dispose);
  unawaited(auth.restore());
  return auth;
});

/// The current state, then every change.
final cloudAuthStateProvider = StreamProvider<CloudAuthState>((ref) {
  final auth = ref.watch(cloudAuthProvider);
  // Subscribed before reading the state, so no change can slip in between.
  return Stream.multi((listener) {
    final subscription = auth.changes.listen(listener.add);
    listener.add(auth.state);
    listener.onCancel = subscription.cancel;
  });
});
