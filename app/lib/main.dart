import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/capture_wiring.dart';
import 'core/initial_data.dart';
import 'core/preferences.dart';
import 'core/gallery_permissions.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await seedInitialPreferencesData(prefs);
  runApp(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs), captureActivityOverride],
    child: const VincereHandballApp(),
  ));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    requestGalleryPermissionsAtStartup();
  });
}
