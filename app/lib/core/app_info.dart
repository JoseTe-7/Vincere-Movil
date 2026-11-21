import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Identity of the installed build as Google Sign-In sees it on Android: package name and the
/// SHA-1 / SHA-256 of the signing certificate. Both must match an "Android" OAuth client of the
/// Google Cloud project, or sign-in fails for everyone except the build that was registered.
@immutable
class AppIdentity {
  const AppIdentity({
    required this.packageName,
    required this.versionName,
    required this.versionCode,
    required this.sdk,
    required this.sha1,
    required this.sha256,
  });

  final String packageName;
  final String versionName;
  final int versionCode;
  final int sdk;

  /// One entry per signing certificate (normally one).
  final List<String> sha1;
  final List<String> sha256;

  static const _channel = MethodChannel('vincerehandball/app_info');

  /// Null off Android or when the platform side is missing.
  static Future<AppIdentity?> load() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('info');
      if (map == null) return null;
      List<String> strings(Object? v) => [for (final e in (v as List<Object?>? ?? const [])) '$e'];
      return AppIdentity(
        packageName: '${map['package']}',
        versionName: '${map['versionName']}',
        versionCode: (map['versionCode'] as num?)?.toInt() ?? 0,
        sdk: (map['sdk'] as num?)?.toInt() ?? 0,
        sha1: strings(map['sha1']),
        sha256: strings(map['sha256']),
      );
    } on PlatformException catch (_) {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Plain-text summary to paste into the Cloud Console or a bug report.
  String report({required bool serverClientIdConfigured}) => [
        'Paquete: $packageName',
        'Versión: $versionName+$versionCode (Android API $sdk)',
        for (final s in sha1) 'SHA-1: $s',
        for (final s in sha256) 'SHA-256: $s',
        'GOOGLE_SERVER_CLIENT_ID incluido en esta compilación: ${serverClientIdConfigured ? 'sí' : 'NO'}',
      ].join('\n');
}
