import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/boot/boot_splash.dart';
import 'package:vincere_handball/app/boot/bootstrap.dart';
import 'package:vincere_handball/app/boot/memory_preferences.dart';
import 'package:vincere_handball/app/boot/vincere_boot.dart';
import 'package:vincere_handball/app/router.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/initial_data.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/settings/settings_providers.dart';
import 'package:vincere_handball/features/teams/team_catalog.dart';
import 'package:vincere_handball/features/viewer/clips/clip_intro_config.dart';
import 'package:vincere_handball/features/viewer/clips/export_preferences.dart';

const _ms = Duration(milliseconds: 1);

Future<SharedPreferences> _hang() => Completer<SharedPreferences>().future;

/// Every store that has no `ref` of its own saves something.
Future<void> _writeStaticStores() async {
  await TeamCatalog.setSessionTeam('s1', 't1', db: null);
  await ClipIntroRepository.save(ClipIntroRepository.generalKey, const ClipIntroConfig(mediaPath: 'a', isVideo: true));
  await ClipExportPreferences().save();
}

/// Stands for the app: shows what the boot gave it.
class _Probe extends ConsumerWidget {
  const _Probe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final library = ref.watch(libraryStorageAvailableProvider);
    return Text('library=$library memory=${prefs is MemoryPreferences} keys=${prefs.getKeys().length}');
  }
}

