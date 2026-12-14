import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/keep_alive.dart';
import 'viewer_providers.dart';

/// Keeps the coach's link to the Camera alive while a Camera is paired and the Viewer screen is
/// open: starts the Android foreground service (WakeLock + WifiLock + notification) and, when the
/// app returns to the foreground after the screen was off, retries the link at once instead of
/// waiting for the reconnection backoff, so the coach can press SAVE immediately.
///
/// Watch it from the live screen; it stops the service when that screen goes away.
class ViewerKeepAliveNotifier extends Notifier<bool> with WidgetsBindingObserver {
  bool _observing = false;

  @override
  bool build() {
    final link = ref.watch(sessionLinkProvider);
    if (link == null) return false;
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    ref.onDispose(() {
      if (_observing) WidgetsBinding.instance.removeObserver(this);
      _observing = false;
      unawaited(AppKeepAlive.stop());
    });
    unawaited(_start());
    return true;
  }

  Future<void> _start() async {
    final started = await AppKeepAlive.start(
      title: 'VincereHandball',
      text: 'Conexión con la cámara activa',
    );
    if (ref.mounted) state = started;
  }

  @override
  // Calling it `state` would shadow the notifier's state.
  // ignore: avoid_renaming_method_parameters
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (!ref.mounted) return;
    if (lifecycle == AppLifecycleState.resumed) {
      // The service may have been refused while hidden (Android 12+): try again now that the app
      // is visible, and reconnect without waiting for the backoff timer.
      if (!state) unawaited(_start());
      ref.read(sessionLinkProvider)?.retryNow();
    }
  }
}

final viewerKeepAliveProvider =
    NotifierProvider.autoDispose<ViewerKeepAliveNotifier, bool>(ViewerKeepAliveNotifier.new);
