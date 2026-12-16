import 'package:flutter/foundation.dart';

import '../library/data/library_database.dart';
import 'club_role.dart';

/// What the active coach may see: the single contract the rest of the app consumes.
///
/// NOTE: this is interface visibility, not security. Everything stays in the local database; the
/// scope only decides which teams, sessions and clips the screens list.
@immutable
class ClubScope {
  const ClubScope({
    this.clubId,
    this.coachId,
    this.coachName = '',
    this.isOwner = true,
    this.assignments = const [],
    this.restricted = false,
  });

  /// No club configured yet (or still loading): nothing is hidden.
  static const open = ClubScope();

  /// A coach profile exists but the club could not be read (loading with a known active coach, or
  /// a read error): nothing is shown rather than everything. Interface visibility, not security.
  static const closed = ClubScope(isOwner: false, restricted: true);

  final String? clubId;
  final String? coachId;
  final String coachName;

  /// The active coach is the person who owns this device's profile.
  final bool isOwner;
  final List<TeamAssignmentRow> assignments;

  /// False for [open]: no filtering at all.
  final bool restricted;

  bool get isClubAdmin => !restricted || assignments.any((a) => a.role == ClubRole.clubAdmin);

  /// Teams the coach has an assignment in; null when they see every team (club administrator).
  Set<String>? get visibleTeamIds =>
      isClubAdmin ? null : {for (final a in assignments) ?a.teamId};

  /// Whether sessions without a team (from before teams) are listed: the owner and administrators.
  bool get seesUnassigned => isClubAdmin || isOwner;

  bool canSeeTeam(String? teamId) {
    if (teamId == null) return seesUnassigned;
    final visible = visibleTeamIds;
    return visible == null || visible.contains(teamId);
  }

  /// The coach's role in [teamId]: the broadest one when they have several; the club-wide role for null.
  ClubRole? roleIn(String? teamId) {
    final roles = [
      for (final a in assignments)
        if (a.teamId == teamId || (teamId != null && a.role == ClubRole.clubAdmin)) a.role,
    ];
    if (roles.isEmpty) return null;
    return roles.reduce((a, b) => a.index <= b.index ? a : b);
  }

  /// The role stamped on what this coach authors: the club-wide one, else the first assignment.
  ClubRole? get primaryRole {
    if (assignments.isEmpty) return null;
    final sorted = [...assignments]..sort((a, b) => a.role.index.compareTo(b.role.index));
    return sorted.first.role;
  }

  @override
  bool operator ==(Object other) =>
      other is ClubScope &&
      other.clubId == clubId &&
      other.coachId == coachId &&
      other.coachName == coachName &&
      other.isOwner == isOwner &&
      other.restricted == restricted &&
      listEquals(other.assignments, assignments);

  @override
  int get hashCode => Object.hash(clubId, coachId, coachName, isOwner, restricted, Object.hashAll(assignments));
}
