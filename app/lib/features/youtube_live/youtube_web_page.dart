import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../app/navigation_leading.dart';
import '../../app/responsive_scaffold.dart';
import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../data_export/data_export_actions.dart';
import '../data_export/export_rows.dart';
import '../library/data/library_database.dart' show LinkedMomentRow;
import '../club/club_providers.dart' show authorStampProvider;
import '../viewer/tags/tags.dart';
import 'youtube_marks.dart';
import 'youtube_marks_store.dart';
import 'youtube_player.dart';
import 'youtube_url.dart';

/// Opens a video on youtube.com, for the ones that cannot be embedded.
final youtubeOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (_) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// `/youtube` where videos can be marked but not captured (the Web App): paste a link, watch it in
/// the embedded player and mark moments around the current instant. Nothing is downloaded or cut.
class YoutubeWebPage extends ConsumerStatefulWidget {
  const YoutubeWebPage({super.key});

  @override
  ConsumerState<YoutubeWebPage> createState() => _YoutubeWebPageState();
}

class _YoutubeWebPageState extends ConsumerState<YoutubeWebPage> {
  static const _poll = Duration(milliseconds: 200);

  final _link = TextEditingController();
  String? _linkError;
  String? _videoId;
  YoutubePlayer? _player;
  List<LinkedMomentRow> _marks = const [];
  StreamSubscription<List<LinkedMomentRow>>? _marksSubscription;
  int _pre = 5;
  int _post = 5;
  String? _tagSetId;

  /// Stops a replayed mark at its end.
  Timer? _stopTimer;
  String? _playingId;

  @override
  void dispose() {
    _stopTimer?.cancel();
    _marksSubscription?.cancel();
    _player?.dispose();
    _link.dispose();
    super.dispose();
  }

  void _load() {
    final l10n = AppLocalizations.of(context);
    final id = youtubeVideoId(_link.text);
    if (id == null) {
      setState(() => _linkError = l10n.webYtInvalidLink);
      return;
    }
    _stopPlayback();
    _marksSubscription?.cancel();
    final old = _player;
    final factory = ref.read(youtubePlayerFactoryProvider);
    setState(() {
      _linkError = null;
      _videoId = id;
      _marks = const [];
      _player = factory?.call(id);
    });
    // Disposed once the frame no longer shows its view.
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _marksSubscription = ref.read(momentStoreProvider)?.watch(id).listen((marks) {
      if (mounted) setState(() => _marks = marks);
    });
  }

