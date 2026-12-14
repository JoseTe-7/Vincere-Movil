import 'dart:convert';

/// `m:ss` or `h:mm:ss`.
String markTime(int ms) {
  final total = ms < 0 ? 0 : ms ~/ 1000;
  final h = total ~/ 3600, m = (total % 3600) ~/ 60, s = total % 60;
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
}

/// The ids stored in `LinkedMoments.tagIdsJson` or `playerIdsJson`; null or damaged values read as
/// none.
List<String> markTagIds(String? json) {
  if (json == null) return const [];
  try {
    final decoded = jsonDecode(json);
    if (decoded is List) return [for (final id in decoded) if (id is String) id];
  } catch (_) {}
  return const [];
}
