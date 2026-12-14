import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Web Locks API. Where the browser has none (insecure context, old browser) [action] just runs:
/// callers still have to merge by id.
Future<T> withCrossTabLock<T>(String name, Future<T> Function() action) async {
  if (!(web.window.navigator as JSObject).has('locks')) return action();
  final result = Completer<T>();
  final future = result.future..ignore();
  Future<void> held() async {
    try {
      result.complete(await action());
    } catch (e, s) {
      result.completeError(e, s);
    }
  }

  await web.window.navigator.locks.request(name, ((web.Lock? _) => held().toJS).toJS).toDart;
  return future;
}
