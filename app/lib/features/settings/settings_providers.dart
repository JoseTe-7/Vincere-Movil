import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/preferences.dart';
import '../library/library_providers.dart';
import '../viewer/clips/save_presets.dart';
import 'storage_usage.dart';

/// Writes a setting without failing the UI: on web this is localStorage, which can be full or
/// unavailable (private mode), and the in-memory value still applies for this session.
void _persist(Future<bool> write) => unawaited(write.catchError((Object e) {
      debugPrint('Could not save a setting: $e');
      return false;
    }));

/// Save button durations and post-roll (D11), persisted in shared_preferences.
class SavePresetsNotifier extends Notifier<SavePresets> {
  static const defaultKey = 'viewer.save.default';
  static const quickKey = 'viewer.save.quick';
  static const postKey = 'viewer.save.post';

  @override
  SavePresets build() {
    const fallback = SavePresets();
    final prefs = ref.watch(sharedPreferencesProvider);
    final def = prefs.getInt(defaultKey);
    final quick = _validQuick(prefs.getStringList(quickKey)?.map(int.tryParse).nonNulls);
    final post = prefs.getInt(postKey);
    return SavePresets(
      defaultSeconds: SavePresets.durationOptions.contains(def) ? def! : fallback.defaultSeconds,
      quickSeconds: quick ?? fallback.quickSeconds,
      postSeconds: post != null && post >= 0 && post <= SavePresets.maxPostSeconds ? post : fallback.postSeconds,
    );
  }

  void setDefault(int seconds) {
    if (!SavePresets.durationOptions.contains(seconds)) return;
    state = state.copyWith(defaultSeconds: seconds);
    _persist(ref.read(sharedPreferencesProvider).setInt(defaultKey, seconds));
  }

  /// Adds or removes a quick chip. At least one and at most [SavePresets.maxQuick] stay selected.
  void toggleQuick(int seconds) {
    final current = state.quickSeconds;
    final next = _validQuick(current.contains(seconds) ? current.where((s) => s != seconds) : [...current, seconds]);
    if (next == null) return;
    state = state.copyWith(quickSeconds: next);
    _persist(ref.read(sharedPreferencesProvider).setStringList(quickKey, [for (final s in next) '$s']));
  }

  void setPost(int seconds) {
    if (seconds < 0 || seconds > SavePresets.maxPostSeconds) return;
    state = state.copyWith(postSeconds: seconds);
    _persist(ref.read(sharedPreferencesProvider).setInt(postKey, seconds));
  }

  /// Sorted and deduplicated, or null when empty, too long or holding an unknown duration.
  static List<int>? _validQuick(Iterable<int>? values) {
    if (values == null) return null;
    final list = values.toSet().toList()..sort();
    if (list.isEmpty || list.length > SavePresets.maxQuick) return null;
    return list.every(SavePresets.durationOptions.contains) ? List.unmodifiable(list) : null;
  }
}

final savePresetsProvider = NotifierProvider<SavePresetsNotifier, SavePresets>(SavePresetsNotifier.new);

/// Chosen appearance (Light / Dark / Vincere blue / System) plus an optional custom accent.
@immutable
class AppearanceSettings {
  const AppearanceSettings({this.style = AppearanceStyle.vincere, this.accent});

  final AppearanceStyle style;

  /// ARGB of the user's accent colour; null keeps each appearance's own brand accent.
  final int? accent;

  Color? get accentColor => accent == null ? null : Color(accent!);

  AppearanceSettings copyWith({AppearanceStyle? style, int? accent, bool clearAccent = false}) =>
      AppearanceSettings(style: style ?? this.style, accent: clearAccent ? null : (accent ?? this.accent));

  @override
  bool operator ==(Object other) =>
      other is AppearanceSettings && other.style == style && other.accent == accent;

  @override
  int get hashCode => Object.hash(style, accent);
}

/// Appearance defaults to the classic Vincere blue (the identity of the app since D20) and is
/// persisted in shared_preferences. Installs that only know the old `app.theme` key keep their
/// look: dark → Vincere blue, light → Light, system → System.
class AppearanceNotifier extends Notifier<AppearanceSettings> {
  static const styleKey = 'app.appearance';
  static const accentKey = 'app.accent';

  /// Key written by builds before the appearance picker (a [ThemeMode] name).
  static const legacyThemeKey = 'app.theme';

