/// Match clock of a live project. Every value is derived from the persisted epoch instants and the
/// "now" given by the caller: nothing is accumulated.
library;

import '../../analysis/data/project_periods.dart';
import '../../analysis/domain/analysis_time.dart';
import '../../library/data/library_database.dart' show AnalysisProjectRow;

/// A match running longer than this is pointed out (nothing is changed).
const kMaxMatchMs = 4 * 60 * 60 * 1000;

/// Wall clock vs stopwatch difference that counts as a changed device clock.
const kClockJumpMs = 5000;

/// [paused] is the break between two periods.
enum LivePhase { notStarted, playing, paused, finished }

LivePhase livePhase(AnalysisProjectRow p) {
  final periods = matchPeriodsOf(p);
  if (periods.isEmpty) return LivePhase.notStarted;
  if (p.matchEndEpochMs != null) return LivePhase.finished;
  return periods.last.endEpochMs == null ? LivePhase.playing : LivePhase.paused;
}

/// Marking is possible between the kickoff and the final whistle (a break counts as the period
/// that has just ended).
bool liveCanMark(LivePhase phase) => phase == LivePhase.playing || phase == LivePhase.paused;

int _since(int from, int to) {
  final ms = matchElapsedMs(to, from);
  return ms < 0 ? 0 : ms;
}

/// The big clock: time since the kickoff, breaks included. Only the final whistle freezes it.
int liveClockMs(AnalysisProjectRow p, int nowEpochMs) {
  final kickoff = p.kickoffEpochMs;
  return kickoff == null ? 0 : _since(kickoff, p.matchEndEpochMs ?? nowEpochMs);
}

/// Time played in the current (or last) period.
int livePeriodMs(AnalysisProjectRow p, int nowEpochMs) {
  final period = matchPeriodsOf(p).lastOrNull;
  if (period == null) return 0;
  return _since(period.startEpochMs, period.endEpochMs ?? p.matchEndEpochMs ?? nowEpochMs);
}

/// Time since the last period ended; 0 while one is being played.
int liveBreakMs(AnalysisProjectRow p, int nowEpochMs) {
  final end = matchPeriodsOf(p).lastOrNull?.endEpochMs;
  return end == null ? 0 : _since(end, p.matchEndEpochMs ?? nowEpochMs);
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