Future<SharedPreferences> _stored([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Lets the splash leave once the load is over, without `pumpAndSettle` hiding how long it takes.
Future<void> _leave(WidgetTester tester) async {
  await tester.pump(BootSplash.minimum);
  await tester.pump(BootSplash.exit);
  await tester.pump(_ms);
}

void main() {
  group('bootstrap', () {
    testWidgets('gives the stored preferences', (tester) async {
      final stored = await _stored();
      final result = await bootstrap(load: () async => stored);
      expect(result.degraded, isFalse);
      expect(result.prefs, same(stored));
    });

    testWidgets('never throws: a failing load starts degraded and empty', (tester) async {
      for (final load in <Future<SharedPreferences> Function()>[
        () async => throw StateError('async'),
        () => throw StateError('sync'),
      ]) {
        final result = await bootstrap(load: load);
        expect(result.degraded, isTrue);
        expect(result.prefs, isA<MemoryPreferences>());
        expect(result.prefs.getKeys(), isEmpty);
      }
    });

    testWidgets('gives up at the deadline and ignores a late load', (tester) async {
      final slow = Completer<SharedPreferences>();
      BootResult? result;
      unawaited(bootstrap(load: () => slow.future).then((r) => result = r));
      await tester.pump(kBootDeadline - _ms);
      expect(result, isNull);
      await tester.pump(_ms);
      expect(result!.degraded, isTrue);
      slow.completeError(StateError('too late'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('a load that arrives late', () {
    testWidgets('seeds nothing on the device', (tester) async {
      final stored = await _stored();
      final slow = Completer<SharedPreferences>();
      BootResult? result;
      unawaited(bootstrap(open: () => slow.future).then((r) => result = r));
      await tester.pump(kBootDeadline);
      expect(result!.degraded, isTrue);
      slow.complete(stored);
      await tester.pump();
      expect(stored.getKeys(), isEmpty);
    });

    testWidgets('one in time seeds as always', (tester) async {
      final stored = await _stored();
      final result = await bootstrap(open: () async => stored);
      expect(result.degraded, isFalse);
      expect(stored.getKeys(), isNotEmpty);
    });

    testWidgets('stops at the write it was about to do', (tester) async {
      for (var allowed = 0; allowed < 3; allowed++) {
        final stored = await _stored();
        var asked = 0;
        await seedInitialPreferencesData(stored, cancelled: () => asked++ >= allowed);
        expect(stored.getKeys(), hasLength(allowed), reason: 'cancelled after $allowed writes');
      }
    });
  });

  group('VincereBoot', () {
    testWidgets('degraded, the stores without a ref write nothing to the device', (tester) async {
      final stored = await _stored();
      await tester.pumpWidget(VincereBoot(load: _hang, afterSplash: () async {}, app: const _Probe()));
      await tester.pump(kBootDeadline);
      await _leave(tester);
      await _writeStaticStores();
      await stored.reload();
      expect(stored.getKeys(), isEmpty);
      // They still read back what they wrote while the app runs.
      expect(await TeamCatalog.assignments(), {'s1': 't1'});

      await tester.pumpWidget(const SizedBox.shrink());
      await _writeStaticStores();
      expect(stored.getKeys(), isNotEmpty);
    });

    testWidgets('degraded, the library says so and retries', (tester) async {
      var calls = 0;
      await tester.pumpWidget(VincereBoot(
        load: () {
          calls++;
          return _hang();
        },
        afterSplash: () async {},
      ));
      await tester.pump(kBootDeadline);
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
      container.read(routerProvider).go('/library');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('navegador'), findsNothing);
      expect(find.byKey(const Key('degraded-page-retry')), findsOneWidget);
      await tester.tap(find.byKey(const Key('degraded-page-retry')));
      await tester.pump();
      expect(find.byType(BootSplash), findsOneWidget);
      expect(calls, 2);
      // The second start gives up too (the real app is only run degraded here: no database).
      await tester.pump(kBootDeadline);
      await tester.pumpAndSettle();
    });

    testWidgets('a quick start keeps the splash 700 ms, then fades it out', (tester) async {
      final stored = await _stored({'a': 'b'});
      var asked = 0;
      await tester.pumpWidget(VincereBoot(load: () async => stored, afterSplash: () async => asked++, app: const _Probe()));
      await tester.pump();
      expect(find.text('library=true memory=false keys=1'), findsOneWidget);
      await tester.pump(BootSplash.minimum - _ms);
      expect(find.byType(BootSplash), findsOneWidget);
      expect(asked, 0, reason: 'no permission dialog over the splash');
      await tester.pump(_ms);
      await tester.pump(BootSplash.exit);
      await tester.pump(_ms);
      expect(find.byType(BootSplash), findsNothing);
      expect(find.byKey(const Key('boot-degraded-banner')), findsNothing);
      expect(find.text('Cargando...'), findsNothing);
      expect(asked, 1);
    });

    testWidgets('a hung load says it is loading and never stays on the logo', (tester) async {
      await tester.pumpWidget(VincereBoot(load: _hang, afterSplash: () async {}, app: const _Probe()));
      expect(find.byKey(const Key('boot-logo')), findsOneWidget);
      await tester.pump(BootSplash.loadingAfter - _ms);
      expect(find.text('Cargando...'), findsNothing);
      await tester.pump(_ms);
      expect(find.text('Cargando...'), findsOneWidget);
      await tester.pump(kBootDeadline - BootSplash.loadingAfter);
      await tester.pump(BootSplash.exit);
      await tester.pump(_ms);
      expect(find.byType(BootSplash), findsNothing);
      // No library, nothing seeded.
      expect(find.text('library=false memory=true keys=0'), findsOneWidget);
      expect(find.textContaining('la biblioteca y la sincronización'), findsOneWidget);
    });

    testWidgets('retry starts over and ignores the abandoned load', (tester) async {
      final first = Completer<SharedPreferences>();
      final stored = await _stored({'a': 'b'});
      var calls = 0, asked = 0;
      await tester.pumpWidget(VincereBoot(
        load: () => calls++ == 0 ? first.future : Future.value(stored),
        afterSplash: () async => asked++,
        app: const _Probe(),
      ));
      await tester.pump(kBootDeadline);
      await _leave(tester);
      first.complete(stored);
      await tester.pump();
      expect(find.text('library=false memory=true keys=0'), findsOneWidget, reason: 'late load ignored');

      await tester.tap(find.byKey(const Key('boot-retry')));
      await tester.pump();
      expect(find.byType(BootSplash), findsOneWidget);
      await tester.pump();
      await _leave(tester);
      expect(find.text('library=true memory=false keys=1'), findsOneWidget);
      expect(find.byKey(const Key('boot-degraded-banner')), findsNothing);
      expect(asked, 1);
    });

    testWidgets('reduced motion only fades, in 150 ms', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final stored = await _stored();
      await tester.pumpWidget(VincereBoot(load: () async => stored, afterSplash: () async {}, app: const _Probe()));
      await tester.pump();
      final scale = tester.widget<ScaleTransition>(
        find.ancestor(of: find.byKey(const Key('boot-logo')), matching: find.byType(ScaleTransition)),
      );
      expect(scale.scale.value, 1);
      await tester.pump(BootSplash.minimum);
      await tester.pump(BootSplash.reducedFade);
      await tester.pump(_ms);
      expect(find.byType(BootSplash), findsNothing);
    });

    for (final (size, scale) in [(const Size(320, 568), 2.0), (const Size(360, 640), 2.0), (const Size(740, 360), 2.0)]) {
      testWidgets('splash and notice fit ${size.width.toInt()}x${size.height.toInt()} at text x$scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(VincereBoot(load: _hang, afterSplash: () async {}, app: const _Probe()));
        await tester.pump(BootSplash.loadingAfter);
        expect(tester.takeException(), isNull);
        await tester.pump(kBootDeadline - BootSplash.loadingAfter);
        await _leave(tester);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byKey(const Key('boot-retry'))).height, greaterThanOrEqualTo(48));
      });
    }

    for (final style in AppearanceStyle.values) {
      testWidgets('the notice follows the ${style.name} appearance', (tester) async {
        await tester.pumpWidget(VincereBoot(load: _hang, afterSplash: () async {}, app: const _Probe()));
        await tester.pump(kBootDeadline);
        await _leave(tester);
        final context = tester.element(find.byType(_Probe));
        ProviderScope.containerOf(context).read(appearanceProvider.notifier).setStyle(style);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('boot-degraded-banner')), findsOneWidget);
      });
    }

    testWidgets('the real app comes up degraded', (tester) async {
      await tester.pumpWidget(VincereBoot(load: _hang, afterSplash: () async {}));
      await tester.pump(kBootDeadline);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BootSplash), findsNothing);
      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.byKey(const Key('boot-degraded-banner')), findsOneWidget);
    });
  });
}
