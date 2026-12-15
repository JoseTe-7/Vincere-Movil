/// The periods of a live project, as stored in [AnalysisProjectRow]: periods 1 and 2 keep their
/// own columns (kickoff, end of the first half, second kickoff and the two anchors); the end of the
/// second one, the periods from the third on and their anchors are JSON. Every `with...` returns a
/// new row and leaves `updatedAt` to the caller.
library;

import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../../library/data/library_database.dart' show AnalysisProjectRow;
import '../domain/analysis_kind.dart';
import '../domain/match_periods.dart';

/// Period length of an older match without one.
const _kDefaultPeriodMs = 30 * 60 * 1000;

/// `periodCount` null: a match from before formats, two halves.
MatchFormat matchFormatOf(AnalysisProjectRow project) {
  final count = project.periodCount ?? 2;
  return count == 0
      ? MatchFormat.free
      : MatchFormat(count: count, periodMs: project.halfDurationMs ?? _kDefaultPeriodMs);
}

/// `extraPeriodsJson` by period number: start and end. Null when it cannot be read: it is then
/// never rewritten, so the stored text survives.
Map<int, ({int? s, int? e})>? _extras(AnalysisProjectRow project) {
  final out = <int, ({int? s, int? e})>{};
  try {
    for (final item in jsonDecode(project.extraPeriodsJson ?? '[]') as List) {
      final map = item as Map<String, dynamic>;
      out[(map['n'] as num).toInt()] = (s: (map['s'] as num?)?.toInt(), e: (map['e'] as num?)?.toInt());
    }
  } catch (_) {
    return null;
  }
  return out;
}

String _encodeExtras(Map<int, ({int? s, int? e})> extras) => jsonEncode([
      for (final n in extras.keys.toList()..sort())
        {'n': n, 's': ?extras[n]!.s, 'e': ?extras[n]!.e},
    ]);

Map<int, int> _extraAnchors(AnalysisProjectRow project) {
  try {
    return {
      for (final e in (jsonDecode(project.extraAnchorsJson ?? '{}') as Map<String, dynamic>).entries)
        int.parse(e.key): (e.value as num).toInt(),
    };
  } catch (_) {
    return {};
  }
}

String _encodeAnchors(Map<int, int> anchors) =>
    jsonEncode({for (final n in anchors.keys.toList()..sort()) '$n': anchors[n]});

/// Video position of the start of each anchored period, whether or not it has a start time.
Map<int, int> periodAnchorsOf(AnalysisProjectRow project) => {
      1: ?project.anchorFirstMs,
      2: ?project.anchorSecondMs,
      ..._extraAnchors(project),
    };

/// The started periods in order; empty before the kickoff. A period left open by the final whistle
/// keeps a null end (`matchEndEpochMs` is its end).
List<MatchPeriod> matchPeriodsOf(AnalysisProjectRow project) {
  final kickoff = project.kickoffEpochMs;
  if (kickoff == null) return const [];
  final extras = _extras(project) ?? const {};
  final anchors = periodAnchorsOf(project);
  final second = project.secondHalfKickoffEpochMs;
  return [
    MatchPeriod(n: 1, startEpochMs: kickoff, endEpochMs: project.firstHalfEndEpochMs, anchorMs: anchors[1]),
    if (second != null) MatchPeriod(n: 2, startEpochMs: second, endEpochMs: extras[2]?.e, anchorMs: anchors[2]),
    for (final n in extras.keys.toList()..sort())
      if (n > 2 && extras[n]!.s != null)
        MatchPeriod(n: n, startEpochMs: extras[n]!.s!, endEpochMs: extras[n]!.e, anchorMs: anchors[n]),
  ];
}

/// Number of the last started period: the `period` of a new mark (0 before the kickoff).
int currentPeriodOf(AnalysisProjectRow project) {
  final periods = matchPeriodsOf(project);
  return periods.isEmpty ? 0 : periods.last.n;
}

