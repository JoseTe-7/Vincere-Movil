import '../../library/data/library_database.dart';
import '../domain/analysis_kind.dart';
import '../domain/analysis_time.dart';

/// The video window of [mark] with the anchors of its [project]. Only live marks are anchored (the
/// instant of a YouTube mark is already a video position), and older marks without an instant keep
/// their stored window (instant = startMs, pre = 0, post = endMs - startMs). A live project not yet
/// synchronized gives the window in match time.
({int startMs, int endMs}) resolveMarkWindow(LinkedMomentRow mark, AnalysisProjectRow? project, {int? durationMs}) {
  final live = mark.sourceType == liveSourceType ? project : null;
  final kickoff = live?.kickoffEpochMs;
  final second = live?.secondHalfKickoffEpochMs;
  final old = mark.instantMs == null;
  return resolveWindow(
    instantMs: mark.instantMs ?? mark.startMs,
    preMs: old ? 0 : mark.preMs ?? 0,
    postMs: old ? mark.endMs - mark.startMs : mark.postMs ?? 0,
    adjustMs: mark.adjustMs ?? 0,
    period: mark.period ?? 1,
    anchorFirstMs: live?.anchorFirstMs,
    anchorSecondMs: live?.anchorSecondMs,
    secondHalfOffsetMs: kickoff == null || second == null ? null : second - kickoff,
    durationMs: durationMs,
  );
}
