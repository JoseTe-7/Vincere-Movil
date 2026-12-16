import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/build_flavor.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/profile/cloud_auth.dart';
import 'package:vincere_handball/features/profile/drive_provider.dart';
import 'package:vincere_handball/features/profile/google_cloud_auth.dart';
import 'package:vincere_handball/features/profile/google_drive_service.dart';

import 'fake_google_gateway.dart';

Future<SharedPreferences> prefsWith([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

const signedIn = <String, Object>{
  'cloud.account.id': '1',
  'cloud.account.email': 'ana@club.es',
  'cloud.account.appFiles': true,
};

GoogleCloudAuth auth(FakeGateway gateway, SharedPreferences prefs, {MockClient? about}) =>
    GoogleCloudAuth(gateway: gateway, prefs: prefs, clientFactory: () => about ?? aboutClient());

Matcher throwsCloud(CloudAuthError code) => throwsA(isA<CloudAuthException>().having((e) => e.code, 'code', code));

void main() {
  test('mobile sign-in asks only for drive.file and persists the identity, never the token', () async {
    final gateway = FakeGateway();
    final prefs = await prefsWith();
    final cloud = auth(gateway, prefs);
    expect(cloud.state.status, CloudAuthStatus.signedOut);

    await cloud.signIn();

    expect(cloud.state.status, CloudAuthStatus.ready);
    expect(cloud.state.account, ana);
    expect(cloud.state.granted, {DriveAccess.appFiles});
    expect(gateway.prompts, [fileScope]);
    expect(prefs.getString('cloud.account.email'), 'ana@club.es');
    expect(prefs.getString('cloud.account.displayName'), 'Ana Ruiz');
    expect(prefs.getKeys().map((k) => '${prefs.get(k)}').join(), isNot(contains('token-')));
  });

  test('full Drive is an incremental grant and then serves app files too', () async {
    final gateway = FakeGateway();
    final cloud = auth(gateway, await prefsWith());
    await cloud.signIn();
    await expectLater(cloud.accessToken(DriveAccess.fullDrive), throwsCloud(CloudAuthError.needsAuthorization));
    expect(cloud.state.status, CloudAuthStatus.ready, reason: 'drive.file keeps working');

    await cloud.authorize(DriveAccess.fullDrive);

    expect(gateway.prompts, [fileScope, fullScope]);
    expect(cloud.state.granted, DriveAccess.values.toSet());
    expect(await cloud.accessToken(DriveAccess.appFiles), await cloud.accessToken(DriveAccess.fullDrive));
  });

  test('Android keeps the full grant it already had, without asking again', () async {
    final gateway = FakeGateway()
      ..previous = ana
      ..cache[fullScope] = 'old';
    final cloud = auth(gateway, await prefsWith());

    // A token is already there, so the account is picked up at startup, without opening Profile.
    await cloud.restore();

    expect(gateway.restores, 1);
    expect(cloud.state.status, CloudAuthStatus.ready);
    expect(cloud.state.granted, DriveAccess.values.toSet());
    await cloud.authorize(DriveAccess.appFiles);
    expect(gateway.prompts, isEmpty);
  });

  test('a previous connection that cannot be restored silently asks to connect; none stays silent', () async {
    final none = FakeGateway()..previous = ana;
    final fresh = auth(none, await prefsWith());
    await fresh.restore();
    expect((none.restores, none.authentications), (0, 0));
    expect(fresh.state, const CloudAuthState(status: CloudAuthStatus.signedOut));

    final gateway = FakeGateway()..cache[fullScope] = 'old';
    final cloud = auth(gateway, await prefsWith());
    await cloud.restore();
    expect((gateway.restores, gateway.authentications), (1, 0));
    expect(gateway.prompts, isEmpty);
    expect(cloud.state.status, CloudAuthStatus.signedOut);
    expect(cloud.state.granted, {DriveAccess.appFiles});
  });

  test('web restore shows the account without any popup until the user taps', () async {
    final gateway = FakeGateway(requiresGesture: true);
    final cloud = auth(gateway, await prefsWith(signedIn));
    expect(cloud.state.status, CloudAuthStatus.needsAuthorization);

    await cloud.restore();
    await expectLater(cloud.accessToken(DriveAccess.appFiles), throwsCloud(CloudAuthError.needsAuthorization));
    expect(gateway.prompts, isEmpty);
    expect(gateway.restores, 0);
    expect(gateway.authentications, 0);

    await cloud.authorize(DriveAccess.appFiles);
    expect(cloud.state.status, CloudAuthStatus.ready);
    expect(gateway.prompts, [fileScope]);
  });

  test('web resume asks for the level the user had', () async {
    final gateway = FakeGateway(requiresGesture: true);
    final cloud = auth(gateway, await prefsWith({...signedIn, 'cloud.account.fullDrive': true}));
    await cloud.authorize(DriveAccess.appFiles);
    expect(gateway.prompts, [fullScope]);
  });

  test("a sign-in from Google's web button needs a second tap for Drive", () async {
    final gateway = FakeGateway(requiresGesture: true);
    final cloud = auth(gateway, await prefsWith());
    gateway
      ..hasUser = true
      ..events.add(ana);
    await pumpEventQueue();
    expect(cloud.state.status, CloudAuthStatus.needsAuthorization);
    expect(cloud.state.granted, isEmpty);
    expect(gateway.prompts, isEmpty);
  });

  test('picking another account in the web popup is refused and its token dropped', () async {
    final gateway = FakeGateway(requiresGesture: true);
    final cloud = auth(gateway, await prefsWith(signedIn), about: aboutClient(email: 'otro@club.es'));
    await expectLater(cloud.authorize(DriveAccess.appFiles), throwsCloud(CloudAuthError.accountMismatch));
    expect(gateway.cache, isEmpty);
    expect(cloud.state.status, CloudAuthStatus.needsAuthorization);
  });

  test('a grant Drive rejects (unticked box, API off) is not marked as granted', () async {
    final gateway = FakeGateway();
    final cloud = auth(gateway, await prefsWith(), about: aboutClient(status: 403));
    await expectLater(cloud.signIn(), throwsCloud(CloudAuthError.driveRejected));
    expect(cloud.state.status, CloudAuthStatus.needsAuthorization);
    expect(cloud.state.granted, isEmpty);
    expect(gateway.cache, isEmpty);
  });

  test('forceRefresh renews on mobile and becomes needsAuthorization on web', () async {
    final mobile = FakeGateway()..silentRenewal = true;
    final a = auth(mobile, await prefsWith());
    await a.signIn();
    final first = await a.accessToken(DriveAccess.appFiles);
    expect(await a.accessToken(DriveAccess.appFiles, forceRefresh: true), isNot(first));
    expect(mobile.cleared, [first]);

    final web = FakeGateway(requiresGesture: true);
    final b = auth(web, await prefsWith(signedIn));
    await b.authorize(DriveAccess.appFiles);
    await expectLater(
      b.accessToken(DriveAccess.appFiles, forceRefresh: true),
      throwsCloud(CloudAuthError.needsAuthorization),
    );
    expect(b.state.status, CloudAuthStatus.needsAuthorization);
    expect(web.prompts, hasLength(1));
  });

  test('sign-out clears the identity and stops the legacy probe from signing back in', () async {
    final gateway = FakeGateway()..previous = ana;
    final prefs = await prefsWith();
    final cloud = auth(gateway, prefs);
    await cloud.signIn();
    final states = <CloudAuthStatus>[];
    final sub = cloud.changes.listen((s) => states.add(s.status));

    await cloud.signOut();
    await cloud.probe();
    await pumpEventQueue();

    expect(cloud.state.status, CloudAuthStatus.signedOut);
    expect(states.last, CloudAuthStatus.signedOut);
    expect(prefs.getString('cloud.account.id'), isNull);
    expect(gateway.restores, 0);
    await expectLater(cloud.accessToken(DriveAccess.appFiles), throwsCloud(CloudAuthError.needsSignIn));
    await sub.cancel();
  });

  test('a build without client id says so instead of calling Google', () async {
    final cloud = auth(FakeGateway(isConfigured: false), await prefsWith());
    await cloud.restore();
    await expectLater(cloud.signIn(), throwsCloud(CloudAuthError.notConfigured));
  });

  // Run also with --dart-define=VINCERE_WEB_FLAVOR=lan.
  test('the LAN flavor builds only the disabled implementations', () async {
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(await prefsWith())]);
    addTearDown(container.dispose);
    final matcher = kIsLanViewer ? isA<DisabledCloudAuth>() : isA<GoogleCloudAuth>();
    expect(container.read(cloudAuthProvider), matcher);
    expect(
      container.read(googleDriveServiceProvider),
      kIsLanViewer ? isA<DisabledGoogleDriveService>() : isNot(isA<DisabledGoogleDriveService>()),
    );
  });
}
