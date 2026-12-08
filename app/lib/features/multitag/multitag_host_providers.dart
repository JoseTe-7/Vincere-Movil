import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:replay_protocol/replay_protocol.dart';

import 'tagger_host.dart';

/// The multi-tagger hub of this Camera run, with the secret that goes in the QR.
final taggerHostProvider = Provider.autoDispose<TaggerHost>((ref) {
  final host = TaggerHost();
  ref.onDispose(host.dispose);
  return host;
});

/// Taggers that joined this Camera (online and recently offline).
final taggerRosterProvider = StreamProvider.autoDispose<List<TaggerInfo>>((ref) async* {
  final host = ref.watch(taggerHostProvider);
  yield host.roster;
  yield* host.rosterChanges;
});
