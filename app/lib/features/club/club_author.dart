import 'club_role.dart';

/// The author of a clip: its own author, else the session's default author (old clips). The name
/// of a session author may already carry the role («Ana · Primer entrenador»); then role is null.
({String name, ClubRole? role})? clipAuthorOf({String? clipAuthor, ClubRole? clipRole, String? sessionAuthor}) {
  final own = clipAuthor?.trim();
  if (own != null && own.isNotEmpty) return (name: own, role: clipRole);
  final fallback = sessionAuthor?.trim();
  if (fallback != null && fallback.isNotEmpty) return (name: fallback, role: null);
  return null;
}

/// The person's name without a «· Role» suffix; the key authors are filtered by.
String authorKey(String name) => name.split(' · ').first.trim();
