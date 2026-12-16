/// `withCrossTabLock(name, action)`: runs [action] alone among every holder of [name], including
/// other tabs of the same site on the web. Not reentrant.
library;

export 'cross_tab_lock_local.dart' if (dart.library.js_interop) 'cross_tab_lock_web.dart';
