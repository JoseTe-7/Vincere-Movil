import 'package:flutter/widgets.dart';

import 'google_sign_in_button_stub.dart' if (dart.library.js_interop) 'google_sign_in_button_web.dart' as platform;

/// The official "Sign in with Google" button. Web renders Google's own button (the only way to
/// sign in there); native shows nothing and uses the app's buttons.
Widget googleSignInButton() => platform.googleSignInButton();
