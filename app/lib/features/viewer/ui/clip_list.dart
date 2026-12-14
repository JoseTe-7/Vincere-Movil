import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../library/library_providers.dart';
import '../../library/data/library_database.dart';
import '../clips/clip_transfers.dart';
import '../tags/tag_widgets.dart';
import '../tags/tags.dart';
import '../viewer_providers.dart';
import 'review_page.dart';

/// "Bien · 12:41", or "Clip · 12:41" when untagged (UX §3.3).
String clipName(AppLocalizations l10n, ViewerTag? tag, DateTime requestedAt) {
  final time = DateFormat('HH:mm').format(requestedAt);
  return tag == null ? l10n.viewerClipUntagged(time) : l10n.viewerClipName(tag.label(l10n), time);
}

int clipSeconds(SessionClip clip) => clip.durationMs != null ? (clip.durationMs! / 1000).round() : clip.seconds.round();

/// The tag filter of the clip list; null shows every clip.
class ClipFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? tagId) => state = tagId;
}

final clipFilterProvider = NotifierProvider<ClipFilterNotifier, String?>(ClipFilterNotifier.new);

enum ClipOriginFilter { all, originals, edited }

class ClipOriginFilterNotifier extends Notifier<ClipOriginFilter> {
  @override
  ClipOriginFilter build() => ClipOriginFilter.all;
  void select(ClipOriginFilter value) => state = value;
}

final clipOriginFilterProvider =
    NotifierProvider<ClipOriginFilterNotifier, ClipOriginFilter>(ClipOriginFilterNotifier.new);

bool _isEditedClip(SessionClip clip) => clip.notes?.startsWith('vincere:edited:v1') == true;


/// Tags used by at least one clip, in tag-set order: the filter chips.
List<ViewerTag> tagsInUse(List<SessionClip> clips, Map<String, List<String>> clipTags, List<ViewerTag> tags) {
  final used = {for (final c in clips) ...?clipTags[c.requestId]};
  return [
    for (final t in tags)
      if (used.contains(t.id)) t,
  ];
}

/// [clips] with tag [filter], or all of them when [filter] is null. Clips that are not ready yet
/// always show, so a save made while filtering never looks lost (it has no tag at first).
List<SessionClip> filterClips(
  List<SessionClip> clips,
  Map<String, List<String>> clipTags,
  String? filter, [
  ClipOriginFilter origin = ClipOriginFilter.all,
]) => [
      for (final c in clips)
        if ((filter == null || (clipTags[c.requestId] ?? const <String>[]).contains(filter) || c.phase != SessionClipPhase.ready) &&
            (origin == ClipOriginFilter.all || (origin == ClipOriginFilter.edited) == _isEditedClip(c) || c.phase != SessionClipPhase.ready))
          c,
    ];

