import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation_leading.dart';
import '../../l10n/app_localizations.dart';
import '../library/data/clip_meta.dart';
import '../library/labels.dart';
import '../library/library_providers.dart';
import '../quicktag/quick_tag_pad.dart';
import '../teams/team_catalog.dart';
import '../viewer/ui/clip_list.dart';
import 'clip_filter.dart';
import 'dossier.dart';
import 'library_clips_provider.dart';

/// One selectable value of a filter group.
class _Option {
  const _Option({required this.key, required this.value, required this.label, this.color});

  final String key;
  final String value;
  final String label;
  final Color? color;
}

/// Picks clips from the whole library: instant text search plus filters by team, session, tag
/// folder, rating, player and tag. Shows readable names and the real colour of every tag.
class DossierClipPicker extends ConsumerStatefulWidget {
  const DossierClipPicker({super.key, required this.dossier});

  final Dossier dossier;

  static Route<List<String>> route(Dossier dossier) =>
      MaterialPageRoute<List<String>>(builder: (_) => DossierClipPicker(dossier: dossier));

  @override
  ConsumerState<DossierClipPicker> createState() => _DossierClipPickerState();
}

class _DossierClipPickerState extends ConsumerState<DossierClipPicker> {
  ClipFilter _filter = const ClipFilter();
  final _selected = <String>[];
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _update(ClipFilter filter) => setState(() => _filter = filter);

