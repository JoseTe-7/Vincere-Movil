import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'club_author.dart';
import 'club_labels.dart';
import 'club_role.dart';

/// Small «Name · Role» pill with the author's initials, coloured by role. [name] may already
/// carry the role («Ana · Primer entrenador», as old sessions store it); then [role] stays null.
class ClubAuthorChip extends StatelessWidget {
  const ClubAuthorChip({super.key, required this.name, this.role});

  final String name;
  final ClubRole? role;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = clubRoleColor(theme.colorScheme, role);
    final label = role == null ? name : '$name · ${clubRoleName(AppLocalizations.of(context), role!)}';
    final baseName = authorKey(name);
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(2, 2, 8, 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(
                radius: 8,
                backgroundColor: color,
                child: Text(
                  nameInitials(baseName),
                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: theme.colorScheme.surface, height: 1),
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