/// Newest first, with filter chips by tag on top. On Android a resumed session also lists the
/// clips saved into it before ([liveClipsProvider]).
class ClipList extends ConsumerWidget {
  const ClipList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final clips = ref.watch(liveClipsProvider);
    final clipTags = ref.watch(clipTagsProvider);
    final inUse = tagsInUse(clips, clipTags, ref.watch(tagsProvider));
    final selected = ref.watch(clipFilterProvider);
    final originFilter = ref.watch(clipOriginFilterProvider);
    // A filter whose tag is no longer on any clip falls back to "All", and is cleared for good:
    // otherwise tagging a later clip would silently switch it back on.
    final filter = inUse.any((t) => t.id == selected) ? selected : null;
    if (selected != null && filter == null) {
      Future.microtask(() => ref.read(clipFilterProvider.notifier).select(null));
    }
    final shown = filterClips(clips, clipTags, filter, originFilter);
    final small = Theme.of(context).textTheme.bodySmall;
    void select(String? id) => ref.read(clipFilterProvider.notifier).select(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
          child: SegmentedButton<ClipOriginFilter>(
            segments: const [
              ButtonSegment(value: ClipOriginFilter.all, label: Text('Todos')),
              ButtonSegment(value: ClipOriginFilter.originals, label: Text('Originales')),
              ButtonSegment(value: ClipOriginFilter.edited, label: Text('Editados')),
            ],
            selected: {originFilter},
            showSelectedIcon: false,
            onSelectionChanged: (values) => ref.read(clipOriginFilterProvider.notifier).select(values.first),
          ),
        ),
        if (inUse.isNotEmpty)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              children: [
                ChoiceChip(
                  key: const ValueKey('filter-all'),
                  label: Text(l10n.viewerFilterAll),
                  selected: filter == null,
                  onSelected: (_) => select(null),
                ),
                for (final t in inUse)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: ChoiceChip(
                      key: ValueKey('filter-${t.id}'),
                      avatar: Icon(Icons.circle, size: 18, color: t.colour),
                      label: Text(t.label(l10n)),
                      selected: filter == t.id,
                      onSelected: (_) => select(filter == t.id ? null : t.id),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: clips.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      [l10n.viewerClipsEmpty, if (kIsWeb) l10n.viewerSessionOnlyNotice].join('\n'),
                      style: small,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: shown.length + (kIsWeb ? 1 : 0),
                  itemBuilder: (context, i) => i < shown.length
                      ? _Deletable(key: ValueKey(shown[i].requestId), clip: shown[i], siblingClips: shown)
                      : Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(l10n.viewerSessionOnlyNotice, style: small, textAlign: TextAlign.center),
                        ),
                ),
        ),
      ],
    );
  }
}

/// Swipe a finished clip to delete it; a SnackBar offers Undo before the deletion stands.
/// Clips still being requested, recorded or downloaded cannot be swiped.
class _Deletable extends ConsumerWidget {
  const _Deletable({super.key, required this.clip, required this.siblingClips});

  final SessionClip clip;
  final List<SessionClip> siblingClips;

  static bool canDelete(SessionClip c) => c.phase == SessionClipPhase.ready || c.phase == SessionClipPhase.failed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tile = ClipTile(clip: clip, siblingClips: siblingClips);
    if (!canDelete(clip)) return tile;
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('clip-delete-${clip.requestId}'),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: scheme.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 24),
            child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
          ),
        ),
      ),
      onDismissed: (_) => deleteClipWithUndo(context, ref, clip),
      child: tile,
    );
  }
}

/// Takes [clip] off the list and offers Undo; the deletion stands when the SnackBar goes away.
void deleteClipWithUndo(BuildContext context, WidgetRef ref, SessionClip clip) {
  final l10n = AppLocalizations.of(context);
  final clips = ref.read(viewerClipsProvider.notifier);
  if (!clips.delete(clip.requestId)) return;
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  final tag = ref.read(clipTagProvider(clip.requestId));
  messenger
      .showSnackBar(SnackBar(
        content: Text(l10n.viewerClipDeleted(clipName(l10n, tag, clip.requestedAt))),
        action: SnackBarAction(label: l10n.viewerClipUndo, onPressed: () {}),
        // A SnackBar with an action stays until dismissed by default; this one must go away so
        // the deletion stands.
        persist: false,
        duration: const Duration(seconds: 5),
      ))
      .closed
      .then((reason) => reason == SnackBarClosedReason.action
          ? clips.undoDelete(clip.requestId)
          : clips.commitDelete(clip.requestId));
}

