import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/core/capabilities.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/profile/analyst_profile.dart';
import 'package:vincere_handball/features/profile/cloud_account_section.dart';
import 'package:vincere_handball/features/profile/cloud_auth.dart';
import 'package:vincere_handball/features/profile/profile_page.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import 'fake_google_gateway.dart';

class _FakeAuth implements CloudAuth {
  _FakeAuth(this._state);

  CloudAuthState _state;
  final _changes = StreamController<CloudAuthState>.broadcast();
  final calls = <String>[];
  Object? error;

  void _set(CloudAuthState next) => _changes.add(_state = next);

  @override
  CloudAuthState get state => _state;
  @override
  Stream<CloudAuthState> get changes => _changes.stream;
  @override
  Future<void> restore() async {}

  @override
  Future<void> signIn() async {
    calls.add('signIn');
    if (error != null) throw error!;
    _set(const CloudAuthState(status: CloudAuthStatus.needsAuthorization, account: ana));
  }

  @override
  Future<void> authorize(DriveAccess access) async {
    calls.add('authorize ${access.name}');
    _set(const CloudAuthState(status: CloudAuthStatus.ready, account: ana, granted: {DriveAccess.appFiles}));
  }

  @override
  Future<String> accessToken(DriveAccess access, {bool forceRefresh = false}) async => 't';

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _set(const CloudAuthState(status: CloudAuthStatus.signedOut));
  }
}

void main() {
  Future<ProviderContainer> pump(WidgetTester tester, _FakeAuth auth, {Map<String, Object> prefs = const {}}) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      capabilitiesProvider.overrideWithValue(Capabilities.nativeAndroid),
      cloudAuthProvider.overrideWithValue(auth),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: SingleChildScrollView(child: CloudAccountSection())),
      ),
    ));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('sign in, allow Drive, sign out', (tester) async {
    final auth = _FakeAuth(const CloudAuthState(status: CloudAuthStatus.signedOut));
    await pump(tester, auth);

    await tester.tap(find.byKey(const ValueKey('cloud-sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('ana@club.es'), findsOneWidget);
    expect(find.text('Falta permitir Google Drive'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cloud-authorize')));
    await tester.pumpAndSettle();
    expect(find.text('Acceso a los archivos que crea VincereHandball'), findsOneWidget);
    expect(find.byKey(const ValueKey('cloud-authorize')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('cloud-sign-out')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cloud-sign-in')), findsOneWidget);
    expect(auth.calls, ['signIn', 'authorize appFiles', 'signOut']);
  });

  testWidgets('an expired permission offers to resume and failures are worded', (tester) async {
    await pump(
      tester,
      _FakeAuth(const CloudAuthState(
        status: CloudAuthStatus.needsAuthorization,
        account: ana,
        granted: {DriveAccess.appFiles},
      )),
    );
    expect(find.text('Reanudar sincronización'), findsOneWidget);

    final blocked = _FakeAuth(const CloudAuthState(status: CloudAuthStatus.signedOut))
      ..error = const CloudAuthException(CloudAuthError.popupBlocked, 'x');
    await tester.pumpWidget(const SizedBox());
    await pump(tester, blocked);
    await tester.tap(find.byKey(const ValueKey('cloud-sign-in')));
    await tester.pumpAndSettle();
    expect(find.textContaining('bloqueado la ventana'), findsOneWidget);
  });

  testWidgets('a build without Google says so', (tester) async {
    await pump(tester, _FakeAuth(const CloudAuthState()));
    expect(find.text('Esta compilación no incluye el acceso con Google.'), findsOneWidget);
    expect(find.byKey(const ValueKey('cloud-sign-in')), findsNothing);
  });

  group('profile page identity', () {
    testWidgets('takes the Google name only when the identity is empty', (tester) async {
      final auth = _FakeAuth(const CloudAuthState(status: CloudAuthStatus.ready, account: ana));
      final empty = await pumpPage(tester, auth, const {});
      expect(empty.read(analystProfileProvider).fullName, 'Ana Ruiz');
      expect(find.text('ana@club.es'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      final typed = await pumpPage(tester, auth, const {'profile.name': 'Coach'});
      expect(typed.read(analystProfileProvider).fullName, 'Coach');

      // Lets anything the page scheduled finish before the test ends.
      await tester.pumpWidget(const SizedBox());
      typed.dispose();
      empty.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  });
}

Future<ProviderContainer> pumpPage(WidgetTester tester, CloudAuth auth, Map<String, Object> prefs) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    capabilitiesProvider.overrideWithValue(Capabilities.web),
    cloudAuthProvider.overrideWithValue(auth),
    libraryEnabledProvider.overrideWithValue(false),
    activitySummaryProvider.overrideWith((ref) => const ActivitySummary(sessions: 0, clips: 0, playlists: 0)),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const ProfilePage(),
    ),
  ));
  await tester.pumpAndSettle();
  return container;
}