/// The stored mode; without one, one anchor per period if any beyond the first exists, else single
/// (both give the same windows then).
VideoSyncMode videoSyncModeOf(AnalysisProjectRow project) =>
    project.syncMode ??
    (periodAnchorsOf(project).keys.any((n) => n > 1) ? VideoSyncMode.perPeriod : VideoSyncMode.single);

/// [videoShiftMs] of the live [project] for a mark of [period].
int videoShiftOf(AnalysisProjectRow project, int period) => videoShiftMs(
      period: period,
      anchorFirstMs: project.anchorFirstMs,
      kickoffEpochMs: project.kickoffEpochMs,
      periods: matchPeriodsOf(project),
      mode: videoSyncModeOf(project),
    );

/// Period [n] starts at [atEpochMs] (1: the kickoff).
AnalysisProjectRow withPeriodStarted(AnalysisProjectRow project, int n, int atEpochMs) {
  RangeError.checkValueInInterval(n, 1, kMaxPeriods, 'n');
  if (n == 1) return project.copyWith(kickoffEpochMs: Value(atEpochMs));
  if (n == 2) return project.copyWith(secondHalfKickoffEpochMs: Value(atEpochMs));
  final extras = _extras(project);
  if (extras == null) return project;
  extras[n] = (s: atEpochMs, e: extras[n]?.e);
  return project.copyWith(extraPeriodsJson: Value(_encodeExtras(extras)));
}

/// Period [n] ends at [atEpochMs].
AnalysisProjectRow withPeriodEnded(AnalysisProjectRow project, int n, int atEpochMs) {
  RangeError.checkValueInInterval(n, 1, kMaxPeriods, 'n');
  if (n == 1) return project.copyWith(firstHalfEndEpochMs: Value(atEpochMs));
  final extras = _extras(project);
  if (extras == null) return project;
  extras[n] = (s: extras[n]?.s, e: atEpochMs);
  return project.copyWith(extraPeriodsJson: Value(_encodeExtras(extras)));
}

/// Sets (null: removes) the video position of the start of period [n].
AnalysisProjectRow withAnchor(AnalysisProjectRow project, int n, int? anchorMs) {
  RangeError.checkValueInInterval(n, 1, kMaxPeriods, 'n');
  if (n == 1) return project.copyWith(anchorFirstMs: Value(anchorMs));
  if (n == 2) return project.copyWith(anchorSecondMs: Value(anchorMs));
  final anchors = _extraAnchors(project);
  anchorMs == null ? anchors.remove(n) : anchors[n] = anchorMs;
  return project.copyWith(extraAnchorsJson: Value(_encodeAnchors(anchors)));
}

/// Without any anchor (the video changed). The sync mode is kept.
AnalysisProjectRow withoutAnchors(AnalysisProjectRow project) => project.copyWith(
      anchorFirstMs: const Value(null),
      anchorSecondMs: const Value(null),
      extraAnchorsJson: const Value('{}'),
    );

/// Every instant of the clock moved by [deltaMs] (the device clock jumped).
AnalysisProjectRow withShiftedClock(AnalysisProjectRow project, int deltaMs) {
  int? move(int? v) => v == null ? null : v + deltaMs;
  final extras = _extras(project);
  return project.copyWith(
    kickoffEpochMs: Value(move(project.kickoffEpochMs)),
    firstHalfEndEpochMs: Value(move(project.firstHalfEndEpochMs)),
    secondHalfKickoffEpochMs: Value(move(project.secondHalfKickoffEpochMs)),
    matchEndEpochMs: Value(move(project.matchEndEpochMs)),
    extraPeriodsJson: project.extraPeriodsJson == null || extras == null
        ? const Value.absent()
        : Value(_encodeExtras({for (final e in extras.entries) e.key: (s: move(e.value.s), e: move(e.value.e))})),
  );
}
