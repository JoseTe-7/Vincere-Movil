import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'club_role.dart';

/// Localized name of a club role.
String clubRoleName(AppLocalizations l10n, ClubRole role) => switch (role) {
      ClubRole.clubAdmin => l10n.clubRoleClubAdmin,
      ClubRole.headCoach => l10n.clubRoleHeadCoach,
      ClubRole.assistantCoach => l10n.clubRoleAssistantCoach,
      ClubRole.analyst => l10n.clubRoleAnalyst,
      ClubRole.goalkeeperCoach => l10n.clubRoleGoalkeeperCoach,
      ClubRole.monitor => l10n.clubRoleMonitor,
    };

/// The colour of a role, taken from the active theme so it reads in Light, Dark and Azul Vincere.
Color clubRoleColor(ColorScheme scheme, ClubRole? role) => switch (role) {
      ClubRole.clubAdmin => scheme.primary,
      ClubRole.headCoach => scheme.secondary,
      ClubRole.assistantCoach => scheme.tertiary,
      ClubRole.analyst => Color.lerp(scheme.primary, scheme.secondary, 0.5)!,
      ClubRole.goalkeeperCoach => Color.lerp(scheme.secondary, scheme.tertiary, 0.5)!,
      ClubRole.monitor => Color.lerp(scheme.tertiary, scheme.primary, 0.5)!,
      null => scheme.outline,
    };

/// Up to two initials of a name.
String nameInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}

/// Localized name of a team gender (`male`, `female`, `mixed`); [AppLocalizations.clubGenderNone] otherwise.
String clubGenderName(AppLocalizations l10n, String? gender) => switch (gender) {
      'male' => l10n.clubGenderMale,
      'female' => l10n.clubGenderFemale,
      'mixed' => l10n.clubGenderMixed,
      _ => l10n.clubGenderNone,
    };
