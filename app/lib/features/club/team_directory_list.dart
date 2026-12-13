import 'package:flutter/material.dart';

import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../teams/team_catalog.dart';
import 'club_labels.dart';
import 'team_directory.dart';

/// Searchable list of teams grouped by category and gender, built lazily so a club with ~30 teams
/// (or many more) stays smooth. Pure UI over [TeamSummary]: the caller decides what a tap does.
///
/// With [multiSelect] a trailing check box reflects [selectedIds]; otherwise a check marks the
/// single selected team.
class TeamDirectoryList extends StatefulWidget {
  const TeamDirectoryList({
    super.key,
    required this.teams,
    required this.onTap,
    this.selectedIds = const {},
    this.multiSelect = false,
    this.autofocusSearch = false,
  });

  final List<TeamSummary> teams;
  final Set<String> selectedIds;
  final ValueChanged<TeamSummary> onTap;
  final bool multiSelect;
  final bool autofocusSearch;

  @override
  State<TeamDirectoryList> createState() => _TeamDirectoryListState();
}

class _TeamDirectoryListState extends State<TeamDirectoryList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final groups = groupTeamSummaries(widget.teams, query: _query);
    // Flatten to a header/row sequence so ListView.builder only builds what is on screen.
    final entries = <Object>[
      for (final g in groups) ...[g, ...g.teams],
    ];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: TextField(
          key: const ValueKey('team-directory-search'),
          autofocus: widget.autofocusSearch,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.clubTeamsSearch,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _query = ''),
                  ),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      Expanded(
        child: entries.isEmpty
            ? Center(
                child: Text(l10n.clubTeamsNoResults,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              )
            : ListView.builder(
                key: const ValueKey('team-directory-list'),
                itemCount: entries.length,
                itemBuilder: (context, i) {
                  final e = entries[i];
                  if (e is TeamSummaryGroup) {
                    final title = e.category.isEmpty ? l10n.clubTeamsNoCategory : e.category;
                    return SectionHeader(
                      e.gender == null ? title : '$title · ${clubGenderName(l10n, e.gender)}',
                    );
                  }
                  final team = e as TeamSummary;
                  final selected = widget.selectedIds.contains(team.id);
                  final nextIsRow = i + 1 < entries.length && entries[i + 1] is TeamSummary;
                  return AppListRow(
                    key: ValueKey('team-row-${team.id}'),
                    title: team.name,
                    divider: nextIsRow,
                    onTap: () => widget.onTap(team),
                    trailing: widget.multiSelect
                        ? Icon(selected ? Icons.check_box : Icons.check_box_outline_blank,
                            color: selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant)
                        : (selected ? Icon(Icons.check, color: theme.colorScheme.primary) : null),
                  );
                },
              ),
      ),
    ]);
  }
}
