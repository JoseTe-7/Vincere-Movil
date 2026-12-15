import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/ui_kit.dart';
import '../../core/capabilities.dart';
import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import '../library/data/clip_meta.dart';
import '../library/data/library_database.dart';
import '../library/data/templates.dart';
import '../library/labels.dart';
import '../library/library_providers.dart';
import '../library/presentation/library_page.dart' show SessionClipsPage;
import '../teams/team_catalog.dart';
import 'youtube_clip_export.dart';

/// "Export clips to the library": pick the marks, name the session, follow the export. Where clips
/// cannot be cut (web, iOS) it says so and offers the data files.
Future<void> showYoutubeExportSheet(
  BuildContext context, {
  required String projectId,
  required void Function(bool csv) exportData,
}) =>
    showAppSheet<void>(context, builder: (_) => YoutubeExportSheet(projectId: projectId, exportData: exportData));

class YoutubeExportSheet extends ConsumerStatefulWidget {
  const YoutubeExportSheet({super.key, required this.projectId, required this.exportData});

  final String projectId;
  final void Function(bool csv) exportData;

  @override
  ConsumerState<YoutubeExportSheet> createState() => _YoutubeExportSheetState();
}

class _YoutubeExportSheetState extends ConsumerState<YoutubeExportSheet> {
  int _step = 0;
  final _excluded = <String>{};
  final _tags = <String>{};
  final _players = <String>{};
  ClipRating? _rating;
  int? _period;
  final _name = TextEditingController();
  String? _teamId;
  String _templateId = BuiltInTemplates.generic;
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool _matches(LinkedMomentRow m) =>
      (_tags.isEmpty || markTagIds(m.tagIdsJson).any(_tags.contains)) &&
      (_players.isEmpty || markTagIds(m.playerIdsJson).any(_players.contains)) &&
      (_rating == null || m.rating == _rating!.name) &&
      (_period == null || (m.period ?? 1) == _period);

