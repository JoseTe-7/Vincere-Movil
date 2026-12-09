import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences.dart';

/// Profile photo stored by the profile page as base64 in SharedPreferences.
///
/// Read once when first watched. Whoever changes the photo should call [ProfilePhotoNotifier.reload]
/// (or [ProfilePhotoNotifier.save] / [ProfilePhotoNotifier.clear]) so the navigation panel refreshes.
class ProfilePhotoNotifier extends Notifier<Uint8List?> {
  static const prefsKey = 'profile.photoBase64';

  @override
  Uint8List? build() => _read();

  Uint8List? _read() {
    final raw = ref.read(sharedPreferencesProvider).getString(prefsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  void reload() => state = _read();

  Future<void> save(Uint8List bytes) async {
    await ref.read(sharedPreferencesProvider).setString(prefsKey, base64Encode(bytes));
    state = bytes;
  }

  Future<void> clear() async {
    await ref.read(sharedPreferencesProvider).remove(prefsKey);
    state = null;
  }
}

final profilePhotoProvider = NotifierProvider<ProfilePhotoNotifier, Uint8List?>(ProfilePhotoNotifier.new);
