/// Pure time arithmetic of the marks of a project: no Flutter, Drift or Riverpod.
library;

/// A window shorter than this cannot be cut (it falls outside the video, or is empty).
const kMinClipMs = 300;

/// Default margins around the instant of a live mark.
const kLiveDefaultPreMs = 10000;
const kLiveDefaultPostMs = 3000;

/// The video window of a mark: `[base - preMs + adjustMs, base + postMs + adjustMs]`.
///
/// `base` is [instantMs] plus [anchorFirstMs] (the video position of the first kickoff; it may be
/// negative). Without anchors [instantMs] is already a video position. In the second half
/// ([period] 2) with [anchorSecondMs] known, `base` is that anchor plus the time since the second
/// kickoff, which happened [secondHalfOffsetMs] after the first one; without it the first anchor
/// is used.
///
/// Both ends are kept within `0..durationMs` ([durationMs] null or 0: unknown, no upper limit), so
/// a mark outside the video gives a window shorter than [kMinClipMs].
({int startMs, int endMs}) resolveWindow({
  required int instantMs,
  required int preMs,
  required int postMs,
  int adjustMs = 0,
  int period = 1,
  int? anchorFirstMs,
  int? anchorSecondMs,
  int? secondHalfOffsetMs,
  int? durationMs,
}) {
  var base = instantMs + (anchorFirstMs ?? 0);
  if (period == 2 && anchorSecondMs != null && secondHalfOffsetMs != null) {
    base = anchorSecondMs + instantMs - secondHalfOffsetMs;
  }
  final max = durationMs != null && durationMs > 0 ? durationMs : null;
  int clamp(int v) => v < 0 ? 0 : (max != null && v > max ? max : v);
  final start = clamp(base - preMs + adjustMs);
  final end = clamp(base + postMs + adjustMs);
  return (startMs: start, endMs: end < start ? start : end);
}

/// Milliseconds since the kickoff. Negative when the device clock went back: the caller decides.
int matchElapsedMs(int nowEpochMs, int kickoffEpochMs) => nowEpochMs - kickoffEpochMs;
