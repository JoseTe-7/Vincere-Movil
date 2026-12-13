import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/club/club_scope.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

TeamAssignmentRow a(String id, String? teamId, ClubRole role) =>
    TeamAssignmentRow(id: id, clubId: 'c', coachId: 'coach', teamId: teamId, role: role);

ClubScope scope(List<TeamAssignmentRow> list) =>
    ClubScope(clubId: 'c', coachId: 'coach', assignments: list, restricted: true);

void main() {
  test('monitor is the last role and parses by name', () {
    expect(ClubRole.values.last, ClubRole.monitor);
    expect(ClubRole.parse('monitor'), ClubRole.monitor);
    expect(ClubRole.parse('headCoach'), ClubRole.headCoach);
  });

  test('a monitor only sees the teams they are assigned to', () {
    final s = scope([a('1', 't1', ClubRole.monitor)]);
    expect(s.isClubAdmin, isFalse);
    expect(s.visibleTeamIds, {'t1'});
    expect(s.canSeeTeam('t1'), isTrue);
    expect(s.canSeeTeam('t2'), isFalse);
    expect(s.roleIn('t1'), ClubRole.monitor);
    expect(s.roleIn('t2'), isNull);
  });

  test('several teams with a different role in each; isolated per team', () {
    final s = scope([
      a('1', 't1', ClubRole.headCoach),
      a('2', 't2', ClubRole.assistantCoach),
      a('3', 't3', ClubRole.monitor),
    ]);
    expect(s.visibleTeamIds, {'t1', 't2', 't3'});
    expect(s.roleIn('t1'), ClubRole.headCoach);
    expect(s.roleIn('t2'), ClubRole.assistantCoach);
    expect(s.roleIn('t3'), ClubRole.monitor);
    expect(s.roleIn('t4'), isNull);
    expect(s.primaryRole, ClubRole.headCoach);
  });

  test('several roles in one team resolve to the broadest', () {
    final s = scope([a('1', 't1', ClubRole.monitor), a('2', 't1', ClubRole.analyst), a('3', 't1', ClubRole.assistantCoach)]);
    expect(s.roleIn('t1'), ClubRole.assistantCoach);
  });

  test('club admin sees every team and is admin everywhere', () {
    final s = scope([a('1', null, ClubRole.clubAdmin)]);
    expect(s.isClubAdmin, isTrue);
    expect(s.visibleTeamIds, isNull);
    expect(s.canSeeTeam('anything'), isTrue);
    expect(s.roleIn('t9'), ClubRole.clubAdmin);
    expect(s.roleIn(null), ClubRole.clubAdmin);
  });

  test('admin plus a team role: the admin role is the broadest', () {
    final s = scope([a('1', 't1', ClubRole.monitor), a('2', null, ClubRole.clubAdmin)]);
    expect(s.roleIn('t1'), ClubRole.clubAdmin);
  });

  test('closed scope shows nothing, open scope everything', () {
    expect(ClubScope.closed.visibleTeamIds, <String>{});
    expect(ClubScope.closed.canSeeTeam('t1'), isFalse);
    expect(ClubScope.open.visibleTeamIds, isNull);
  });
}
