/// Messages and API types shared by the VincereHandball Camera and Viewer roles.
///
/// Pure Dart: no Flutter or platform imports, so it runs on Android, web and the test VM.
library;

export 'src/api.dart';
export 'src/messages.dart';
export 'src/models.dart';
export 'src/multitag.dart';
export 'src/tunnel.dart';

/// Bumped on any breaking change to the REST API or WebSocket messages (SPEC §4).
const int protocolVersion = 1;

/// DNS-SD service type the Camera announces (SPEC §4).
const String serviceType = '_vincerehandball._tcp';

/// Default HTTP/WebSocket port of the Camera.
const int defaultPort = 8080;
