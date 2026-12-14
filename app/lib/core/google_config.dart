/// OAuth client id of type "Web application" (`--dart-define=GOOGLE_WEB_CLIENT_ID=…`). Web only:
/// it goes to `GoogleSignIn.initialize(clientId:)`; `serverClientId` must not be passed on web.
/// Empty when the build has none.
const kGoogleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
