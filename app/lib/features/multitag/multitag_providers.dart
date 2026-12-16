import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../viewer/tags/tags.dart';
import '../viewer/viewer_providers.dart';
import 'multitag_adapters.dart';
import 'tagger_client.dart';
import 'tagger_secret.dart';

// region Client (Viewer)

/// What the live screen shows about this device's tagging team.
class TaggerSessionState {
  const TaggerSessionState({this.hasKey = false, this.client = const TaggerClientState()});

  /// The Viewer holds the QR secret of its Camera, so it can join.
  final bool hasKey;
  final TaggerClientState client;
}

/// Joins the Camera's tagging team when the Viewer has the QR secret, and keeps this device's
/// tag changes flowing to it. Without a secret or a host it does nothing: tagging stays local.
class TaggerSessionNotifier extends Notifier<TaggerSessionState> {
  @override
  TaggerSessionState build() {
    final link = ref.watch(sessionLinkProvider);
    final secret = ref.watch(taggerKeyProvider);
    if (link == null || secret == null) return TaggerSessionState(hasKey: secret != null);
    final identity = ref.read(taggerIdentityProvider);
    final store = ref.read(taggerStoreProvider);
    final sink = ref.watch(taggerSinkProvider); // watched: keeps the autoDispose sink (and its retries) alive with the session
    final client = TaggerClient(
      transport: SessionLinkTransport(link),
      outbox: TaggerClient.restoreOutbox(secret: secret, identity: identity, store: store),
      sink: sink,
      store: store,
      identity: () => ref.read(taggerIdentityProvider),
    )..start();
    // A new session starts with a new sink: nothing from the previous one is pending.
    Future.microtask(() => ref.mounted ? ref.read(taggerUnsavedProvider.notifier).set(const {}) : null);
    var wasJoined = false;
    final sub = client.states.listen((s) {
      state = TaggerSessionState(hasKey: true, client: s);
      final joined = s.phase == TaggerPhase.joined;
      // Back online: the clips that were missing may be in the library now.
      if (joined && !wasJoined) unawaited(sink.retryUnsaved());
      wasJoined = joined;
    });
    final echo = ref.read(taggerEchoProvider);

    // Local taps become events: a tag added or removed on this device.
    ref.listen<Map<String, List<String>>>(clipTagsProvider, (before, after) {
      final tags = ref.read(tagsProvider);
      final labels = {...ref.read(knownLabelsProvider), for (final t in tags) t.id: t};
      final notifier = ref.read(clipTagsProvider.notifier);
      for (final key in {...?before?.keys, ...after.keys}) {
        final was = (before?[key] ?? const <String>[]).toSet();
        final now = (after[key] ?? const <String>[]).toSet();
        for (final (ids, add) in [(now.difference(was), true), (was.difference(now), false)]) {
          for (final id in ids) {
            if (echo.consume(key, id, add)) continue;
            if (add && notifier.consumeSeeded(key, id)) continue;
            final label = labels[id];
            client.emitTag(add: add, clipKey: key, tagId: id, tagName: label?.name, tagColor: label?.color);
          }
        }
      }
    });
    ref.onDispose(() {
      unawaited(sub.cancel());
      unawaited(client.dispose());
    });
    return TaggerSessionState(hasKey: true, client: client.state);
  }
}

final taggerSessionProvider = NotifierProvider.autoDispose<TaggerSessionNotifier, TaggerSessionState>(TaggerSessionNotifier.new);

// endregion
