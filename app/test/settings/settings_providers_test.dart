import 'dart:math' as math;

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/settings/settings_page.dart';
import 'package:vincere_handball/features/settings/settings_providers.dart';
import 'package:vincere_handball/features/viewer/clips/save_presets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
  addTearDown(c.dispose);
  return c;
}

/// A fresh container over the same preferences, like the next app start.
ProviderContainer _restart(ProviderContainer c) {
  final prefs = c.read(sharedPreferencesProvider);
  final next = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(next.dispose);
  return next;
}

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('save presets', () {
    test('defaults: 20 s, quick 10/30/60 s, post-roll 2 s', () async {
      final c = await _container();
      expect(c.read(savePresetsProvider), const SavePresets());
    });

    test('changes persist across restarts', () async {
      final c = await _container();
      final n = c.read(savePresetsProvider.notifier);
      n.setDefault(30);
      n.toggleQuick(60);
      n.toggleQuick(5);
      n.setPost(4);
      const expected = SavePresets(defaultSeconds: 30, quickSeconds: [5, 10, 30], postSeconds: 4);
      expect(c.read(savePresetsProvider), expected);
      await pumpEventQueue();
      expect(_restart(c).read(savePresetsProvider), expected);
      final r = expected.request(requestId: 'x', viewerId: 'me');
      expect((r.preSeconds, r.postSeconds), (30.0, 4.0));
    });

    test('quick chips stay between 1 and 3, sorted', () async {
      final c = await _container();
      final n = c.read(savePresetsProvider.notifier);
      n.toggleQuick(15);
      expect(c.read(savePresetsProvider).quickSeconds, [10, 30, 60], reason: 'a 4th is refused');
      n.toggleQuick(10);
      n.toggleQuick(30);
      expect(c.read(savePresetsProvider).quickSeconds, [60]);
      n.toggleQuick(60);
      expect(c.read(savePresetsProvider).quickSeconds, [60], reason: 'the last one stays');
      n.toggleQuick(5);
      expect(c.read(savePresetsProvider).quickSeconds, [5, 60]);
    });

    test('out-of-range values are refused', () async {
      final c = await _container();
      final n = c.read(savePresetsProvider.notifier);
      n.setDefault(90);
      n.setPost(6);
      n.setPost(-1);
      n.toggleQuick(7);
      expect(c.read(savePresetsProvider), const SavePresets());
    });

    test('corrupt stored values fall back to the defaults', () async {
      final c = await _container({
        SavePresetsNotifier.defaultKey: 120,
        SavePresetsNotifier.quickKey: ['10', '20', '30', '60'],
        SavePresetsNotifier.postKey: 9,
      });
      expect(c.read(savePresetsProvider), const SavePresets());
      final c2 = await _container({SavePresetsNotifier.quickKey: ['x', '60', '10', '10']});
      expect(c2.read(savePresetsProvider).quickSeconds, [10, 60]);
    });
  });

  group('appearance', () {
    test('Vincere blue by default, persisted when changed', () async {
      final c = await _container();
      expect(c.read(appearanceProvider).style, AppearanceStyle.vincere);
      expect(c.read(themeModeProvider), ThemeMode.dark);
      c.read(appearanceProvider.notifier).setStyle(AppearanceStyle.light);
      expect(c.read(appearanceProvider).style, AppearanceStyle.light);
      expect(c.read(themeModeProvider), ThemeMode.light);
      await pumpEventQueue();
      expect(_restart(c).read(appearanceProvider).style, AppearanceStyle.light);
    });

    test('each appearance maps to the right Material brightness mode', () async {
      final c = await _container();
      final expected = {
        AppearanceStyle.system: ThemeMode.system,
        AppearanceStyle.light: ThemeMode.light,
        AppearanceStyle.dark: ThemeMode.dark,
        AppearanceStyle.vincere: ThemeMode.dark,
      };
      for (final MapEntry(:key, :value) in expected.entries) {
        c.read(appearanceProvider.notifier).setStyle(key);
        expect(c.read(themeModeProvider), value, reason: key.name);
      }
    });

    test('an unknown stored value means Vincere blue', () async {
      final c = await _container({AppearanceNotifier.styleKey: 'sepia'});
      expect(c.read(appearanceProvider).style, AppearanceStyle.vincere);
    });

    test('installs from before the picker keep their look', () async {
      expect((await _container({AppearanceNotifier.legacyThemeKey: 'dark'})).read(appearanceProvider).style,
          AppearanceStyle.vincere);
      expect((await _container({AppearanceNotifier.legacyThemeKey: 'light'})).read(appearanceProvider).style,
          AppearanceStyle.light);
      expect((await _container({AppearanceNotifier.legacyThemeKey: 'system'})).read(appearanceProvider).style,
          AppearanceStyle.system);
    });

    test('a custom accent is persisted and can be reset to the default', () async {
      final c = await _container();
      expect(c.read(appearanceProvider).accent, isNull);
      c.read(appearanceProvider.notifier).setAccent(const Color(0xFFEC4899));
      expect(c.read(appearanceProvider).accent, 0xFFEC4899);
      await pumpEventQueue();
      final next = _restart(c);
      expect(next.read(appearanceProvider).accent, 0xFFEC4899);
      next.read(appearanceProvider.notifier).setAccent(null);
      expect(next.read(appearanceProvider).accent, isNull);
      await pumpEventQueue();
      expect(_restart(next).read(appearanceProvider).accent, isNull);
    });

    // N10: contrast on the main screen in every appearance, also with every suggested accent.
    for (final (name, build) in <(String, ThemeData Function({Color? accent}))>[
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
      ('vincere', AppTheme.vincere),
    ]) {
      test('$name theme keeps readable contrast for text, buttons and hero cards', () {
        final theme = build();
        final s = theme.colorScheme;
        final palette = theme.extension<VincerePalette>()!;
        for (final background in [s.surface, ...palette.backgroundColors]) {
          expect(_contrast(s.onSurface, background), greaterThanOrEqualTo(7), reason: 'onSurface');
          expect(_contrast(s.onSurfaceVariant, background), greaterThanOrEqualTo(7), reason: 'onSurfaceVariant');
          expect(_contrast(s.primary, background), greaterThanOrEqualTo(4.5), reason: 'primary');
        }
        expect(_contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
        expect(_contrast(s.onSurface, theme.cardTheme.color!), greaterThanOrEqualTo(7));
        expect(_contrast(s.onSurfaceVariant, s.surfaceContainerHighest), greaterThanOrEqualTo(4.5));
        expect(_contrast(s.onSecondaryContainer, s.secondaryContainer), greaterThanOrEqualTo(7));
        for (final hero in palette.heroColors) {
          expect(_contrast(palette.onHero, hero), greaterThanOrEqualTo(7), reason: 'onHero');
          expect(_contrast(palette.onHeroMuted, hero), greaterThanOrEqualTo(4.5), reason: 'onHeroMuted');
        }
      });

      test('$name theme stays readable with every suggested accent', () {
        for (final accent in AppTheme.accentPresets) {
          final s = build(accent: accent).colorScheme;
          expect(_contrast(s.primary, s.surface), greaterThanOrEqualTo(4.5), reason: 'accent $accent');
          expect(_contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5), reason: 'accent $accent');
        }
      });
    }

    test('System follows the OS brightness', () {
      expect(AppTheme.forStyle(AppearanceStyle.system, Brightness.dark).brightness, Brightness.dark);
      expect(AppTheme.forStyle(AppearanceStyle.system, Brightness.light).brightness, Brightness.light);
      expect(AppTheme.forStyle(AppearanceStyle.vincere, Brightness.light).brightness, Brightness.dark);
    });
  });

  group('language', () {
    test('starts in Spanish, persists explicit languages and System choice', () async {
      final c = await _container();
      expect(c.read(localeProvider), const Locale('es'));
      c.read(localeProvider.notifier).set(const Locale('en'));
      expect(c.read(localeProvider), const Locale('en'));
      await pumpEventQueue();
      expect(_restart(c).read(localeProvider), const Locale('en'));
      c.read(localeProvider.notifier).set(null);
      await pumpEventQueue();
      expect(_restart(c).read(localeProvider), isNull);
    });

    test('unsupported languages fall back to Spanish and are ignored', () async {
      final c = await _container({LocaleNotifier.storageKey: 'fr'});
      expect(c.read(localeProvider), const Locale('es'));
      c.read(localeProvider.notifier).set(const Locale('de'));
      expect(c.read(localeProvider), const Locale('es'));
    });
  });

  group('storage usage', () {
    Future<ProviderContainer> withLibrary(Capabilities caps) async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final db = LibraryDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final session = await db.createSession(name: 's', type: SessionType.match);
      for (final (id, size) in [('a', 1000), ('b', 2500)]) {
        await db.addClip(ClipsCompanion.insert(
          id: id,
          sessionId: session.id,
          requestId: Value(id),
          requestedAt: DateTime(2026, 10, 30),
          filePath: '/files/clips/${session.id}/$id.mp4',
          sizeBytes: size,
          createdAt: DateTime(2026, 10, 30),
          updatedAt: DateTime(2026, 10, 30),
        ));
      }
      final c = ProviderContainer(overrides: [
        libraryDatabaseProvider.overrideWithValue(db),
        capabilitiesProvider.overrideWithValue(caps),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('sums the clips in the library', () async {
      final c = await withLibrary(Capabilities.nativeAndroid);
      final usage = (await c.read(storageUsageProvider.future))!;
      expect((usage.bytes, usage.clips), (3500, 2));
    });

    test('is null without a library (web)', () async {
      final c = await withLibrary(Capabilities.lanViewer);
      expect(await c.read(storageUsageProvider.future), isNull);
    });
  });

  test('formatBytes', () {
    expect(formatBytes(0, 'en'), '0 B');
    expect(formatBytes(850000, 'en'), '850 KB');
    expect(formatBytes(12345678, 'en'), '12.3 MB');
    expect(formatBytes(12345678, 'es'), '12,3 MB');
    expect(formatBytes(1400000000, 'en'), '1.4 GB');
  });
}