/// Edits the persisted display name and notes for clips opened from a live-capture list.
/// Tag selection remains on the shared tag picker, which is backed by the active session template.
Future<({String? title, String notes})?> _editClipMetadata(BuildContext context, WidgetRef ref, String clipId) async {
  if (!ref.read(libraryEnabledProvider)) return null;
  final database = ref.read(libraryDatabaseProvider);
  final resolvedClipId = await database.clipIdForRequest(clipId);
  if (resolvedClipId == null) return null;
  final entry = await database.clip(resolvedClipId);
  if (entry == null || !context.mounted) return null;
  var title = entry.title ?? '';
  var notes = entry.notes ?? '';
  final result = await showDialog<({String title, String notes})>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Editar clip'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              initialValue: title,
              autofocus: true,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre del clip'),
              onChanged: (value) => title = value,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: notes,
              minLines: 3,
              maxLines: 7,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Notas', alignLabelWithHint: true),
              onChanged: (value) => notes = value,
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, (title: title.trim(), notes: notes.trim())),
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
  if (result == null) return null;
  final cleanedTitle = result.title.isEmpty ? null : result.title;
  await database.updateClip(
    resolvedClipId,
    ClipsCompanion(
      title: Value(cleanedTitle),
      notes: Value(result.notes.isEmpty ? null : result.notes),
      updatedAt: Value(DateTime.now()),
    ),
  );
  final persisted = await database.clip(resolvedClipId);
  if (persisted == null ||
      persisted.title != cleanedTitle ||
      (persisted.notes ?? '') != result.notes) {
    throw StateError('Los cambios del clip no se han confirmado en la biblioteca.');
  }
  if (!context.mounted) return null;
  return (title: persisted.title, notes: persisted.notes ?? '');
}

/// Thumbnail, name (tag + time), duration, tag colour and state. Tap to review; long-press or the
/// tag button to change the tag.
class ClipTile extends ConsumerWidget {
  const ClipTile({super.key, required this.clip, this.siblingClips = const []});

