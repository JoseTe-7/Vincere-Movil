import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:replay_protocol/replay_protocol.dart';

import '../../core/preferences.dart';
import '../club/club_providers.dart';
import '../club/club_role.dart';
import '../library/data/author_stamp.dart';
import '../library/data/library_database.dart';
import '../library/library_providers.dart';
import '../profile/analyst_profile.dart';
import '../viewer/data/session_link.dart';
import '../viewer/tags/tags.dart';
import 'tagger_ports.dart';

/// The only file of the module that knows the app: it binds the ports of `tagger_ports.dart` to
/// the club profile, the library database, the in-memory tag state and the viewer's session link.

/// Who tags on this device: the active coach and their club role.
final taggerIdentityProvider = Provider<TaggerIdentity>((ref) {
  final profile = ref.watch(analystProfileProvider);
  final stamp = ref.watch(authorStampProvider);
  return TaggerIdentity(
    deviceId: profile.analystId,
    name: stamp?.name ?? profile.shortCode,
    role: stamp?.role?.name ?? '',
  );
});

/// Tags just written from a remote event, so the local-change bridge does not send them back.
class TaggerEcho {
  final _keys = <String>{};

  static String _k(String clipKey, String tagId, bool present) => '$clipKey|$tagId|$present';

  void mark(String clipKey, String tagId, bool present) => _keys.add(_k(clipKey, tagId, present));

  /// True once for each [mark].
  bool consume(String clipKey, String tagId, bool present) => _keys.remove(_k(clipKey, tagId, present));
}

final taggerEchoProvider = Provider.autoDispose<TaggerEcho>((_) => TaggerEcho());

class PrefsTaggerStore implements TaggerStateStore {
  PrefsTaggerStore(this._ref);

  static const key = 'multitag.outbox';
  final Ref _ref;

  @override
  String? read() => _ref.read(sharedPreferencesProvider).getString(key);

  @override
  Future<void> write(String json) => _ref.read(sharedPreferencesProvider).setString(key, json);
}

/// Writes remote events into the in-memory tags and the library, with the author they carry.
class AppTaggerSink implements TaggerSink {
  AppTaggerSink(this._ref, {this.retryDelays = const [Duration(seconds: 2), Duration(seconds: 6), Duration(seconds: 20), Duration(seconds: 60)]});

  final Ref _ref;

  /// A clip can reach this device after its tags did; the library write is retried a few times.
  final List<Duration> retryDelays;

  bool _closed = false;
  final _waits = <Timer, Completer<bool>>{};

  /// Stops the pending retries (their timers are cancelled, not left to fire after the dispose).
  void dispose() {
    _closed = true;
    for (final e in _waits.entries.toList()) {
      e.key.cancel();
      if (!e.value.isCompleted) e.value.complete(false);
    }
    _waits.clear();
  }

  /// Waits [d]; false when the sink was disposed meanwhile.
  Future<bool> _wait(Duration d) {
    if (_closed) return Future.value(false);
    final done = Completer<bool>();
    late final Timer t;
    t = Timer(d, () {
      _waits.remove(t);
      done.complete(!_closed);
    });
    _waits[t] = done;
    return done.future;
  }

  @override
  Future<void> applyRemote(TagEvent event, {required bool present, TagEvent? addedBy}) async {
    final key = event.clipKey;
    if (key.isEmpty) return;
    switch (event.kind) {
      case TagEventKind.clipTitle:
        await _withClip(event, (db, clipId) => db.updateClip(clipId, ClipsCompanion(title: Value(event.title))));
      case TagEventKind.tagAdd || TagEventKind.tagRemove:
        final tagId = event.tagId;
        if (tagId == null) return;
        _learnLabel(event);
        final current = _ref.read(clipTagsProvider)[key] ?? const <String>[];
        if (current.contains(tagId) != present) {
          _ref.read(taggerEchoProvider).mark(key, tagId, present);
          final notifier = _ref.read(clipTagsProvider.notifier);
          if (present) {
            notifier.setMany(key, [...current, tagId]);
          } else {
            notifier.setMany(key, current.where((t) => t != tagId));
          }
        }
        if (present) {
          final by = addedBy ?? event;
          await _withClip(by, (db, clipId) => db.applyRemoteTagAdd(
                clipId,
                tagId,
                author: AuthorStamp(name: by.authorName, role: ClubRole.parse(by.authorRole), deviceId: by.authorDeviceId),
                eventId: by.id,
                hostSeq: by.hostSeq!,
              ));
        } else {
          await _withClip(event, (db, clipId) => db.applyRemoteTagRemove(clipId, tagId, hostSeq: event.hostSeq!));
        }
    }
  }

