import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/navigation_leading.dart';
import '../../app/ui_kit.dart';
import '../../core/gallery_permissions.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../../l10n/app_localizations.dart';
import '../club_public/club_public_providers.dart';
import '../club_public/presentation/publish_actions.dart';
import '../library/library_providers.dart';
import '../viewer/clips/clip_export.dart';
import '../viewer/clips/export_preferences.dart';
import '../viewer/tags/tags.dart';
import '../viewer/ui/clip_list.dart';
import '../data_export/data_export_actions.dart';
import 'clip_filter.dart';
import 'dossier.dart';
import 'dossier_clip_picker.dart';
import 'dossier_export.dart';
import 'library_clips_provider.dart';
import 'presentation_page.dart';

/// "Recopilaciones" tab of the library: playlists of clips from any session.
class PlaylistsView extends ConsumerWidget {
  const PlaylistsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dossiers = ref.watch(dossiersProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Stack(children: [
      if (dossiers.isEmpty)
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.playlist_play_rounded, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(l10n.l10nFixDossierEmptyTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                l10n.l10nFixDossierEmptyBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ]),
          ),
        )
      else
        ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          itemCount: dossiers.length,
          itemBuilder: (context, i) {
            final d = dossiers[i];
            return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
              key: ValueKey('dossier-${d.id}'),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(Icons.playlist_play_rounded, color: theme.colorScheme.onPrimaryContainer),
                ),
                title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(l10n.l10nFixDossierSubtitle(d.items.length, DateFormat.yMMMd().format(d.createdAt))),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    key: ValueKey('dossier-present-${d.id}'),
                    tooltip: AppLocalizations.of(context).presentationAction,
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    onPressed: d.items.isEmpty ? null : () => Navigator.of(context).push(PresentationPage.route(d.id)),
                  ),
                  IconButton(
                    tooltip: l10n.l10nFixDossierDelete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmDelete(context, ref, d),
                  ),
                ]),
                onTap: () => Navigator.of(context).push(DossierPage.route(d.id)),
              ),
            );
          },
        ),
      Positioned(
        right: 16,
        bottom: 16,
        child: FloatingActionButton.extended(
          key: const ValueKey('dossier-new'),
          onPressed: () async {
            final name = await showTextInputDialog(
              context: context,
              title: l10n.l10nFixDossierNew,
              label: l10n.l10nFixDossierNameHint,
              initialValue: '',
            );
            if (name == null || !context.mounted) return;
            final d = ref.read(dossiersProvider.notifier).create(name);
            await Navigator.of(context).push(DossierPage.route(d.id));
          },
          icon: const Icon(Icons.add),
          label: Text(l10n.l10nFixDossierNew),
        ),
      ),
    ]);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Dossier d) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDialog(
      context,
      title: l10n.l10nFixDossierDeleteTitle(d.name),
      message: l10n.l10nFixDossierDeleteBody,
      confirmLabel: l10n.l10nFixDelete,
      danger: true,
    );
    if (ok) ref.read(dossiersProvider.notifier).delete(d.id);
  }
}

/// One dossier: ordered clips with notes, reordering, adding and unified export.
class DossierPage extends ConsumerStatefulWidget {
  const DossierPage({super.key, required this.dossierId});

  final String dossierId;

  static Route<void> route(String id) => MaterialPageRoute<void>(builder: (_) => DossierPage(dossierId: id));

  @override
  ConsumerState<DossierPage> createState() => _DossierPageState();
}

class _DossierPageState extends ConsumerState<DossierPage> {
  bool _exporting = false;

