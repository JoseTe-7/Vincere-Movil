import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loaded once in `main` and injected with an override.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// Retries the start after a degraded one; null after a normal start.
final degradedRetryProvider = Provider<VoidCallback?>((_) => null);

SharedPreferences? _memoryOnly;

/// Degraded start: [appPreferences] gives [prefs] instead of the device store. Null restores it.
void useMemoryPreferences(SharedPreferences? prefs) => _memoryOnly = prefs;

/// The preferences for code without a `ref`. Use it instead of `SharedPreferences.getInstance()`,
/// which would write to the device even after a degraded start.
Future<SharedPreferences> appPreferences() async => _memoryOnly ?? await SharedPreferences.getInstance();