  final SessionClip clip;
  final List<SessionClip> siblingClips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final tag = ref.watch(clipTagProvider(clip.requestId));
    final (state, stateColor) = switch (clip.phase) {
      SessionClipPhase.requesting => (l10n.viewerClipRequesting, null),
      SessionClipPhase.recording => (l10n.viewerClipRecording, null),
      SessionClipPhase.downloading => (
          clip.progress == null || clip.received == 0
              ? l10n.viewerClipDownloadingStarted
              : l10n.viewerClipDownloading((clip.progress! * 100).round()),
          null,
        ),
      SessionClipPhase.ready => (l10n.viewerClipReady, scheme.primary),
      SessionClipPhase.failed => (
          switch (clip.failure) {
            ClipFailure.request || null => l10n.viewerClipFailedRequest,
            ClipFailure.download => l10n.viewerClipFailedDownload,
            ClipFailure.checksum => l10n.viewerClipFailedChecksum,
            ClipFailure.expired => l10n.viewerClipExpired,
          },
          scheme.error,
        ),
    };
    final stored = clip.stored;
    Future<void> changeTag() async {
      final didSaveTags = await showClipTagPicker(context, clip.requestId);
      if (!didSaveTags || !ref.read(libraryEnabledProvider)) return;
      final saved = await writeClipTag(ref.read, clip.requestId);
      if (!saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudieron guardar las etiquetas: el clip aún no está en la biblioteca.')),
        );
      }
    }
    return LayoutBuilder(
      builder: (context, c) {
        final roomy = c.maxWidth >= 420;
        return InkWell(
          onTap: stored == null
              ? null
              : stored.filePath == ''
                  // Synced from another device: there is no file to play.
                  ? () => ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).webLibUnavailableHere)))
                  : () => Navigator.of(context).push(ReviewPage.route(
                    clip,
                    siblingClips: siblingClips,
                    onEditMetadata: !ref.read(libraryEnabledProvider)
                        ? null
                        : (clipId) => _editClipMetadata(context, ref, clipId),
                    onSaveTags: !ref.read(libraryEnabledProvider)
                        ? null
                        : (requestId, tagIds) async {
                            ref.read(clipTagsProvider.notifier).setMany(requestId, tagIds);
                            final saved = await writeClipTag(ref.read, requestId);
                            if (!saved) throw StateError('El clip todavía no está registrado en la biblioteca.');
                          },
                  )),
          onLongPress: changeTag,
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              border: BorderDirectional(start: BorderSide(color: tag?.colour ?? Colors.transparent, width: 5)),
            ),
            padding: const EdgeInsetsDirectional.only(start: 7, end: 4),
            child: Row(
              children: [
                // Narrow panels (phone landscape) need the room for the name.
                _Thumbnail(clip: clip, width: roomy ? 96 : 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clip.title ?? clipName(l10n, tag, clip.requestedAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${l10n.viewerClipDuration(clipSeconds(clip))} · $state',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: stateColor),
                      ),
                    ],
                  ),
                ),
                if (clip.phase == SessionClipPhase.failed && clip.failure != ClipFailure.expired && clip.clipId != null)
                  IconButton(
                    tooltip: l10n.viewerClipRetry,
                    icon: const Icon(Icons.refresh),
                    onPressed: () => ref.read(viewerClipsProvider.notifier).retry(clip.requestId),
                  ),
                if (roomy && stored != null && stored.canDownload)
                  IconButton(
                    tooltip: l10n.viewerClipDownload,
                    icon: const Icon(Icons.download),
                    onPressed: () => stored.download(clipFileName(clip)),
                  ),
                IconButton(
                  key: ValueKey('clip-tag-${clip.requestId}'),
                  tooltip: l10n.viewerClipChangeTag,
                  icon: Icon(tag == null ? Icons.sell_outlined : Icons.sell, color: tag?.colour),
                  onPressed: changeTag,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Thumbnail extends ConsumerWidget {
  const _Thumbnail({required this.clip, required this.width});

  final SessionClip clip;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final stored = clip.stored;
    final image = stored == null ? null : ref.watch(clipThumbnailProvider(stored)).value;
    final l10n = AppLocalizations.of(context);
    final tags = ref.watch(clipLabelsProvider(clip.requestId));
    final tag = tags.firstOrNull;
    final title = clip.title ?? clipName(l10n, tag, clip.requestedAt);
    final busy = switch (clip.phase) {
      SessionClipPhase.requesting || SessionClipPhase.recording || SessionClipPhase.downloading => true,
      _ => false,
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: width,
        height: width * 9 / 16,
        child: ColoredBox(
          color: scheme.surfaceContainerHighest,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image != null) Image.memory(image, fit: BoxFit.cover, gaplessPlayback: true),
              Positioned(
                left: 3,
                top: 3,
                right: 3,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Wrap(
                          spacing: 3,
                          runSpacing: 3,
                          children: [
                            for (final t in tags.take(3))
                              _ClipImageLabel(text: t.label(l10n), color: t.colour),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      flex: 5,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: _ClipImageLabel(text: title, color: VincerePalette.of(context).heroSurface.withValues(alpha: .8)),
                      ),
                    ),
                  ],
                ),
              ),
              Center(
                child: busy
                    ? SizedBox.square(
                        dimension: 28,
                        child: CircularProgressIndicator(
                          value: clip.phase == SessionClipPhase.downloading && clip.received > 0 ? clip.progress : null,
                          strokeWidth: 3,
                        ),
                      )
                    : clip.phase == SessionClipPhase.failed
                        ? Icon(Icons.error_outline, color: scheme.error, size: 28)
                        : Icon(
                            Icons.play_circle,
                            size: 28,
                            color: image == null ? scheme.onSurfaceVariant : Colors.white.withValues(alpha: 0.85),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `vincerehandball-20261029-153012.mp4`
String clipFileName(SessionClip clip) {
  final t = clip.requestedAt;
  String two(int v) => v.toString().padLeft(2, '0');
  return 'vincerehandball-${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}.mp4';
}


class _ClipImageLabel extends StatelessWidget {
  const _ClipImageLabel({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 16),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(4)),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color.computeLuminance() > 0.48 ? VincerePalette.of(context).heroSurface : VincerePalette.of(context).onHero,
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
      );
}