  Dossier? get _dossier => ref.watch(dossiersProvider).where((d) => d.id == widget.dossierId).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final dossier = _dossier;
    if (dossier == null) return Scaffold(appBar: AppBar(), body: Center(child: Text(AppLocalizations.of(context).l10nFixDossierNotFound)));
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notifier = ref.read(dossiersProvider.notifier);
    final clips = ref.watch(libraryClipsProvider).value;
    final byId = {for (final c in clips ?? const <LibraryClip>[]) c.id: c};
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(dossier.name, overflow: TextOverflow.ellipsis),
        actions: [
          if (ref.watch(clubPublicAvailableProvider))
            IconButton(
              key: const ValueKey('dossier-publish'),
              tooltip: l10n.clubPublicPublishAction,
              icon: const Icon(Icons.groups_outlined),
              onPressed: dossier.items.any((i) => byId.containsKey(i.clipId))
                  ? () => publishClipsToClub(
                        context,
                        ref,
                        subject: l10n.clubPublicSubjectDossier(dossier.name),
                        clipIds: [
                          for (final i in dossier.items)
                            if (byId.containsKey(i.clipId)) i.clipId,
                        ],
                        collectionName: dossier.name,
                        collectionKind: publishKindDossier,
                      )
                  : null,
            ),
          DataExportMenuButton(
            name: dossier.name,
            collection: dossier.name,
            enabled: dossier.items.any((i) => byId.containsKey(i.clipId)),
            loadClips: (ref) async {
              final all = {for (final c in await ref.read(libraryClipsProvider.future)) c.id: c};
              final current = ref.read(dossiersProvider).where((d) => d.id == dossier.id).firstOrNull ?? dossier;
              return [
                for (final i in current.items)
                  ?all[i.clipId],
              ];
            },
          ),
          IconButton(
            tooltip: l10n.l10nFixRename,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final name = await showTextInputDialog(
                context: context,
                title: l10n.l10nFixDossierRename,
                label: l10n.viewerTagName,
                initialValue: dossier.name,
              );
              if (name != null) notifier.rename(dossier.id, name);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('dossier-add-clips'),
        onPressed: () async {
          final picked = await Navigator.of(context).push<List<String>>(DossierClipPicker.route(dossier));
          if (picked != null) notifier.addClips(dossier.id, picked);
        },
        icon: const Icon(Icons.add),
        label: Text(l10n.l10nFixDossierAddClips),
      ),
      body: SafeArea(
        child: Column(children: [
          SwitchListTile(
            key: const ValueKey('dossier-section-intros'),
            dense: true,
            title: Text(l10n.l10nFixDossierIntroTitle),
            subtitle: Text(l10n.l10nFixDossierIntroBody),
            value: dossier.sectionIntros,
            onChanged: (v) => notifier.setSectionIntros(dossier.id, v),
          ),
          Expanded(
            child: dossier.items.isEmpty
                ? Center(child: Text(l10n.l10nFixDossierAddHint))
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 96),
                    buildDefaultDragHandles: false,
                    itemCount: dossier.items.length,
                    onReorderItem: (o, n) => notifier.reorder(dossier.id, o, n),
                    itemBuilder: (context, i) {
                      final item = dossier.items[i];
                      final clip = byId[item.clipId];
                      final labels = ref.watch(libraryLabelsProvider).value ?? const <String, ViewerTag>{};
                      final title = clip == null
                          ? (clips == null ? l10n.l10nFixLoading : l10n.l10nFixDossierClipUnavailable)
                          : (clip.entry.clip.title ??
                              clipName(
                                l10n,
                                clip.entry.tagIds.map((id) => labels[id]).nonNulls.firstOrNull,
                                clip.entry.clip.requestedAt,
                              ));
                      return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
                        key: ValueKey('dossier-item-${item.clipId}'),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            ReorderableDragStartListener(
                              index: i,
                              child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_handle)),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${i + 1}. $title', style: const TextStyle(fontWeight: FontWeight.w600)),
                                  if (clip != null)
                                    Text(
                                      [clip.session.name, if (clip.labels.isNotEmpty) clip.labels.join(', ')].join(' · '),
                                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                    ),
                                  if (item.note.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(children: [
                                        Icon(Icons.sticky_note_2_outlined, size: 15, color: theme.colorScheme.primary),
                                        const SizedBox(width: 4),
                                        Expanded(child: Text(item.note, maxLines: 2, overflow: TextOverflow.ellipsis)),
                                      ]),
                                    ),
                                ]),
                              ),
                            ),
                            Column(mainAxisSize: MainAxisSize.min, children: [
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                IconButton(
                                  key: ValueKey('dossier-up-${item.clipId}'),
                                  tooltip: l10n.l10nFixMoveUp,
                                  icon: const Icon(Icons.keyboard_arrow_up),
                                  onPressed: i == 0 ? null : () => notifier.move(dossier.id, i, -1),
                                ),
                                IconButton(
                                  key: ValueKey('dossier-down-${item.clipId}'),
                                  tooltip: l10n.l10nFixMoveDown,
                                  icon: const Icon(Icons.keyboard_arrow_down),
                                  onPressed: i == dossier.items.length - 1 ? null : () => notifier.move(dossier.id, i, 1),
                                ),
                              ]),
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                IconButton(
                                  key: ValueKey('dossier-note-${item.clipId}'),
                                  tooltip: l10n.l10nFixDossierNote,
                                  icon: const Icon(Icons.edit_note),
                                  onPressed: () async {
                                    final note = await showTextInputDialog(
                                      context: context,
                                      title: l10n.l10nFixDossierNote,
                                      label: l10n.l10nFixDossierNoteHint,
                                      initialValue: item.note,
                                    );
                                    if (note != null) notifier.setNote(dossier.id, item.clipId, note);
                                  },
                                ),
                                IconButton(
                                  tooltip: l10n.l10nFixRemove,
                                  icon: const Icon(Icons.close),
                                  onPressed: () => notifier.removeClip(dossier.id, item.clipId),
                                ),
                              ]),
                            ]),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                key: const ValueKey('dossier-export'),
                onPressed: _exporting || dossier.items.isEmpty ? null : () => _export(dossier, byId),
                icon: _exporting
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.movie_creation_outlined),
                label: Text(_exporting ? l10n.l10nFixDossierExporting : l10n.l10nFixDossierExportVideo),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _export(Dossier dossier, Map<String, LibraryClip> byId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final labels = ref.read(libraryLabelsProvider).value ?? const <String, ViewerTag>{};
    final known = ref.read(knownLabelsProvider);
    final options = await showClipExportModeDialog(context, availableTags: [...labels.values, ...known.values]);
    if (options == null || !mounted) return;
    final destination = await showActionSheet<bool>(
      context,
      title: l10n.dossierExportTitle,
      items: [
        ActionSheetItem(label: l10n.viewerClipSaveToGallery, icon: Icons.photo_library_outlined, value: false),
        ActionSheetItem(label: l10n.viewerClipShare, icon: Icons.share_outlined, value: true),
      ],
    );
    if (destination == null || !mounted) return;
    if (!destination && !await requestGallerySaveAccess()) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.l10nFixDossierNoGalleryPermission)));
      return;
    }
    final plan = planDossier(
      dossier,
      byId,
      titleOf: (c, i) =>
          c.entry.clip.title ??
          clipName(l10n, c.entry.tagIds.map((id) => labels[id] ?? known[id]).nonNulls.firstOrNull, c.entry.clip.requestedAt),
      tagsOf: (c) => [
        for (final id in c.entry.tagIds)
          if ((labels[id] ?? known[id]) case final t?) ClipOverlayTag(name: t.label(l10n), color: t.color),
      ],
      slideFor: (title) => titleSlide(title, options),
    );
    if (plan.clips.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.l10nFixDossierClipsGone)));
      return;
    }
    setState(() => _exporting = true);
    messenger.showSnackBar(SnackBar(content: Text(l10n.l10nFixDossierCreating), duration: const Duration(minutes: 10)));
    final result = await exportDossier(plan, dossier.name, options, share: destination);
    messenger.hideCurrentSnackBar();
    if (mounted) setState(() => _exporting = false);
    messenger.showSnackBar(SnackBar(
      content: Text(result == ClipExportResult.done ? l10n.l10nFixDossierExported : l10n.l10nFixDossierExportFailed),
    ));
  }
}

