import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/responsive_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/club/club_providers.dart';
import 'package:vincere_handball/features/club/club_scope.dart';
import 'package:vincere_handball/features/teams/team_catalog.dart';

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  Capabilities caps = Capabilities.nativeAndroid,
  ValueChanged<String>? onNavigate,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      capabilitiesProvider.overrideWithValue(caps),
      sharedPreferencesProvider.overrideWithValue(prefs),
      clubScopeProvider.overrideWithValue(ClubScope.open),
      teamCatalogProvider.overrideWith((ref) async => const [TeamSummary(id: 't1', name: 'Juvenil A')]),
    ],
    child: MaterialApp(
      home: ResponsiveScaffold(
        currentPath: '/library',
        onNavigate: onNavigate,
        child: const Scaffold(body: Text('page-body')),
      ),
    ),
  ));
}

void main() {
  testWidgets('is a passthrough at every width: no sidebar, content untouched', (tester) async {
    for (final w in [390.0, 899.0, 900.0, 1200.0]) {
      await _pump(tester, width: w);
      expect(find.text('page-body'), findsOneWidget, reason: 'width $w');
    }
  });

  testWidgets('WideContentFrame caps the width only when wider', (tester) async {
    Future<double> widthAt(double w) async {
      tester.view.physicalSize = Size(w, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: WideContentFrame(maxWidth: 600, child: SizedBox.expand(key: ValueKey('c')))),
      ));
      return tester.getSize(find.byKey(const ValueKey('c'))).width;
    }

    expect(await widthAt(400), 400);
    expect(await widthAt(1200), 600);
  });
}