  @override
  Future<void> ownAcked(TagEvent event, int hostSeq) async {
    final tagId = event.tagId;
    if (tagId == null || event.kind != TagEventKind.tagAdd) return;
    await _withClip(event, (db, clipId) => db.stampTagEvent(clipId, tagId, eventId: event.id, hostSeq: hostSeq), op: 'stamp');
  }

  void _learnLabel(TagEvent e) {
    final id = e.tagId;
    final name = e.tagName;
    final color = e.tagColor;
    if (id == null || name == null || color == null) return;
    final known = _ref.read(knownLabelsProvider);
    final current = {for (final t in _ref.read(tagsProvider)) t.id: t};
    if (current.containsKey(id) || known.containsKey(id)) return;
    _ref.read(knownLabelsProvider.notifier).addAll({id: ViewerTag(id: id, name: name, color: color)});
  }

  /// Library writes that did not land (the clip never showed up, or the write failed), by
  /// operation. The tag is already in memory, so they are surfaced ([taggerUnsavedProvider]) and
  /// retried by [retryUnsaved] instead of being dropped silently.
  final _unsaved = <String, _UnsavedWrite>{};

  int get unsavedCount => _unsaved.length;

  Future<void> _withClip(
    TagEvent event,
    Future<void> Function(LibraryDatabase db, String clipId) run, {
    String op = 'clip',
  }) async {
    final opKey = '$op|${event.clipKey}|${event.tagId ?? ''}';
    final result = await _tryWrite(event, run, retryDelays);
    if (result == _Write.cancelled) return;
    if (result == _Write.saved) {
      if (_unsaved.remove(opKey) != null) _publishUnsaved();
    } else {
      _unsaved[opKey] = _UnsavedWrite(event, run, op);
      _publishUnsaved();
    }
  }

  Future<_Write> _tryWrite(
    TagEvent event,
    Future<void> Function(LibraryDatabase db, String clipId) run,
    List<Duration> delays,
  ) async {
    if (!_ref.read(libraryEnabledProvider)) return _Write.saved; // Nothing to write to.
    final db = _ref.read(libraryDatabaseProvider);
    final key = event.clipKey;
    for (var attempt = 0; attempt <= delays.length; attempt++) {
      if (_closed) return _Write.cancelled;
      try {
        final clipId = await db.clipIdForRequest(key) ?? (event.clipId == null ? null : await db.clipIdForRequest(event.clipId!));
        if (clipId != null) {
          await run(db, clipId);
          return _Write.saved;
        }
      } catch (e) {
        debugPrint('multitag library write failed: $e');
        return _closed ? _Write.cancelled : _Write.failed;
      }
      if (attempt == delays.length) break;
      if (!await _wait(delays[attempt])) return _Write.cancelled;
    }
    return _closed ? _Write.cancelled : _Write.failed;
  }

  /// Tries the writes that failed once more (one attempt each, no waiting). Call when the clip
  /// may exist now: a reconnect, or the user pressing retry.
  Future<void> retryUnsaved() async {
    for (final entry in _unsaved.entries.toList()) {
      if (_closed) return;
      final w = entry.value;
      final result = await _tryWrite(w.event, w.run, const []);
      if (result == _Write.saved) _unsaved.remove(entry.key);
    }
    _publishUnsaved();
  }

  void _publishUnsaved() {
    if (_closed) return;
    _ref.read(taggerUnsavedProvider.notifier).set({for (final w in _unsaved.values) w.event.clipKey});
  }
}

enum _Write { saved, failed, cancelled }

class _UnsavedWrite {
  const _UnsavedWrite(this.event, this.run, this.op);

  final TagEvent event;
  final Future<void> Function(LibraryDatabase db, String clipId) run;
  final String op;
}

/// Clips (by request id) whose remote tags are shown but could not be saved to the library.
class TaggerUnsavedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void set(Set<String> keys) {
    if (keys.length == state.length && keys.containsAll(state)) return;
    state = keys;
  }
}

final taggerUnsavedProvider = NotifierProvider<TaggerUnsavedNotifier, Set<String>>(TaggerUnsavedNotifier.new);

final taggerSinkProvider = Provider.autoDispose<AppTaggerSink>((ref) {
  final sink = AppTaggerSink(ref);
  ref.onDispose(sink.dispose);
  return sink;
});
final taggerStoreProvider = Provider<TaggerStateStore>((ref) => PrefsTaggerStore(ref));

/// The viewer's [SessionLink] seen as a [TaggerTransport].
class SessionLinkTransport implements TaggerTransport {
  SessionLinkTransport(this._link);

  final SessionLink _link;

  @override
  bool get isConnected => _link.isConnected;

  @override
  Stream<bool> get connection {
    // The link is usable once welcomed; a drop and the next welcome make false then true again.
    return _link.states.map((s) => s.phase == LinkPhase.connected).distinct();
  }

  @override
  Stream<WsMessage> get messages => _link.messages;

  @override
  bool send(WsMessage message) => _link.send(message);
}