  @override
  AppearanceSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored = AppearanceStyle.values.asNameMap()[prefs.getString(styleKey)];
    final style = stored ??
        switch (prefs.getString(legacyThemeKey)) {
          'light' => AppearanceStyle.light,
          'system' => AppearanceStyle.system,
          _ => AppearanceStyle.vincere,
        };
    return AppearanceSettings(style: style, accent: prefs.getInt(accentKey));
  }

  void setStyle(AppearanceStyle style) {
    state = state.copyWith(style: style);
    _persist(ref.read(sharedPreferencesProvider).setString(styleKey, style.name));
  }

  /// A null [color] restores the built-in accent of the active appearance.
  void setAccent(Color? color) {
    final prefs = ref.read(sharedPreferencesProvider);
    if (color == null) {
      state = state.copyWith(clearAccent: true);
      _persist(prefs.remove(accentKey));
    } else {
      final argb = color.toARGB32() | 0xFF000000;
      state = state.copyWith(accent: argb);
      _persist(prefs.setInt(accentKey, argb));
    }
  }
}

final appearanceProvider = NotifierProvider<AppearanceNotifier, AppearanceSettings>(AppearanceNotifier.new);

/// Material brightness mode derived from the chosen appearance.
final themeModeProvider = Provider<ThemeMode>((ref) => switch (ref.watch(appearanceProvider).style) {
      AppearanceStyle.system => ThemeMode.system,
      AppearanceStyle.light => ThemeMode.light,
      AppearanceStyle.dark || AppearanceStyle.vincere => ThemeMode.dark,
    });

/// Spanish is the first-run default. The explicit `system` value keeps that choice distinct from
/// an unset preference, so selecting System continues to follow the OS after an app restart.
class LocaleNotifier extends Notifier<Locale?> {
  static const storageKey = 'app.locale';
  static const systemValue = 'system';
  static const supported = ['es', 'en'];

  @override
  Locale? build() {
    final code = ref.watch(sharedPreferencesProvider).getString(storageKey);
    if (code == systemValue) return null;
    // VincereHandball is Spanish-first: do not inherit an English system language on first launch.
    // A user can still choose System or English explicitly in Settings.
    return supported.contains(code) ? Locale(code!) : const Locale('es');
  }

  void set(Locale? locale) {
    final code = locale?.languageCode;
    if (code != null && !supported.contains(code)) return;
    state = code == null ? null : Locale(code);
    final prefs = ref.read(sharedPreferencesProvider);
    _persist(prefs.setString(storageKey, code ?? systemValue));
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(LocaleNotifier.new);

/// Default library presentation (true = grid, false = list), shared by every session.
class LibraryGridViewNotifier extends Notifier<bool> {
  static const storageKey = 'library.view.grid';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(storageKey) ?? true;

  void set(bool value) {
    state = value;
    _persist(ref.read(sharedPreferencesProvider).setBool(storageKey, value));
  }
}

final libraryGridViewProvider = NotifierProvider<LibraryGridViewNotifier, bool>(
  LibraryGridViewNotifier.new,
);

/// Default clip order in each library session.
enum LibraryClipSortOrder { newest, oldest, title }

class LibraryClipSortNotifier extends Notifier<LibraryClipSortOrder> {
  static const storageKey = 'library.clips.sort';

  @override
  LibraryClipSortOrder build() => LibraryClipSortOrder.values.asNameMap()[
        ref.watch(sharedPreferencesProvider).getString(storageKey)
      ] ?? LibraryClipSortOrder.newest;

  void set(LibraryClipSortOrder value) {
    state = value;
    _persist(ref.read(sharedPreferencesProvider).setString(storageKey, value.name));
  }
}

final libraryClipSortProvider = NotifierProvider<LibraryClipSortNotifier, LibraryClipSortOrder>(
  LibraryClipSortNotifier.new,
);

/// Space taken by the clips in the library; null without one (web keeps clips in memory, D15).
/// Read again each time the Settings screen opens.
final storageUsageProvider = FutureProvider.autoDispose<StorageUsage?>((ref) async {
  if (!ref.watch(libraryEnabledProvider)) return null;
  final (bytes, clips) = await ref.watch(libraryDatabaseProvider).usage();
  return StorageUsage(bytes: bytes, clips: clips);
});
