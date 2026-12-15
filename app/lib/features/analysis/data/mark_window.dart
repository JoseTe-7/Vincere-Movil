import '../../library/data/library_database.dart';
import '../domain/analysis_kind.dart';
import '../domain/analysis_time.dart';
import 'project_periods.dart';

/// The video window of [mark] with the anchors of its [project] (see [videoShiftOf]). Only live
/// marks are anchored (the instant of a YouTube mark is already a video position), and older marks
/// without an instant keep their stored window (instant = startMs, pre = 0, post = endMs -
/// startMs). A live project not yet synchronized gives the window in match time.
({int startMs, int endMs}) resolveMarkWindow(LinkedMomentRow mark, AnalysisProjectRow? project, {int? durationMs}) {
  final live = mark.sourceType == liveSourceType ? project : null;
  final old = mark.instantMs == null;
  return resolveWindow(
    instantMs: mark.instantMs ?? mark.startMs,
    preMs: old ? 0 : mark.preMs ?? 0,
    postMs: old ? mark.endMs - mark.startMs : mark.postMs ?? 0,
    adjustMs: mark.adjustMs ?? 0,
    anchorFirstMs: live == null ? null : videoShiftOf(live, mark.period ?? 1),
    durationMs: durationMs,
  );
}
