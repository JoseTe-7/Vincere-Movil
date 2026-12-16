import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/features/viewer/clips/clip_store.dart';
import 'package:vincere_handball/features/viewer/ui/clip_export_actions.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'fakes.dart';

class _FileClip extends MemoryClip {
  _FileClip() : super('c1', 10);

  @override
  String? get filePath => '/data/clips/c1.mp4';
}

void main() {
  Future<void> pump(WidgetTester tester, Capabilities caps, StoredClip clip) => tester.pumpWidget(
        ProviderScope(
          overrides: [capabilitiesProvider.overrideWithValue(caps)],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              appBar: AppBar(actions: [ClipExportActions(stored: clip, fileName: 'clip.mp4', title: 'clip', tags: const [])]),
            ),
          ),
        ),
      );

  testWidgets('Android shows one Export button (gallery or Drive)', (tester) async {
    await pump(tester, Capabilities.nativeAndroid, _FileClip());
    expect(find.byKey(const ValueKey('review-export')), findsOneWidget);
  });

  testWidgets('web shows neither', (tester) async {
    await pump(tester, Capabilities.lanViewer, _FileClip());
    expect(find.byKey(const ValueKey('review-gallery')), findsNothing);
    expect(find.byKey(const ValueKey('review-share')), findsNothing);
  });

  testWidgets('a clip without a file shows neither', (tester) async {
    await pump(tester, Capabilities.nativeAndroid, MemoryClip('c1', 10));
    expect(find.byKey(const ValueKey('review-gallery')), findsNothing);
    expect(find.byKey(const ValueKey('review-share')), findsNothing);
  });
}
