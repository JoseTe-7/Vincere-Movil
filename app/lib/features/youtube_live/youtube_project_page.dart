import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../app/navigation_leading.dart';
import '../../app/responsive_scaffold.dart';
import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../core/capabilities.dart';
import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import '../analysis/presentation/mark_history.dart';
import '../analysis/presentation/mark_pad.dart';
import '../club/club_providers.dart';
import '../data_export/data_export_actions.dart';
import '../library/data/library_database.dart';
import '../teams/team_catalog.dart';
import 'youtube_export_sheet.dart';
import 'youtube_player.dart';
import 'youtube_projects.dart';
import 'youtube_sync_panel.dart';

/// Opens a video on youtube.com, for the ones that cannot be embedded.
final youtubeOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (_) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// `/youtube/project/:id`: the video of a project with its marks. A `yt:<videoId>` id without a
/// project yet is a new video: its project is created by the first mark or by "Save project".
class YoutubeProjectPage extends ConsumerStatefulWidget {
  const YoutubeProjectPage({super.key, required this.projectId});

  final String projectId;

  /// How often the player position is remembered.
  static const positionInterval = Duration(seconds: 5);

  @override
  ConsumerState<YoutubeProjectPage> createState() => _YoutubeProjectPageState();
}

class _YoutubeProjectPageState extends ConsumerState<YoutubeProjectPage> with WidgetsBindingObserver {
  static const _poll = Duration(milliseconds: 200);

  AnalysisRepository? _repo;
  YoutubePlayer? _player;
  String? _videoId;

  /// Position to leave the video at once the player is ready.
  int? _restoreAt;
  int? _savedAt;
  bool _wasPlaying = false;
  bool _stored = false;
  bool _deleted = false;
  Timer? _positionTimer;

  /// Stops a replayed mark at its end.
  Timer? _stopTimer;
  String? _selectedId;

