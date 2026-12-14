import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// The only switch of the screen wakelock: it stays on while anyone holds it.
class WakelockService {
  WakelockService(this._toggle);

  final Future<void> Function(bool on) _toggle;
  int _holders = 0;

  /// Every call needs its [release].
  Future<void> acquire() => ++_holders == 1 ? _apply(true) : Future.value();

  Future<void> release() {
    if (_holders == 0) return Future.value();
    return --_holders == 0 ? _apply(false) : Future.value();
  }

  Future<void> _apply(bool on) async {
    try {
      await _toggle(on);
    } catch (e) {
      debugPrint('Wakelock unavailable: $e');
    }
  }
}

/// How the platform is told; overridden in tests.
final wakelockToggleProvider =
    Provider<Future<void> Function(bool on)>((_) => (on) => WakelockPlus.toggle(enable: on));

final wakelockProvider = Provider<WakelockService>((ref) => WakelockService(ref.watch(wakelockToggleProvider)));
