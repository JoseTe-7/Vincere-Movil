import 'dart:convert';

/// Pure logic of the YouTube marking pad: windows, tag lists and timestamps.

/// Seconds the pad offers before and after the current instant.
const youtubePadSeconds = [3, 5, 10, 15];

/// The mark around [positionMs]: [preSeconds] before and [postSeconds] after it, never below zero
/// nor past [durationMs] (0 = unknown), and at least one second long.
({int startMs, int endMs}) markWindow(
  int positionMs, {
  required int preSeconds,
  required int postSeconds,
  int durationMs = 0,
}) {
  final at = positionMs < 0 ? 0 : positionMs;
  var start = at - preSeconds * 1000;
  if (start < 0) start = 0;
  var end = at + postSeconds * 1000;
  if (durationMs > 0 && end > durationMs) end = durationMs;
  if (end < start + 1000) end = start + 1000;
  return (startMs: start, endMs: end);
}

/// `m:ss` or `h:mm:ss`.
String markTime(int ms) {
  final total = ms < 0 ? 0 : ms ~/ 1000;
  final h = total ~/ 3600, m = (total % 3600) ~/ 60, s = total % 60;
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
}

/// The tag ids stored in `LinkedMoments.tagIdsJson`; damaged values read as none.
List<String> markTagIds(String json) {
  try {
    final decoded = jsonDecode(json);
    if (decoded is List) return [for (final id in decoded) if (id is String) id];
  } catch (_) {}
  return const [];
}

/// The `LinkedMoments.sessionId` of a video.
String youtubeSessionId(String videoId) => 'yt:$videoId';
