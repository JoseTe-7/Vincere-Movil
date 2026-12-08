import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences.dart';
import '../viewer/data/viewer_api.dart' show cameraKey;
import 'tagger_ports.dart' show taggerSecretParam;
import '../viewer/viewer_providers.dart' show viewerSetupProvider;


final _secretShape = RegExp(r'^[0-9a-f]{32}$');

/// The multi-tagger secret in a scanned or pasted Camera link, or null.
String? parseTaggerSecret(String raw) {
  final secret = Uri.tryParse(raw.trim())?.queryParameters[taggerSecretParam];
  return secret != null && _secretShape.hasMatch(secret) ? secret : null;
}

String taggerSecretPrefsKey(Uri base) => 'multitag.secret.${cameraKey(base)}';

/// Secret of the QR just scanned, handed from the scan page to the connection setup (like the
/// remote part of the QR).
class ScannedTaggerSecret extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? secret) => state = secret;
}

final scannedTaggerSecretProvider = NotifierProvider<ScannedTaggerSecret, String?>(ScannedTaggerSecret.new);

/// The secret this Viewer holds for the Camera it is paired with; null when it scanned no QR
/// (it can watch and save clips as before, but not join the tagging team).
class TaggerKeyNotifier extends Notifier<String?> {
  @override
  String? build() {
    final base = ref.watch(viewerSetupProvider.select((s) => s.base));
    if (base == null) return null;
    return ref.watch(sharedPreferencesProvider).getString(taggerSecretPrefsKey(base));
  }

  /// Stores [secret] for the current Camera (null forgets it).
  Future<void> set(String? secret) async {
    final base = ref.read(viewerSetupProvider).base;
    if (base == null) return;
    final prefs = ref.read(sharedPreferencesProvider);
    if (secret == null) {
      await prefs.remove(taggerSecretPrefsKey(base));
    } else {
      await prefs.setString(taggerSecretPrefsKey(base), secret);
    }
    if (ref.mounted) state = secret;
  }
}

final taggerKeyProvider = NotifierProvider.autoDispose<TaggerKeyNotifier, String?>(TaggerKeyNotifier.new);
