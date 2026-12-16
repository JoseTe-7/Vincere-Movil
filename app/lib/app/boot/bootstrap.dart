import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/initial_data.dart';
import 'memory_preferences.dart';

/// Longest the start waits for the stored data before going on without it.
const kBootDeadline = Duration(milliseconds: 3500);

/// What the app starts with. [degraded] means [prefs] is an empty in-memory store: the library and
/// sync must stay off so nothing stored gets replaced.
typedef BootResult = ({SharedPreferences prefs, bool degraded});

/// The stored preferences with the first-run data in place. Once [cancelled] says so, nothing else
/// is written.
Future<SharedPreferences> loadStoredPreferences({
  Future<SharedPreferences> Function() open = SharedPreferences.getInstance,
  bool Function()? cancelled,
}) async {
  final prefs = await open();
  await seedInitialPreferencesData(prefs, cancelled: cancelled);
  return prefs;
}

/// Loads what the app needs before its first screen. Never throws and never takes longer than
/// [deadline]; a load that finishes later is ignored and seeds nothing. [load] replaces the default
/// one, which reads the store given by [open].
Future<BootResult> bootstrap({
  Future<SharedPreferences> Function()? load,
  Future<SharedPreferences> Function() open = SharedPreferences.getInstance,
  Duration deadline = kBootDeadline,
}) async {
  var abandoned = false;
  try {
    final pending = load != null ? load() : loadStoredPreferences(open: open, cancelled: () => abandoned);
    return (prefs: await pending.timeout(deadline), degraded: false);
  } catch (error) {
    abandoned = true;
    debugPrint('Starting without the stored data: $error');
    return (prefs: MemoryPreferences(), degraded: true);
  }
}
