import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/gallery_permissions.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_providers.dart';
import '../teams/team_catalog.dart';
import '../viewer/clips/clip_export.dart';
import '../viewer/clips/export_preferences.dart';
import '../viewer/tags/tags.dart';
import '../viewer/ui/clip_list.dart';
import 'clip_filter.dart';
import 'dossier.dart';
import 'dossier_export.dart';
import 'library_clips_provider.dart';

/// "Dossiers" tab of the library: playlists of clips from any session.
class PlaylistsView extends ConsumerWidget {
  const PlaylistsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dossiers = ref.watch(dossiersProvider);
    final theme = Theme.of(context);
    return Stack(children: [
      if (dossiers.isEmpty)
        Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.playlist_play_rounded, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text('Crea tu primer dossier', style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Reúne clips de cualquier sesión, ordénalos, añade notas tácticas y expórtalos como un solo vídeo.',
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
              key: ValueKey('dossier-${d.id}'),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(Icons.playlist_play_rounded, color: theme.colorScheme.onPrimaryContainer),
                ),
                title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${d.items.length} clips · ${DateFormat.yMMMd().format(d.createdAt)}'),
                trailing: IconButton(
                  tooltip: 'Eliminar dossier',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, ref, d),
                ),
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
              title: 'Nuevo dossier',
              label: 'Nombre (rival, jornada, tema…)',
              initialValue: '',
            );
            if (name == null || !context.mounted) return;
            final d = ref.read(dossiersProvider.notifier).create(name);
            await Navigator.of(context).push(DossierPage.route(d.id));
          },
          icon: const Icon(Icons.add),
          label: const Text('Nuevo dossier'),
        ),
      ),
    ]);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Dossier d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Eliminar «${d.name}»?'),
        content: const Text('Los clips no se borran de la biblioteca.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok == true) ref.read(dossiersProvider.notifier).delete(d.id);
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
    if (dossier == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Dossier no encontrado')));
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notifier = ref.read(dossiersProvider.notifier);
    final clips = ref.watch(libraryClipsProvider).value;
    final byId = {for (final c in clips ?? const <LibraryClip>[]) c.id: c};
    return Scaffold(
      appBar: AppBar(
        title: Text(dossier.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Renombrar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final name = await showTextInputDialog(
                context: context,
                title: 'Renombrar dossier',
                label: 'Nombre',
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
        label: const Text('Añadir clips'),
      ),
      body: SafeArea(
        child: Column(children: [
          SwitchListTile(
            key: const ValueKey('dossier-section-intros'),
            dense: true,
            title: const Text('Intro por sesión / rival'),
            subtitle: const Text('Portada del dossier y una diapositiva antes de cada sesión'),
            value: dossier.sectionIntros,
            onChanged: (v) => notifier.setSectionIntros(dossier.id, v),
          ),
          Expanded(
            child: dossier.items.isEmpty
                ? const Center(child: Text('Añade clips con el botón inferior.'))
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
                          ? (clips == null ? 'Cargando…' : 'Clip no disponible')
                          : (clip.entry.clip.title ??
                              clipName(
                                l10n,
                                clip.entry.tagIds.map((id) => labels[id]).nonNulls.firstOrNull,
                                clip.entry.clip.requestedAt,
                              ));
                      return Card(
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
                                  Text('${i + 1}. $title', style: const TextStyle(fontWeight: FontWeight.w700)),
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
                                  tooltip: 'Subir',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.keyboard_arrow_up),
                                  onPressed: i == 0 ? null : () => notifier.move(dossier.id, i, -1),
                                ),
                                IconButton(
                                  key: ValueKey('dossier-down-${item.clipId}'),
                                  tooltip: 'Bajar',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.keyboard_arrow_down),
                                  onPressed: i == dossier.items.length - 1 ? null : () => notifier.move(dossier.id, i, 1),
                                ),
                              ]),
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                IconButton(
                                  key: ValueKey('dossier-note-${item.clipId}'),
                                  tooltip: 'Nota táctica',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.edit_note),
                                  onPressed: () async {
                                    final note = await showTextInputDialog(
                                      context: context,
                                      title: 'Nota táctica',
                                      label: 'Aparece 5 s tras el clip',
                                      initialValue: item.note,
                                    );
                                    if (note != null) notifier.setNote(dossier.id, item.clipId, note);
                                  },
                                ),
                                IconButton(
                                  tooltip: 'Quitar',
                                  visualDensity: VisualDensity.compact,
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
                label: Text(_exporting ? 'Exportando…' : 'Exportar vídeo unificado'),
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
    final destination = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Guardar en la galería'),
            onTap: () => Navigator.pop(context, false),
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('Compartir'),
            onTap: () => Navigator.pop(context, true),
          ),
        ]),
      ),
    );
    if (destination == null || !mounted) return;
    if (!destination && !await requestGallerySaveAccess()) {
      messenger.showSnackBar(const SnackBar(content: Text('Sin permiso para guardar en la galería.')));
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
      messenger.showSnackBar(const SnackBar(content: Text('Los clips del dossier ya no están en la biblioteca.')));
      return;
    }
    setState(() => _exporting = true);
    messenger.showSnackBar(const SnackBar(content: Text('Creando el vídeo del dossier…'), duration: Duration(minutes: 10)));
    final result = await exportDossier(plan, dossier.name, options, share: destination);
    messenger.hideCurrentSnackBar();
    if (mounted) setState(() => _exporting = false);
    messenger.showSnackBar(SnackBar(
      content: Text(result == ClipExportResult.done ? 'Dossier exportado.' : 'No se pudo exportar el dossier.'),
    ));
  }
}