  String get _id => widget.projectId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _repo = ref.read(analysisRepositoryProvider);
    _positionTimer = Timer.periodic(YoutubeProjectPage.positionInterval, (_) => _savePosition());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused) return;
    _savePosition();
    _player?.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionTimer?.cancel();
    _stopTimer?.cancel();
    _savePosition();
    _player?.removeListener(_onPlayer);
    _player?.dispose();
    super.dispose();
  }

  void _savePosition() {
    final player = _player;
    if (!_stored || _deleted || _restoreAt != null || player == null || !player.ready) return;
    final at = player.positionMs;
    // Under a second is the same place (a restored video lands near, not on, the saved one).
    if (at <= 0 || (_savedAt != null && (at - _savedAt!).abs() < 1000)) return;
    _savedAt = at;
    unawaited(_storePosition(at));
  }

  Future<void> _storePosition(int ms) async {
    try {
      await _repo?.savePosition(_id, ms);
    } catch (e) {
      debugPrint('Could not save the position: $e');
    }
  }

  /// Keeps one player for the video shown.
  void _ensurePlayer(String? videoId, int? resumeAt) {
    if (videoId == _videoId) return;
    final old = _player;
    old?.removeListener(_onPlayer);
    _stopTimer?.cancel();
    _videoId = videoId;
    _restoreAt = resumeAt != null && resumeAt > 0 ? resumeAt : null;
    _savedAt = resumeAt;
    _wasPlaying = false;
    _player = videoId == null ? null : ref.read(youtubePlayerFactoryProvider)?.call(videoId);
    _player?.addListener(_onPlayer);
    // Disposed once the frame no longer shows its view.
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _onPlayer() {
    final player = _player;
    if (player == null || !mounted) return;
    if (player.ready) {
      if (_restoreAt case final at?) {
        _restoreAt = null;
        player.restore(at);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).ytpResumedAt(markTime(at)))));
      }
    }
    if (_wasPlaying && !player.playing) _savePosition();
    _wasPlaying = player.playing;
  }

  /// The stored project, creating it for a new video.
  Future<AnalysisProjectRow?> _ensureProject() async {
    final repo = _repo;
    if (repo == null) return null;
    final existing = await repo.project(_id);
    if (existing != null) return existing;
    final videoId = videoIdOfProject(_id);
    if (videoId == null || !mounted) return null;
    final now = DateTime.now();
    final row = AnalysisProjectRow(
      id: _id,
      kind: AnalysisKind.youtube,
      title: AppLocalizations.of(context).ytpDefaultTitle(videoId),
      videoId: videoId,
      url: youtubeUrl(videoId),
      authorName: ref.read(authorStampProvider)?.name,
      clubId: ref.read(clubScopeProvider).clubId,
      ownerDeviceId: ref.read(analysisDeviceIdProvider),
      isMatchActive: false,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertProject(row);
    _stored = true;
    return row;
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(duration: const Duration(seconds: 2), content: Text(text)));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    try {
      if (await _ensureProject() != null) {
        _message(l10n.ytpSaved);
        _savePosition();
      }
    } catch (e) {
      debugPrint('Could not save the project: $e');
      _message(l10n.ytpSaveFailed);
    }
  }

  Future<void> _mark(MarkDraft draft) async {
    final player = _player;
    final repo = _repo;
    final videoId = _videoId;
    if (repo == null || player == null || videoId == null || !player.ready) return;
    // Read at the tap, before anything asynchronous.
    final instant = player.positionMs;
    final duration = player.durationMs;
    final l10n = AppLocalizations.of(context);
    final author = ref.read(authorStampProvider)?.name;
    final now = DateTime.now();
    // The pad fills the margins (its own setting); these cover a pad that does not.
    final pre = draft.preMs ?? kLiveDefaultPreMs, post = draft.postMs ?? kLiveDefaultPostMs;
    var end = instant + post;
    if (duration > 0 && end > duration) end = duration;
    final row = LinkedMomentRow(
      id: const Uuid().v4(),
      sessionId: _id,
      sourceType: youtubeSourceType,
      sourceRef: videoId,
      startMs: instant > pre ? instant - pre : 0,
      endMs: end,
      instantMs: instant,
      preMs: pre,
      postMs: post,
      title: draft.title,
      tagIdsJson: jsonEncode(draft.tagIds),
      playerIdsJson: draft.playerIds.isEmpty ? null : jsonEncode(draft.playerIds),
      rating: draft.rating,
      authorName: author,
      taggedAtEpochMs: now.millisecondsSinceEpoch,
      createdAt: now,
      updatedAt: now,
    );
    try {
      if (await _ensureProject() == null) return;
      await repo.upsertMark(row);
      // Lists order projects by their last change.
      final fresh = await repo.project(_id);
      if (fresh != null) await repo.upsertProject(fresh.copyWith(updatedAt: now));
      _savePosition();
      _message(l10n.webYtSaved('${markTime(row.startMs)} – ${markTime(row.endMs)}'));
    } catch (e) {
      debugPrint('Could not save the mark: $e');
      _message(l10n.webYtSaveFailed);
    }
  }

  /// Selects [mark] for fine tuning and plays it from its start to its end.
  void _play(LinkedMomentRow mark, AnalysisProjectRow project) {
    setState(() => _selectedId = mark.id);
    final player = _player;
    if (player == null || !player.ready) return;
    _stopTimer?.cancel();
    // A live mark has no place in the video until it is synchronized.
    if (mark.sourceType == liveSourceType && project.anchorFirstMs == null) return;
    final window = resolveMarkWindow(mark, project, durationMs: player.durationMs);
    if (window.endMs <= window.startMs) return;
    player
      ..seekTo(window.startMs)
      ..play();
    // Right after a seek the player still reports the old position: wait until it is inside.
    var entered = false;
    _stopTimer = Timer.periodic(_poll, (timer) {
      final at = player.positionMs;
      if (!entered) {
        entered = at >= window.startMs - 1500 && at < window.endMs;
      } else if (at >= window.endMs) {
        player.pause();
        timer.cancel();
      }
    });
  }

  Future<void> _exportData(DataExportFormat format) async {
    final repo = _repo;
    final project = await repo?.project(_id);
    if (repo == null || project == null) return;
    final marks = await repo.marks(_id);
    if (!mounted || marks.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final teamRepo = ref.read(teamRepositoryProvider);
    final sets = await ref.read(markTagSetsProvider(l10n).future);
    final teams = await TeamCatalog.load(repo: teamRepo);
    final rosters = await TeamCatalog.loadRosters(repo: teamRepo);
    if (!mounted) return;
    await exportRows(
      context,
      ref,
      name: project.title,
      format: format,
      rows: projectExportRows(
        l10n,
        project: project,
        marks: marks,
        team: teams.where((t) => t.id == project.teamId).firstOrNull?.name ?? '',
        tags: {
          for (final s in sets)
            for (final t in s.tags) t.id: t,
        },
        players: {
          for (final r in rosters)
            for (final p in r.players) p.id: p,
        },
      ),
    );
  }

  Future<void> _editDetails() async {
    final repo = _repo;
    final project = await _ensureProject();
    if (repo == null || project == null || !mounted) return;
    final result = await showAppSheet<({String title, String? teamId, String opponent})>(
      context,
      builder: (_) => _DetailsForm(project: project),
    );
    final fresh = await repo.project(_id);
    if (result == null || fresh == null) return;
    await repo.upsertProject(fresh.copyWith(
      title: result.title.isEmpty ? fresh.title : result.title,
      teamId: Value(result.teamId),
      opponent: Value(result.opponent.isEmpty ? null : result.opponent),
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> _changeVideo(AnalysisProjectRow project) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDialog(
      context,
      title: l10n.ytsyncChangeVideo,
      message: l10n.ytsyncChangeVideoBody,
      confirmLabel: l10n.ytsyncChangeVideo,
      cancelLabel: l10n.ytpCancel,
    );
    if (!ok || !mounted) return;
    final videoId = await askVideoLink(context);
    final repo = _repo;
    final fresh = await repo?.project(project.id);
    if (videoId != null && repo != null && fresh != null) await linkProjectVideo(repo, fresh, videoId);
  }

  Future<void> _delete(int markCount) async {
    final repo = _repo;
    if (repo == null) return;
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDialog(
      context,
      title: l10n.ytpDeleteTitle,
      message: l10n.ytpDeleteBody(markCount),
      confirmLabel: l10n.ytpDeleteConfirm,
      cancelLabel: l10n.ytpCancel,
      danger: true,
      confirmKey: const ValueKey('ytp-delete-ok'),
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _deleted = true);
    await repo.deleteProject(_id);
    messenger.showSnackBar(SnackBar(content: Text(l10n.ytpDeleted)));
    await navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(analysisProjectProvider(_id));
    final project = async.value;
    final marks = ref.watch(projectMarksProvider(_id)).value ?? const <LinkedMomentRow>[];
    final loading = !async.hasValue && !async.hasError;
    final draftVideo = videoIdOfProject(_id);
    _stored = project != null;
    final missing = !loading && project == null && (draftVideo == null || _deleted);
    if (!loading) _ensurePlayer(missing ? null : project?.videoId ?? draftVideo, project?.lastPositionMs);
    _player?.setInteractive(ModalRoute.isCurrentOf(context) ?? true);

    return ResponsiveScaffold(
      currentPath: '/youtube',
      child: Scaffold(
        appBar: AppBar(
          leading: const VincereNavigationLeading(),
          leadingWidth: 104,
          title: const Text('YouTube'),
          actions: [
            PopupMenuButton<DataExportFormat>(
              key: const ValueKey('web-yt-export'),
              enabled: project != null && marks.isNotEmpty,
              tooltip: l10n.ytpExportData,
              icon: const Icon(Icons.ios_share_rounded),
              onSelected: _exportData,
              itemBuilder: (_) => [
                PopupMenuItem(value: DataExportFormat.csv, child: Text(l10n.dataExportCsv)),
                PopupMenuItem(value: DataExportFormat.xml, child: Text(l10n.dataExportXml)),
              ],
            ),
            if (project != null)
              PopupMenuButton<String>(
                key: const ValueKey('ytp-menu'),
                onSelected: (action) => switch (action) {
                  'details' => _editDetails(),
                  'video' => _changeVideo(project),
                  _ => _delete(marks.length),
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'details', child: Text(l10n.ytpDetails)),
                  if (project.kind == AnalysisKind.live && project.videoId != null)
                    PopupMenuItem(value: 'video', child: Text(l10n.ytsyncChangeVideo)),
                  PopupMenuItem(value: 'delete', child: Text(l10n.ytpDelete)),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : missing
                  ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(l10n.ytpNotFound)))
                  : _body(l10n, project, marks),
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l10n, AnalysisProjectRow? project, List<LinkedMomentRow> marks) {
    final player = _player;
    final selected = marks.where((m) => m.id == _selectedId).firstOrNull;
    final video = [
      if (_repo != null) _header(l10n, project),
      if (_videoId != null) _video(l10n),
      if (project != null && project.kind == AnalysisKind.live)
        YoutubeSyncPanel(project: project, marks: marks, player: player),
      if (project != null && selected != null && player != null)
        YoutubeMarkTuner(
          project: project,
          mark: selected,
          player: player,
          onClose: () => setState(() => _selectedId = null),
        ),
      if (_repo == null)
        Padding(padding: const EdgeInsets.all(16), child: Text(l10n.webYtLibraryUnavailable, textAlign: TextAlign.center))
      else if (project?.kind != AnalysisKind.live && player != null)
        _pad(player, project),
    ];
    final history = [if (_repo != null && project != null) ..._history(l10n, project, marks)];
    return LayoutBuilder(builder: (context, constraints) {
      const padding = EdgeInsets.only(bottom: 24);
      if (constraints.maxWidth < Breakpoints.wide) {
        return ListView(padding: padding, children: [...video, ...history]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(flex: 3, child: ListView(padding: padding, children: video)),
        const VerticalDivider(width: 1),
        Expanded(flex: 2, child: ListView(padding: padding, children: history)),
      ]);
    });
  }

  Widget _header(AppLocalizations l10n, AnalysisProjectRow? project) {
    final theme = Theme.of(context);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final videoId = videoIdOfProject(_id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
          project?.title ?? (videoId == null ? '' : l10n.ytpDefaultTitle(videoId)),
          style: theme.textTheme.titleMedium,
        ),
        if (project == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              key: const ValueKey('ytp-save'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: _save,
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(l10n.ytpSave),
            ),
          )
        else
          Text(
            [
              teams.where((t) => t.id == project.teamId).firstOrNull?.name ?? l10n.ytpNoTeam,
              ?project.opponent,
              l10n.ytpAutosaved,
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
      ]),
    );
  }

  Widget _video(AppLocalizations l10n) {
    final player = _player;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).height * 0.55 * 16 / 9),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(kControlRadius),
              child: ColoredBox(
                color: VincerePalette.of(context).heroSurface,
                child: player == null
                    ? _playerMessage(l10n.ytpPlayerUnsupported, openOnYoutube: true)
                    : ListenableBuilder(
                        listenable: player,
                        builder: (context, _) => switch (player.errorCode) {
                          null => player.buildView(context),
                          101 || 150 => _playerMessage(l10n.webYtEmbedBlocked, openOnYoutube: true),
                          100 => _playerMessage(l10n.ytpVideoUnavailable, openOnYoutube: true),
                          _ => _playerMessage(l10n.webYtPlayerError, openOnYoutube: true),
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _playerMessage(String text, {bool openOnYoutube = false}) {
    final color = VincerePalette.of(context).onHero;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text, textAlign: TextAlign.center, style: TextStyle(color: color)),
          if (openOnYoutube) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              key: const ValueKey('web-yt-open'),
              style: TextButton.styleFrom(foregroundColor: color),
              onPressed: () => ref.read(youtubeOpenerProvider)(Uri.parse(youtubeUrl(_videoId!))),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(AppLocalizations.of(context).ytpOpenOnYoutube),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _pad(YoutubePlayer player, AnalysisProjectRow? project) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: ListenableBuilder(
          listenable: player,
          builder: (context, _) =>
              MarkPad(enabled: player.ready && player.errorCode == null, onMark: _mark, teamId: project?.teamId),
        ),
      );

  List<Widget> _history(AppLocalizations l10n, AnalysisProjectRow project, List<LinkedMomentRow> marks) {
    final unsynced = project.kind == AnalysisKind.live && (project.videoId == null || project.anchorFirstMs == null);
    // Where clips cannot be cut the button explains itself, synchronized or not.
    final blocked = unsynced && ref.watch(capabilitiesProvider).canCaptureYoutube;
    return [
      SectionHeader.editorial(l10n.webYtMarksTitle),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(
            key: const ValueKey('ytx-open'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: marks.isEmpty || blocked
                ? null
                : () => showYoutubeExportSheet(
                      context,
                      projectId: _id,
                      exportData: (csv) => _exportData(csv ? DataExportFormat.csv : DataExportFormat.xml),
                    ),
            icon: const Icon(Icons.video_library_outlined),
            label: Text(l10n.ytxButton),
          ),
          if (blocked) Text(l10n.ytxBlockedNotSynced, style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
      MarkHistory(projectId: _id, onTap: (mark) => _play(mark, project)),
    ];
  }
}

class _DetailsForm extends ConsumerStatefulWidget {
  const _DetailsForm({required this.project});

  final AnalysisProjectRow project;

  @override
  ConsumerState<_DetailsForm> createState() => _DetailsFormState();
}

class _DetailsFormState extends ConsumerState<_DetailsForm> {
  late final _title = TextEditingController(text: widget.project.title);
  late final _opponent = TextEditingController(text: widget.project.opponent);
  late String? _teamId = widget.project.teamId;

  @override
  void dispose() {
    _title.dispose();
    _opponent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    return FormSheetBody(
      title: l10n.ytpDetails,
      actionLabel: l10n.ytpSave,
      actionKey: const ValueKey('ytp-details-save'),
      onSubmit: () => Navigator.pop(
          context, (title: _title.text.trim(), teamId: _teamId, opponent: _opponent.text.trim())),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          key: const ValueKey('ytp-title'),
          controller: _title,
          decoration: InputDecoration(labelText: l10n.ytpNameLabel),
        ),
        const SizedBox(height: 12),
        PickerField<String>(
          label: l10n.ytpTeamLabel,
          noneLabel: l10n.ytpNoTeam,
          selected: teams.any((t) => t.id == _teamId) ? _teamId : null,
          items: [for (final t in teams) PickerItem(value: t.id, label: t.name)],
          onChanged: (value) => setState(() => _teamId = value),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('ytp-opponent'),
          controller: _opponent,
          decoration: InputDecoration(labelText: l10n.ytpOpponentLabel),
        ),
      ]),
    );
  }
}
