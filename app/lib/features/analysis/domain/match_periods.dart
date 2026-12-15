/// Periods of a match and how they map to its video: no Flutter, Drift or Riverpod.
library;

import 'analysis_kind.dart';

/// Periods a match may have, the extra ones included.
const kMaxPeriods = 20;

/// Limits of a custom format.
const kMaxFormatPeriods = 12;
const kMaxPeriodMinutes = 90;

/// One started period. [anchorMs] is the video position of its start.
class MatchPeriod {
  const MatchPeriod({required this.n, required this.startEpochMs, this.endEpochMs, this.anchorMs});

  /// 1, 2, 3...
  final int n;
  final int startEpochMs;

  /// Null while it is being played (or when the match finished without closing it).
  final int? endEpochMs;
  final int? anchorMs;

  @override
  bool operator ==(Object other) =>
      other is MatchPeriod &&
      other.n == n &&
      other.startEpochMs == startEpochMs &&
      other.endEpochMs == endEpochMs &&
      other.anchorMs == anchorMs;

  @override
  int get hashCode => Object.hash(n, startEpochMs, endEpochMs, anchorMs);

  @override
  String toString() => 'MatchPeriod($n, $startEpochMs, $endEpochMs, $anchorMs)';
}

/// What the match is expected to look like. Only a guide: periods can be added and nothing stops
/// by itself.
class MatchFormat {
  const MatchFormat({required this.count, required this.periodMs});

  const MatchFormat.minutes(int count, int minutes) : this(count: count, periodMs: minutes * 60 * 1000);

  /// No expected number of periods nor length.
  static const free = MatchFormat(count: 0, periodMs: null);

  static const twoByThirty = MatchFormat(count: 2, periodMs: 30 * 60 * 1000);
  static const twoByTwentyFive = MatchFormat(count: 2, periodMs: 25 * 60 * 1000);
  static const fourByTen = MatchFormat(count: 4, periodMs: 10 * 60 * 1000);

  /// Offered when creating a match; the first one is the default.
  static const presets = [twoByThirty, twoByTwentyFive, fourByTen];

  /// Expected periods; 0 in a [free] match.
  final int count;

  /// Length of each period; null in a [free] match.
  final int? periodMs;

  bool get isFree => count == 0;

  @override
  bool operator ==(Object other) => other is MatchFormat && other.count == count && other.periodMs == periodMs;

  @override
  int get hashCode => Object.hash(count, periodMs);

  @override
  String toString() => 'MatchFormat($count, $periodMs)';
}

/// What to add to the match time of a mark of [period] to get its video position.
///
/// [VideoSyncMode.single]: the video has no cuts, so the anchor of the first period places
/// everything. [VideoSyncMode.perPeriod]: the highest period up to [period] that has an anchor
/// places it (its anchor minus the time from the kickoff to its start), else the first anchor.
/// 0 without anchors: the result is then match time.
int videoShiftMs({
  required int period,
  int? anchorFirstMs,
  int? kickoffEpochMs,
  Iterable<MatchPeriod> periods = const [],
  VideoSyncMode mode = VideoSyncMode.perPeriod,
}) {
  MatchPeriod? best;
  if (mode == VideoSyncMode.perPeriod && kickoffEpochMs != null) {
    for (final p in periods) {
      if (p.n < 2 || p.n > period || p.anchorMs == null) continue;
      if (best == null || p.n > best.n) best = p;
    }
  }
  return best == null ? anchorFirstMs ?? 0 : best.anchorMs! - (best.startEpochMs - kickoffEpochMs!);
}