  Widget _padded(List<Widget> children) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!ref.watch(capabilitiesProvider).canCaptureYoutube) return _androidOnly(l10n);
    final export = ref.watch(youtubeClipExportProvider);
    if (export.phase != YoutubeExportPhase.idle) {
      if (export.projectId == widget.projectId) return _progress(l10n, export);
      if (export.running) return _padded([_title(l10n.ytxTitle), Text(l10n.ytxBlockedBusy)]);
    }
    final project = ref.watch(analysisProjectProvider(widget.projectId)).value;
    final marks = ref.watch(projectMarksProvider(widget.projectId)).value ?? const <LinkedMomentRow>[];
    if (project == null || marks.isEmpty) return _padded([_title(l10n.ytxTitle), Text(l10n.ytxNoMarks)]);
    final visible = [for (final m in marks) if (_matches(m)) m];
    final selected = [for (final m in visible) if (!_excluded.contains(m.id)) m.id];
    return _step == 0 ? _selection(l10n, project, marks, visible, selected) : _target(l10n, selected);
  }

  Widget _androidOnly(AppLocalizations l10n) {
    Widget button(bool csv) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FilledButton.tonalIcon(
            key: ValueKey(csv ? 'ytx-csv' : 'ytx-xml'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () {
              Navigator.pop(context);
              widget.exportData(csv);
            },
            icon: const Icon(Icons.table_chart_outlined),
            label: Text(csv ? l10n.dataExportCsv : l10n.dataExportXml),
          ),
        );
    return _padded(
        [_title(l10n.ytxTitle), Text(l10n.ytxAndroidOnlyBody), const SizedBox(height: 8), button(true), button(false)]);
  }

  Widget _selection(
    AppLocalizations l10n,
    AnalysisProjectRow project,
    List<LinkedMomentRow> marks,
    List<LinkedMomentRow> visible,
    List<String> selected,
  ) {
    final sets = ref.watch(markTagSetsProvider(l10n)).value ?? const <MarkTagSet>[];
    final tags = {
      for (final s in sets)
        for (final t in s.tags) t.id: t,
    };
    final rosters = ref.watch(teamRostersProvider).value ?? const <TeamRoster>[];
    final players = {
      for (final r in rosters)
        for (final p in r.players) p.id: p.shortLabel,
    };
    final usedTags = {for (final m in marks) ...markTagIds(m.tagIdsJson)}.where(tags.containsKey).toList();
    final usedPlayers = {for (final m in marks) ...markTagIds(m.playerIdsJson)}.where(players.containsKey).toList();
    final usedRatings = [for (final r in ClipRating.values) if (marks.any((m) => m.rating == r.name)) r];
    final periods = {for (final m in marks) m.period ?? 1}.toList()..sort();

    Widget group(String label, List<Widget> chips) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            Wrap(spacing: 8, children: chips),
          ]),
        );
    Widget chip(String key, String label, Set<String> set, String value) => FilterChip(
          key: ValueKey('ytx-filter-$key'),
          label: Text(label),
          selected: set.contains(value),
          onSelected: (on) => setState(() => on ? set.add(value) : set.remove(value)),
        );

    return _padded([
      _title(l10n.ytxTitle),
      Text(l10n.ytxOwnVideosWarning, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      if (usedTags.isNotEmpty)
        group(l10n.ytxFilterTags, [for (final id in usedTags) chip('tag-$id', tags[id]!.label(l10n), _tags, id)]),
      if (usedPlayers.isNotEmpty)
        group(l10n.ytxFilterPlayers, [for (final id in usedPlayers) chip('player-$id', players[id]!, _players, id)]),
      if (usedRatings.isNotEmpty)
        group(l10n.ytxFilterRating, [
          for (final r in usedRatings)
            ChoiceChip(
              key: ValueKey('ytx-filter-rating-${r.name}'),
              label: Text(ratingLabel(l10n, r)),
              selected: _rating == r,
              onSelected: (on) => setState(() => _rating = on ? r : null),
            ),
        ]),
      if (periods.length > 1)
        group(l10n.ytxFilterPeriod, [
          for (final period in <int?>[null, ...periods])
            ChoiceChip(
              key: ValueKey('ytx-filter-period-${period ?? 0}'),
              label: Text(period == null ? l10n.ytxFilterAll : '$period'),
              selected: _period == period,
              onSelected: (_) => setState(() => _period = period),
            ),
        ]),
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        TextButton(
          key: const ValueKey('ytx-all'),
          onPressed: () => setState(_excluded.clear),
          child: Text(l10n.ytxSelectAll),
        ),
        TextButton(
          key: const ValueKey('ytx-none'),
          onPressed: () => setState(() => _excluded.addAll(marks.map((m) => m.id))),
          child: Text(l10n.ytxSelectNone),
        ),
        Text(l10n.ytxSelected(selected.length, visible.length)),
      ]),
      if (visible.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(l10n.ytxNoMatches)),
      for (final mark in visible)
        CheckboxListTile(
          key: ValueKey('ytx-mark-${mark.id}'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: !_excluded.contains(mark.id),
          onChanged: (on) => setState(() => on == true ? _excluded.remove(mark.id) : _excluded.add(mark.id)),
          title: Text(mark.title ?? [for (final id in markTagIds(mark.tagIdsJson)) ?tags[id]?.label(l10n)].join(', ')),
          subtitle: Text(markTime(resolveMarkWindow(mark, project).startMs)),
        ),
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('ytx-next'),
        onPressed: selected.isEmpty
            ? null
            : () => setState(() {
                  _step = 1;
                  if (_name.text.isEmpty) _name.text = project.title;
                  _teamId ??= project.teamId;
                }),
        child: Text(l10n.ytxNext),
      ),
    ]);
  }

  Widget _target(AppLocalizations l10n, List<String> selected) {
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final templates = ref.watch(libraryTemplatesProvider).value ?? const <TemplateRow>[];
    return _padded([
      _title(l10n.ytxTitle),
      TextField(
        key: const ValueKey('ytx-name'),
        controller: _name,
        decoration: InputDecoration(labelText: l10n.ytxNameLabel, errorText: _nameError),
      ),
      const SizedBox(height: 12),
      PickerField<String>(
        label: l10n.ytxTeamLabel,
        noneLabel: l10n.ytpNoTeam,
        selected: teams.any((t) => t.id == _teamId) ? _teamId : null,
        items: [for (final t in teams) PickerItem(value: t.id, label: t.name)],
        onChanged: (value) => setState(() => _teamId = value),
      ),
      const SizedBox(height: 12),
      PickerField<String>(
        label: l10n.ytxTemplateLabel,
        selected: _templateId,
        items: [for (final t in templates) PickerItem(value: t.id, label: templateLabel(l10n, t))],
        onChanged: (value) => setState(() => _templateId = value ?? _templateId),
      ),
      const SizedBox(height: 12),
      Text(l10n.ytxKeepOpen, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('ytx-start'),
        onPressed: selected.isEmpty
            ? null
            : () {
                final name = _name.text.trim();
                if (name.isEmpty) {
                  setState(() => _nameError = l10n.ytxNameRequired);
                  return;
                }
                ref.read(youtubeClipExportProvider.notifier).start(
                      widget.projectId,
                      selected,
                      YoutubeExportTarget(
                        name: name,
                        templateId: _templateId,
                        teamId: _teamId,
                        playersNote: l10n.ytxNotesPlayers,
                      ),
                    );
              },
        child: Text(l10n.ytxStart(selected.length)),
      ),
      TextButton(onPressed: () => setState(() => _step = 0), child: Text(l10n.ytxBack)),
    ]);
  }

  String _error(AppLocalizations l10n, YoutubeExportError error) => switch (error) {
        YoutubeExportError.invalidUrl => l10n.ytxErrorInvalidUrl,
        YoutubeExportError.download => l10n.ytxErrorDownload,
        YoutubeExportError.diskFull => l10n.ytxErrorDiskFull,
        YoutubeExportError.cachePurged => l10n.ytxErrorCachePurged,
        YoutubeExportError.cut => l10n.ytxErrorCut,
        YoutubeExportError.save => l10n.ytxErrorSave,
        YoutubeExportError.generic => l10n.ytxErrorGeneric,
        YoutubeExportError.blockedCapture => l10n.ytxBlockedCapture,
        YoutubeExportError.blockedBusy => l10n.ytxBlockedBusy,
        YoutubeExportError.notSynced => l10n.ytxBlockedNotSynced,
      };

  Future<void> _confirmCancel(AppLocalizations l10n) async {
    final notifier = ref.read(youtubeClipExportProvider.notifier);
    final ok = await showConfirmDialog(
      context,
      title: l10n.ytxCancelTitle,
      message: l10n.ytxCancelBody,
      confirmLabel: l10n.ytxCancelConfirm,
      cancelLabel: l10n.ytxCancelKeep,
      confirmKey: const ValueKey('ytx-cancel-ok'),
    );
    if (ok) await notifier.cancel();
  }

  Future<void> _openSession(String sessionId) async {
    final session = await ref.read(libraryDatabaseProvider).session(sessionId);
    if (session == null || !mounted) return;
    final navigator = Navigator.of(context)..pop();
    await navigator.push(SessionClipsPage.route(session));
  }

  Widget _progress(AppLocalizations l10n, YoutubeClipExportState export) {
    final theme = Theme.of(context);
    final marks = {
      for (final m in ref.watch(projectMarksProvider(widget.projectId)).value ?? const <LinkedMomentRow>[]) m.id: m,
    };
    final project = ref.watch(analysisProjectProvider(widget.projectId)).value;
    String markName(String id) {
      final mark = marks[id];
      if (mark == null) return id;
      final time = markTime(resolveMarkWindow(mark, project).startMs);
      return mark.title == null ? time : '$time · ${mark.title}';
    }

    if (export.running) {
      final percent = export.progress;
      final eta = export.etaSeconds;
      final downloading = export.phase == YoutubeExportPhase.downloading;
      final handled = export.done + export.failed.length;
      return _padded([
        _title(l10n.ytxTitle),
        Semantics(
          liveRegion: true,
          child: Text(downloading
              ? (percent == null ? l10n.ytxPreparing : l10n.ytxDownloading(percent.round()))
              : l10n.ytxCutting(handled < export.total ? handled + 1 : export.total, export.total)),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: downloading
              ? (percent == null ? null : (percent / 100).clamp(0, 1).toDouble())
              : (export.total == 0 ? null : handled / export.total),
        ),
        if (downloading && eta != null) Text(l10n.ytxEta(markTime(eta * 1000))),
        const SizedBox(height: 8),
        Text(l10n.ytxKeepOpen, style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        TextButton(
          key: const ValueKey('ytx-cancel'),
          onPressed: () => _confirmCancel(l10n),
          child: Text(l10n.ytxCancel),
        ),
      ]);
    }

    final sessionId = export.sessionId;
    return _padded([
      _title(switch (export.phase) {
        YoutubeExportPhase.cancelled => l10n.ytxCancelled,
        YoutubeExportPhase.error => l10n.ytxTitle,
        _ => l10n.ytxDone,
      }),
      if (export.error case final error?) Text(_error(l10n, error), style: TextStyle(color: theme.colorScheme.error)),
      Text(l10n.ytxDoneCount(export.done)),
      if (export.failed.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(l10n.ytxFailedTitle(export.failed.length), style: theme.textTheme.titleSmall),
        for (final f in export.failed) Text('${markName(f.momentId)}: ${_error(l10n, f.error)}'),
      ],
      if (export.skipped.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(l10n.ytxSkippedTitle(export.skipped.length), style: theme.textTheme.titleSmall),
        for (final s in export.skipped)
          Text('${markName(s.momentId)}: ${switch (s.reason) {
            YoutubeSkipReason.outOfRange => l10n.ytxSkippedOutOfRange,
            YoutubeSkipReason.tooShort => l10n.ytxSkippedTooShort,
          }}'),
      ],
      const SizedBox(height: 16),
      if (sessionId != null)
        FilledButton(
          key: const ValueKey('ytx-open-session'),
          onPressed: () => _openSession(sessionId),
          child: Text(l10n.ytxOpenSession),
        ),
      if (export.failed.isNotEmpty)
        FilledButton.tonal(
          key: const ValueKey('ytx-retry'),
          onPressed: () => ref.read(youtubeClipExportProvider.notifier).retryFailed(),
          child: Text(l10n.ytxRetryFailed),
        ),
      TextButton(
        key: const ValueKey('ytx-close'),
        onPressed: () {
          final notifier = ref.read(youtubeClipExportProvider.notifier);
          Navigator.pop(context);
          notifier.reset();
        },
        child: Text(l10n.ytxClose),
      ),
    ]);
  }
}
