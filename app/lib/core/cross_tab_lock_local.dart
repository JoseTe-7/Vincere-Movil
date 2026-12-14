import 'dart:async';

/// Busy names only: nothing is kept once idle.
final _held = <String, Future<void>>{};

/// One app instance: the exclusion is between callers in this process.
Future<T> withCrossTabLock<T>(String name, Future<T> Function() action) async {
  while (_held.containsKey(name)) {
    await _held[name];
  }
  final done = Completer<void>();
  _held[name] = done.future;
  try {
    return await action();
  } finally {
    unawaited(_held.remove(name));
    done.complete();
  }
}
