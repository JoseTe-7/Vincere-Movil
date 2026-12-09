import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:replay_protocol/replay_protocol.dart';

import 'tagger_ports.dart';

/// Host side state of the multi-tagger mode: the [TaggerHub] with a fresh secret for this Camera
/// run, a roster stream for the UI, and the log of discarded joins/events.
class TaggerHost {
  TaggerHost({String? secret, int Function()? nowMs}) {
    hub = TaggerHub(
      secret: secret ?? TaggerSigner.newSecret(),
      nowMs: nowMs,
      onDiscard: (reason, detail) {
        debugPrint('Tagger discard: $reason ($detail)');
        _discards.add(TaggerDiscardRecord(reason, detail, DateTime.now()));
        if (_discards.length > 50) _discards.removeAt(0);
        if (!_rosterController.isClosed) _rosterController.add(hub.roster);
      },
      onEvent: (e) {
        _activity.add(e);
        if (_activity.length > maxActivity) _activity.removeAt(0);
        if (!_activityController.isClosed) _activityController.add(activity);
      },
      onRosterChanged: (r) {
        if (!_rosterController.isClosed) _rosterController.add(r);
      },
    );
  }

  late final TaggerHub hub;
  final _rosterController = StreamController<List<TaggerInfo>>.broadcast();
  final _discards = <TaggerDiscardRecord>[];
  final _activityController = StreamController<List<TagEvent>>.broadcast();
  final _activity = <TagEvent>[];

  /// Events the live feed of the host keeps.
  static const maxActivity = 40;

  /// The secret that goes in the QR (never to the relay).
  String get secret => hub.signer.secret;
  List<TaggerInfo> get roster => hub.roster;
  Stream<List<TaggerInfo>> get rosterChanges => _rosterController.stream;
  List<TaggerDiscardRecord> get discards => List.unmodifiable(_discards);

  /// Latest ordered tag events of every tagger, newest last (the host's live feed).
  List<TagEvent> get activity => List.unmodifiable(_activity);
  Stream<List<TagEvent>> get activityChanges => _activityController.stream;

  void kick(String deviceId) => hub.kick(deviceId);

  void dispose() {
    hub.closeAll();
    unawaited(_rosterController.close());
    unawaited(_activityController.close());
  }
}