  void _clear() {
    _search.clear();
    _update(const ClipFilter());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = ref.watch(libraryClipsProvider);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final playersByTeam = ref.watch(teamPlayersProvider).value ?? const <String, List<TeamPlayerSummary>>{};
    final templates = ref.watch(libraryTemplatesProvider).value ?? const [];
    final already = {for (final i in widget.dossier.items) i.clipId};

    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: const Text('Añadir clips'),
        actions: [
          if (!_filter.isEmpty)
            TextButton(
              key: const ValueKey('dossier-picker-clear'),
              onPressed: _clear,
              child: Text(l10n.dossierFilterClear),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            key: const ValueKey('dossier-picker-add'),
            onPressed: _selected.isEmpty ? null : () => Navigator.pop(context, _selected),
            child: Text(_selected.isEmpty ? 'Selecciona clips' : 'Añadir ${_selected.length} clips'),
          ),
        ),
      ),
      body: all.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.libraryLoadError)),
        data: (clips) {
          final visible = _filter.apply(clips);
          final teamOptions = [
            for (final t in teams) _Option(key: 'dossier-team-${t.id}', value: t.id, label: t.name),
          ];
          final sessions = <String, SessionLite>{};
          for (final c in clips) {
            sessions[c.session.id] = SessionLite(c.session.name, c.session.startedAt);
          }
          final sessionOptions = [
            for (final e in (sessions.entries.toList()..sort((a, b) => b.value.at.compareTo(a.value.at))))
              _Option(key: 'dossier-session-${e.key}', value: e.key, label: e.value.name),
          ];
          final usedTemplates = {for (final c in clips) ?c.templateId};
          final folderOptions = [
            for (final t in templates)
              if (usedTemplates.contains(t.id))
                _Option(key: 'dossier-folder-${t.id}', value: t.id, label: templateLabel(l10n, t)),
          ];
          final tagColors = <String, Color>{};
          for (final c in clips) {
            for (final t in c.tags) {
              tagColors.putIfAbsent(t.label(l10n), () => t.colour);
            }
          }
          final tagOptions = [
            for (final name in (tagColors.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()))))
              _Option(key: 'dossier-tag-$name', value: name, label: name, color: tagColors[name]),
          ];
          final authorNames = {for (final c in clips) ?c.authorName}.toList()
            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
          final authorOptions = [
            for (final name in authorNames) _Option(key: 'dossier-author-$name', value: name, label: name),
          ];
          final playerOptions = [
            for (final e in playersByTeam.entries)
              if (_filter.teamIds.isEmpty || _filter.teamIds.contains(e.key))
                for (final p in e.value)
                  _Option(key: 'dossier-player-${p.id}', value: p.name, label: '${p.number} ${p.name}'),
          ];

          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: TextField(
                key: const ValueKey('dossier-picker-text'),
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.dossierPickerSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: _filter.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            _update(_filter.copyWith(text: ''));
                          },
                        ),
                ),
                onChanged: (v) => _update(_filter.copyWith(text: v)),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                key: const ValueKey('dossier-filter-bar'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                children: [
                  for (final rating in ClipRating.values)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: FilterChip(
                        key: ValueKey('dossier-rating-${rating.name}'),
                        avatar: Icon(ratingIcon(rating), size: 18, color: ratingColor(context, rating)),
                        label: Text(rating.label),
                        selected: _filter.ratings.contains(rating),
                        onSelected: (_) => _update(_filter.copyWith(ratings: toggled(_filter.ratings, rating))),
                      ),
                    ),
                  _groupChip('dossier-filter-team', l10n.dossierFilterTeam, teamOptions, _filter.teamIds, _Group.teams),
                  _groupChip('dossier-filter-session', l10n.dossierFilterSession, sessionOptions, _filter.sessionIds, _Group.sessions),
                  _groupChip('dossier-filter-folder', l10n.dossierFilterFolder, folderOptions, _filter.templateIds, _Group.folders),
                  _groupChip('dossier-filter-player', l10n.dossierFilterPlayer, playerOptions, _filter.players, _Group.players),
                  _groupChip('dossier-filter-tags', l10n.dossierFilterTags, tagOptions, _filter.tags, _Group.tags),
                  if (authorOptions.length > 1)
                    _groupChip('dossier-filter-author', l10n.clubAuthorFilter, authorOptions, _filter.authors, _Group.authors),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: visible.isEmpty
                  ? const Center(child: Text('Ningún clip coincide con los filtros.'))
                  : ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, i) {
                        final c = visible[i];
                        final isIn = already.contains(c.id);
                        final picked = _selected.contains(c.id);
                        final title = c.entry.clip.title ??
                            clipName(l10n, c.tags.firstOrNull, c.entry.clip.requestedAt);
                        final rating = c.rating;
                        return CheckboxListTile(
                          key: ValueKey('dossier-pick-${c.id}'),
                          value: isIn || picked,
                          onChanged: isIn
                              ? null
                              : (v) => setState(() => v == true ? _selected.add(c.id) : _selected.remove(c.id)),
                          title: Row(children: [
                            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                            if (rating != null)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(start: 6),
                                child: Icon(ratingIcon(rating), size: 16, color: ratingColor(context, rating)),
                              ),
                          ]),
                          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              [
                                c.session.name,
                                if (c.playerName != null) '${c.playerNumber ?? ''} ${c.playerName}'.trim(),
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (c.tags.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Wrap(spacing: 8, children: [
                                  for (final t in c.tags)
                                    Row(mainAxisSize: MainAxisSize.min, children: [
                                      Icon(Icons.circle, size: 9, color: t.colour),
                                      const SizedBox(width: 4),
                                      Text(t.label(l10n), style: theme.textTheme.bodySmall),
                                    ]),
                                ]),
                              ),
                          ]),
                          secondary: isIn ? const Icon(Icons.playlist_add_check) : null,
                        );
                      },
                    ),
            ),
          ]);
        },
      ),
    );
  }

  /// A dropdown-like chip that opens a multi-select sheet; hidden when there is nothing to pick.
  Widget _groupChip(String key, String title, List<_Option> options, Set<String> selected, _Group group) {
    if (options.isEmpty && selected.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: FilterChip(
        key: ValueKey(key),
        label: Text(selected.isEmpty ? title : '$title (${selected.length})'),
        selected: selected.isNotEmpty,
        showCheckmark: false,
        deleteIcon: const Icon(Icons.arrow_drop_down),
        onDeleted: () => _openSheet(title, options, group),
        onSelected: (_) => _openSheet(title, options, group),
      ),
    );
  }

  Future<void> _openSheet(String title, List<_Option> options, _Group group) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) {
          final l10n = AppLocalizations.of(context);
          final selected = group.read(_filter);
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
                  child: Row(children: [
                    Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
                    if (selected.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          _update(group.write(_filter, const {}));
                          setSheet(() {});
                        },
                        child: Text(l10n.dossierFilterClear),
                      ),
                    TextButton(onPressed: () => Navigator.pop(sheetContext), child: Text(l10n.dossierFilterDone)),
                  ]),
                ),
                Flexible(
                  child: ListView(shrinkWrap: true, children: [
                    for (final o in options)
                      CheckboxListTile(
                        key: ValueKey(o.key),
                        dense: true,
                        value: selected.contains(o.value),
                        secondary: o.color == null ? null : Icon(Icons.circle, size: 14, color: o.color),
                        title: Text(o.label),
                        onChanged: (_) {
                          _update(group.write(_filter, toggled(group.read(_filter), o.value)));
                          setSheet(() {});
                        },
                      ),
                  ]),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// The filter groups edited through a sheet of options.
enum _Group {
  teams,
  sessions,
  folders,
  players,
  tags,
  authors;

  Set<String> read(ClipFilter f) => switch (this) {
        teams => f.teamIds,
        sessions => f.sessionIds,
        folders => f.templateIds,
        players => f.players,
        tags => f.tags,
        authors => f.authors,
      };

  ClipFilter write(ClipFilter f, Set<String> v) => switch (this) {
        teams => f.copyWith(teamIds: v),
        sessions => f.copyWith(sessionIds: v),
        folders => f.copyWith(templateIds: v),
        players => f.copyWith(players: v),
        tags => f.copyWith(tags: v),
        authors => f.copyWith(authors: v),
      };
}

/// Name and start of a session, to list the session filter newest first.
class SessionLite {
  const SessionLite(this.name, this.at);

  final String name;
  final DateTime at;
}