/// Picks clips from the whole library with combinable filters (team, player, tags, rival/session).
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = ref.watch(libraryClipsProvider);
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final playersByTeam = ref.watch(teamPlayersProvider).value ?? const <String, List<TeamPlayerSummary>>{};
    final already = {for (final i in widget.dossier.items) i.clipId};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Añadir clips'),
        actions: [
          if (!_filter.isEmpty)
            TextButton(onPressed: () => setState(() => _filter = const ClipFilter()), child: const Text('Limpiar')),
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
          final tagNames = ({for (final c in clips) ...c.labels}.toList()..sort());
          final shownPlayers = [
            for (final e in playersByTeam.entries)
              if (_filter.teamIds.isEmpty || _filter.teamIds.contains(e.key)) ...e.value,
          ];
          final visible = _filter.apply(clips);
          Widget group(String title, List<Widget> chips) => chips.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 8, runSpacing: 0, children: chips),
                  ]),
                );
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: TextField(
                key: const ValueKey('dossier-picker-text'),
                decoration: const InputDecoration(
                  hintText: 'Rival o sesión',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _filter = _filter.copyWith(text: v)),
              ),
            ),
            group('Equipo', [
              for (final t in teams)
                FilterChip(
                  key: ValueKey('dossier-team-${t.id}'),
                  label: Text(t.name),
                  selected: _filter.teamIds.contains(t.id),
                  onSelected: (_) => setState(() => _filter = _filter.copyWith(teamIds: toggled(_filter.teamIds, t.id))),
                ),
            ]),
            group('Jugador', [
              for (final p in shownPlayers)
                FilterChip(
                  key: ValueKey('dossier-player-${p.id}'),
                  label: Text('${p.number} ${p.name}'),
                  selected: _filter.players.contains(p.name),
                  onSelected: (_) => setState(() => _filter = _filter.copyWith(players: toggled(_filter.players, p.name))),
                ),
            ]),
            group('Etiquetas', [
              for (final t in tagNames)
                FilterChip(
                  key: ValueKey('dossier-tag-$t'),
                  label: Text(t),
                  selected: _filter.tags.contains(t),
                  onSelected: (_) => setState(() => _filter = _filter.copyWith(tags: toggled(_filter.tags, t))),
                ),
            ]),
            const Divider(),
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
                            DateFormat.yMd().add_Hm().format(c.entry.clip.requestedAt);
                        return CheckboxListTile(
                          key: ValueKey('dossier-pick-${c.id}'),
                          value: isIn || picked,
                          onChanged: isIn
                              ? null
                              : (v) => setState(() => v == true ? _selected.add(c.id) : _selected.remove(c.id)),
                          title: Text(title),
                          subtitle: Text(
                            [c.session.name, if (c.labels.isNotEmpty) c.labels.join(', ')].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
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
}