  Future<void> _mark(ViewerTag? tag) async {
    final store = ref.read(momentStoreProvider);
    final player = _player;
    final videoId = _videoId;
    if (store == null || player == null || videoId == null || !player.ready) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final window = markWindow(player.positionMs, preSeconds: _pre, postSeconds: _post, durationMs: player.durationMs);
    final now = DateTime.now();
    unawaited(HapticFeedback.selectionClick());
    try {
      await store.upsert(LinkedMomentRow(
        id: const Uuid().v4(),
        sessionId: youtubeSessionId(videoId),
        sourceType: 'youtube',
        sourceRef: videoId,
        startMs: window.startMs,
        endMs: window.endMs,
        title: tag?.label(l10n),
        tagIdsJson: jsonEncode([?tag?.id]),
        authorName: ref.read(authorStampProvider)?.name,
        createdAt: now,
        updatedAt: now,
      ));
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(l10n.webYtSaved('${markTime(window.startMs)} – ${markTime(window.endMs)}')),
        ));
    } catch (e) {
      debugPrint('Could not save the mark: $e');
      messenger.showSnackBar(SnackBar(content: Text(l10n.webYtSaveFailed)));
    }
  }

  Future<void> _delete(LinkedMomentRow mark) async {
    final store = ref.read(momentStoreProvider);
    if (store == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (_playingId == mark.id) _stopPlayback();
    await store.delete(mark.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.webYtDeleted),
        action: SnackBarAction(label: l10n.webYtUndo, onPressed: () => store.upsert(mark)),
      ));
  }

  void _stopPlayback() {
    _stopTimer?.cancel();
    _stopTimer = null;
    _playingId = null;
  }

  /// Plays [mark] from its start and pauses at its end.
  void _play(LinkedMomentRow mark) {
    final player = _player;
    if (player == null || !player.ready) return;
    _stopPlayback();
    player
      ..seekTo(mark.startMs)
      ..play();
    // Right after a seek the player still reports the old position: wait until it is inside.
    var entered = false;
    _stopTimer = Timer.periodic(_poll, (_) {
      final at = player.positionMs;
      if (!entered) {
        entered = at >= mark.startMs - 1500 && at < mark.endMs;
      } else if (at >= mark.endMs) {
        player.pause();
        setState(_stopPlayback);
      }
    });
    setState(() => _playingId = mark.id);
  }

  Future<void> _export(DataExportFormat format, Map<String, ViewerTag> tags) async {
    final l10n = AppLocalizations.of(context);
    final videoId = _videoId!;
    final name = l10n.webYtExportName(videoId);
    await exportRows(context, ref, name: name, format: format, rows: [
      for (final mark in _marks)
        ExportRow(
          clipId: mark.id,
          session: name,
          sessionDate: mark.createdAt,
          startSeconds: mark.startMs / 1000,
          durationSeconds: (mark.endMs - mark.startMs) / 1000,
          tags: [
            for (final id in markTagIds(mark.tagIdsJson))
              if (tags[id] case final tag?) ExportTag(name: tag.label(l10n), color: tag.color),
          ],
          note: 'https://youtu.be/$videoId?t=${mark.startMs ~/ 1000}',
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final store = ref.watch(momentStoreProvider);
    final tagSets = ref.watch(markTagSetsProvider(l10n)).value ?? const <MarkTagSet>[];
    final tagSet = tagSets.where((s) => s.id == _tagSetId).firstOrNull ?? tagSets.firstOrNull;
    final tags = {
      for (final s in tagSets)
        for (final t in s.tags) t.id: t,
    };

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
              enabled: _marks.isNotEmpty,
              tooltip: l10n.toolbarExportData,
              icon: const Icon(Icons.ios_share_rounded),
              onSelected: (format) => _export(format, tags),
              itemBuilder: (_) => [
                PopupMenuItem(value: DataExportFormat.csv, child: Text(l10n.dataExportCsv)),
                PopupMenuItem(value: DataExportFormat.xml, child: Text(l10n.dataExportXml)),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final top = [_linkRow(l10n), if (_videoId == null) _intro(l10n) else _video(l10n)];
            final pad = _videoId == null ? const <Widget>[] : _pad(l10n, store, tagSets, tagSet);
            final list = _videoId == null || store == null ? const <Widget>[] : _markList(l10n, tags);
            if (!wide) {
              return ListView(padding: const EdgeInsets.only(bottom: 24), children: [...top, ...pad, ...list]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 3, child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [...top, ...pad])),
              const VerticalDivider(width: 1),
              Expanded(flex: 2, child: ListView(padding: const EdgeInsets.only(bottom: 24), children: list)),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _linkRow(AppLocalizations l10n) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextField(
              key: const ValueKey('web-yt-link'),
              controller: _link,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                labelText: l10n.webYtLinkLabel,
                hintText: 'https://youtu.be/…',
                errorText: _linkError,
                errorMaxLines: 2,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: FilledButton(
              key: const ValueKey('web-yt-load'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: _load,
              child: Text(l10n.webYtLoad),
            ),
          ),
        ]),
      );

  Widget _intro(AppLocalizations l10n) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Icon(Icons.smart_display_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(l10n.webYtIntroTitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            l10n.webYtIntroBody,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ]),
      );

  Widget _video(AppLocalizations l10n) {
    final player = _player;
    player?.setInteractive(ModalRoute.isCurrentOf(context) ?? true);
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
                    ? _playerMessage(l10n.webYtUnavailable)
                    : ListenableBuilder(
                        listenable: player,
                        builder: (context, _) => switch (player.errorCode) {
                          null => player.buildView(context),
                          101 || 150 => _playerMessage(l10n.webYtEmbedBlocked, openOnYoutube: true),
                          100 => _playerMessage(l10n.webYtNotFound, openOnYoutube: true),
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
              onPressed: () => ref.read(youtubeOpenerProvider)(Uri.parse('https://youtu.be/$_videoId')),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(AppLocalizations.of(context).webYtOpenOnYoutube),
            ),
          ],
        ]),
      ),
    );
  }

  List<Widget> _pad(AppLocalizations l10n, MomentStore? store, List<MarkTagSet> tagSets, MarkTagSet? tagSet) {
    if (store == null) {
      return [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.webYtLibraryUnavailable, textAlign: TextAlign.center),
        ),
      ];
    }
    final player = _player;
    if (player == null) return const [];
    Widget seconds(String keyName, String label, int value, ValueChanged<int> onChanged) => Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            for (final s in youtubePadSeconds)
              ChoiceChip(
                key: ValueKey('web-yt-$keyName-$s'),
                label: Text(l10n.webYtSeconds(s)),
                selected: value == s,
                onSelected: (_) => setState(() => onChanged(s)),
              ),
          ],
        );
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: ListenableBuilder(
          listenable: player,
          builder: (context, _) {
            final enabled = player.ready && player.errorCode == null;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              seconds('pre', l10n.webYtBefore, _pre, (v) => _pre = v),
              seconds('post', l10n.webYtAfter, _post, (v) => _post = v),
              if (tagSets.length > 1) ...[
                const SizedBox(height: 8),
                PickerField<String>(
                  key: const ValueKey('web-yt-tag-set'),
                  label: l10n.webYtTagSet,
                  noneLabel: l10n.libraryNoFolder,
                  selected: tagSet?.id,
                  items: [for (final s in tagSets) PickerItem(value: s.id, label: s.name)],
                  onChanged: (value) => setState(() => _tagSetId = value),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                  key: const ValueKey('web-yt-mark'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: enabled ? () => _mark(null) : null,
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: Text(l10n.webYtMark),
                ),
                for (final tag in tagSet?.tags ?? const <ViewerTag>[])
                  FilledButton.tonalIcon(
                    key: ValueKey('web-yt-tag-${tag.id}'),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed: enabled ? () => _mark(tag) : null,
                    icon: Icon(Icons.circle, size: 14, color: tag.colour),
                    label: Text(tag.label(l10n)),
                  ),
              ]),
            ]);
          },
        ),
      ),
    ];
  }

  List<Widget> _markList(AppLocalizations l10n, Map<String, ViewerTag> tags) => [
        SectionHeader.editorial(l10n.webYtMarksTitle),
        if (_marks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(l10n.webYtNoMarks),
          ),
        for (final mark in _marks) ...[
          FlatListRow(
            key: ValueKey('web-yt-mark-${mark.id}'),
            icon: _playingId == mark.id ? Icons.equalizer_rounded : Icons.play_arrow_rounded,
            title: mark.title ?? l10n.webYtMark,
            titleMaxLines: 1,
            meta: [
              '${markTime(mark.startMs)} – ${markTime(mark.endMs)}',
              [for (final id in markTagIds(mark.tagIdsJson)) ?tags[id]?.label(l10n)].join(', '),
              mark.authorName ?? '',
            ],
            trailing: IconButton(
              key: ValueKey('web-yt-delete-${mark.id}'),
              tooltip: l10n.webYtDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _delete(mark),
            ),
            onTap: () => _play(mark),
          ),
          const FlatDivider(),
        ],
      ];
}
