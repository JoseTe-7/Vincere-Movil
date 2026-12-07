import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Storage / gallery permissions, split by the Android storage model in force:
///
/// * API 27–28 (Android 8.1 / 9): no scoped storage. Writing to the public Movies folder needs the
///   runtime permission `WRITE_EXTERNAL_STORAGE` (and `READ_EXTERNAL_STORAGE`).
/// * API 29 (Android 10): scoped storage exists, but the `gal` plugin still gates album writes on
///   `WRITE_EXTERNAL_STORAGE`, so the permission must be declared (maxSdkVersion 29) and requested.
/// * API 30–32 (Android 11–12L): saving own media to the gallery needs no permission at all.
///   `READ_EXTERNAL_STORAGE` is only useful to read *other apps'* media and must never block a save.
/// * API 33+ (Android 13+): granular `READ_MEDIA_*` permissions; saving needs none. Android 14+ may
///   grant limited access, which is a usable result and not a denial.
///
/// Before this split, `Permission.storage` was requested on every API <= 32. On API 29 the manifest
/// only declared WRITE_EXTERNAL_STORAGE up to API 28, so the permission could never be granted and
/// every save to the gallery ended as "denied".

int? _cachedSdk;

/// Android API level, or `null` when it cannot be determined / not on Android.
Future<int?> _androidSdk() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  final cached = _cachedSdk;
  if (cached != null) return cached;
  try {
    return _cachedSdk = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
  } catch (error) {
    debugPrint('No se pudo leer la versión de Android: $error');
    return null;
  }
}

/// `permission_handler` only supports one request at a time (a second one fails with "A request for
/// permissions is already running"), and Android shows a single permission dialog at a time.
/// Serializing the app's own requests avoids the startup priming colliding with an export.
Future<void> _permissionQueue = Future<void>.value();

Future<T> _serialized<T>(Future<T> Function() action) {
  final run = _permissionQueue.then((_) => action());
  _permissionQueue = run.then<void>((_) {}, onError: (_) {});
  return run;
}

/// Whether the legacy storage permission is required to write to the shared gallery (API <= 29).
bool _needsLegacyWrite(int sdk) => sdk <= 29;

Future<bool> _requestLegacyStorage() async {
  var status = await Permission.storage.status;
  if (status.isGranted) return true;
  // A permanently denied permission cannot be asked for again; the UI offers the app settings.
  if (status.isPermanentlyDenied) return false;
  status = await Permission.storage.request();
  return status.isGranted;
}

/// Requests whatever the running Android version needs to *save a video to the gallery*.
///
/// Returns `true` when saving can proceed. On Android 11+ no permission is required, so this never
/// prompts and never blocks there. Use this (not [requestGalleryPermissions]) before exporting.
Future<bool> requestGallerySaveAccess() => _serialized(() async {
      final sdk = await _androidSdk();
      if (sdk == null) return true; // iOS / desktop / web: handled by the platform plugin.
      try {
        if (_needsLegacyWrite(sdk)) return await _requestLegacyStorage();
        return true;
      } catch (error) {
        debugPrint('Error solicitando permiso de guardado en galería: $error');
        return false;
      }
    });

/// `true` on Android <= 9/10 (API <= 29), where saving to the gallery needs a runtime permission.
Future<bool> galleryNeedsLegacyStorage() async {
  final sdk = await _androidSdk();
  return sdk != null && _needsLegacyWrite(sdk);
}

/// `true` when saving to the gallery is blocked and only the system settings can unblock it.
Future<bool> isGallerySaveAccessPermanentlyDenied() async {
  final sdk = await _androidSdk();
  if (sdk == null || !_needsLegacyWrite(sdk)) return false;
  try {
    return (await Permission.storage.status).isPermanentlyDenied;
  } catch (_) {
    return false;
  }
}

/// The permission whose status describes gallery access on this device (for the permissions screen),
/// or `null` when the running platform needs none: Android 11–12L and desktop save and pick media
/// without one.
Future<Permission?> galleryPermissionToInspect() async {
  final sdk = await _androidSdk();
  if (sdk == null) return !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS ? Permission.photos : null;
  if (sdk <= 29) return Permission.storage;
  if (sdk <= 32) return null;
  return Permission.photos;
}

/// Snackbar for a denied gallery permission, with a shortcut to the app settings when the system
/// will no longer show the permission dialog.
Future<SnackBar> gallerySaveDeniedSnackBar(String message) async {
  final blocked = await isGallerySaveAccessPermanentlyDenied();
  return SnackBar(
    content: Text(message),
    action: blocked ? SnackBarAction(label: 'Ajustes', onPressed: () => unawaited(openAppSettings())) : null,
  );
}

/// Requests the media-reading permissions appropriate for the Android version (used when picking
/// videos from the gallery and by the startup priming). It does not gate saving: use
/// [requestGallerySaveAccess] for that.
///
/// Android 14+ can grant limited access to user-selected photos/videos; that is a usable result and
/// must not be treated as a denial.
Future<bool> requestGalleryPermissions({bool forVideo = true}) => _serialized(() async {
      final sdk = await _androidSdk();
      if (sdk == null) return true;

      try {
        if (sdk <= 32) {
          if (_needsLegacyWrite(sdk)) return await _requestLegacyStorage();
          // Android 11–12L: reading other apps' media is optional (the system photo picker needs
          // nothing). Ask once, but never turn a refusal into a failure.
          final status = await Permission.storage.status;
          if (!status.isGranted && !status.isPermanentlyDenied) await Permission.storage.request();
          return true;
        }

        final statuses = await [Permission.photos, Permission.videos].request();
        final photos = statuses[Permission.photos];
        final videos = statuses[Permission.videos];
        bool usable(PermissionStatus? status) => status?.isGranted == true || status?.isLimited == true;
        return forVideo ? usable(videos) : (usable(photos) || usable(videos));
      } catch (error) {
        debugPrint('Error solicitando permisos de galería: $error');
        return false;
      }
    });

/// Startup request: primes gallery access before the first gallery/export action.
///
/// On API <= 29 nothing is requested at startup: the capture plugin asks for the camera and storage
/// permissions itself when recording starts, and two overlapping system permission dialogs make the
/// second request fail silently. The export flows ask on demand there.
Future<void> requestGalleryPermissionsAtStartup() async {
  try {
    final sdk = await _androidSdk();
    if (sdk == null || _needsLegacyWrite(sdk)) return;
    await requestGalleryPermissions(forVideo: false);
  } catch (error) {
    debugPrint('No se pudieron solicitar los permisos de galería: $error');
  }
}
