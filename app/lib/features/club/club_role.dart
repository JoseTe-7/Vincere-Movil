import '../profile/staff_role.dart';

/// Role of a coach inside a club, per team. Stored by [name] (text) in the library database.
enum ClubRole {
  clubAdmin,
  headCoach,
  assistantCoach,
  analyst,
  goalkeeperCoach,

  /// Added last: the database stores the enum by name, so existing rows are unaffected.
  monitor;

  /// The club role that matches a device profile's [StaffRole]. A fitness coach has no role of
  /// their own and counts as an assistant.
  static ClubRole fromStaff(StaffRole role) => switch (role) {
        StaffRole.headCoach => ClubRole.headCoach,
        StaffRole.assistantCoach => ClubRole.assistantCoach,
        StaffRole.tacticalAnalyst => ClubRole.analyst,
        StaffRole.goalkeeperCoach => ClubRole.goalkeeperCoach,
        StaffRole.fitnessCoach => ClubRole.assistantCoach,
      };

  static ClubRole? parse(String? name) {
    for (final r in values) {
      if (r.name == name) return r;
    }
    return null;
  }
}
