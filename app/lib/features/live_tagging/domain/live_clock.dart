/// Match clock of a live project. Every value is derived from the persisted epoch instants and the
/// "now" given by the caller: nothing is accumulated.
library;

import '../../analysis/domain/analysis_time.dart';
import '../../library/data/library_database.dart' show AnalysisProjectRow;

const kDefaultHalfMs = 30 * 60 * 1000;

/// A match running longer than this is asked about.
const kMaxMatchMs = 4 * 60 * 60 * 1000;

/// Wall clock vs stopwatch difference that counts as a changed device clock.
const kClockJumpMs = 5000;

enum LivePhase { notStarted, firstHalf, halftime, secondHalf, finished }

LivePhase livePhase(AnalysisProjectRow p) {
  if (p.kickoffEpochMs == null) return LivePhase.notStarted;
  if (p.matchEndEpochMs != null) return LivePhase.finished;
  if (p.secondHalfKickoffEpochMs != null) return LivePhase.secondHalf;
  if (p.firstHalfEndEpochMs != null) return LivePhase.halftime;
  return LivePhase.firstHalf;
}

/// Marking is possible between the kickoff and the final whistle (halftime counts as first half).
bool liveCanMark(LivePhase phase) =>
    phase == LivePhase.firstHalf || phase == LivePhase.halftime || phase == LivePhase.secondHalf;

/// What the clock shows. The second half starts at the half duration; halftime and the end of the
/// match freeze it. Never negative.
int liveClockMs(AnalysisProjectRow p, int nowEpochMs) {
  final kickoff = p.kickoffEpochMs;
  if (kickoff == null) return 0;
  final second = p.secondHalfKickoffEpochMs;
  final end = p.matchEndEpochMs;
  final ms = second != null
      ? (p.halfDurationMs ?? kDefaultHalfMs) + matchElapsedMs(end ?? nowEpochMs, second)
      : matchElapsedMs(p.firstHalfEndEpochMs ?? end ?? nowEpochMs, kickoff);
  return ms < 0 ? 0 : ms;
}

/// A running match whose clock cannot be right: before its kickoff, or far too long.
bool liveClockNegative(AnalysisProjectRow p, int nowEpochMs) =>
    p.isMatchActive && p.kickoffEpochMs != null && matchElapsedMs(nowEpochMs, p.kickoffEpochMs!) < 0;

bool liveClockTooLong(AnalysisProjectRow p, int nowEpochMs) =>
    p.isMatchActive && p.kickoffEpochMs != null && matchElapsedMs(nowEpochMs, p.kickoffEpochMs!) > kMaxMatchMs;

/// Detects a change of the device clock by comparing how far it advanced against a stopwatch.
class ClockWatch {
  int? _wall;
  Duration _mono = Duration.zero;

  /// Forget the baseline (the app was in the background: the stopwatch may have stopped).
  void reset() => _wall = null;

  /// Milliseconds the wall clock moved beyond the stopwatch since the previous sample, when that
  /// is more than [kClockJumpMs]; null otherwise.
  int? sample(int nowEpochMs, Duration mono) {
    final wall = _wall;
    final drift = wall == null ? 0 : (nowEpochMs - wall) - (mono - _mono).inMilliseconds;
    _wall = nowEpochMs;
    _mono = mono;
    return drift.abs() > kClockJumpMs ? drift : null;
  }
}
