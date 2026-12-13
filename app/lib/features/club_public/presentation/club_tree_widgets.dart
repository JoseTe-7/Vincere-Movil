import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../club/club_author_chip.dart';
import '../club_public_providers.dart';
import '../domain/club_publish_repository.dart';
import '../domain/club_tree.dart';
import 'linked_documents.dart';

/// Small inline label with an icon (no pill, no fill). [primary] tints it for "saved in your library".
class ClubPill extends StatelessWidget {
  const ClubPill({super.key, required this.icon, required this.text, this.primary = false});
  final IconData icon;
  final String text;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = primary ? scheme.primary : scheme.onSurfaceVariant;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: fg),
      const SizedBox(width: 4),
      Flexible(
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg)),
      ),
    ]);
  }
}


/// "Cloud only" vs "saved in your library" for [saved] of [total] clips.
class ClubSaveBadge extends StatelessWidget {
  const ClubSaveBadge({super.key, required this.saved, required this.total});
  final int saved;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (saved <= 0) return ClubPill(icon: Icons.cloud_outlined, text: l10n.clubTreeCloudOnly);
    if (saved >= total) {
      return ClubPill(icon: Icons.download_done_rounded, text: total == 1 ? l10n.clubPublicInLibrary : l10n.clubTreeAllSaved, primary: true);
    }
    return ClubPill(icon: Icons.cloud_download_outlined, text: l10n.clubTreeSavedCount(saved, total), primary: true);
  }
}

IconData clubKindIcon(String? kind) => switch (kind) {
      clubKindSession => Icons.event_note_outlined,
      clubKindDossier => Icons.collections_bookmark_outlined,
      _ => Icons.video_library_outlined,
    };

String clubKindLabel(AppLocalizations l10n, ClubGroup g) => switch (g.kind) {
      clubKindDossier => l10n.clubTreeKindCollection,
      null => l10n.clubTreeLoose,
      _ => l10n.clubTreeKindSession,
    };

/// Items of [clips] that can be saved or edited (documents and images are only opened).
List<PublishedClip> clubVideosOf(Iterable<PublishedClip> clips) => [for (final c in clips) if (c.kind == 'video') c];

/// "3 clips" for videos only, "3 items" when documents or images are mixed in.
String clubCountLabel(AppLocalizations l10n, List<PublishedClip> clips) =>
    clips.every((c) => c.kind == 'video') ? l10n.clubPublicSubjectClips(clips.length) : l10n.clubScopeItems(clips.length);

String clubGroupTitle(AppLocalizations l10n, ClubGroup g) => g.isLoose ? l10n.clubTreeLoose : (g.name ?? clubKindLabel(l10n, g));

/// Size line of a save confirmation: "about 12.4 MB", "at least 3 MB" or "unknown".
String clubSizeLabel(AppLocalizations l10n, Iterable<PublishedClip> clips) {
  final s = clubSizeOf(clips);
  if (s.bytes == 0 && s.partial) return l10n.clubTreeSizeUnknown;
  final text = clubFormatBytes(s.bytes);
  return s.partial ? l10n.clubTreeSizeAtLeast(text) : '~ $text';
}

/// Leading visual of a row: a small content thumbnail (subtle border) or a bare icon, never a box.
class ClubCover extends ConsumerWidget {
  const ClubCover({super.key, this.clip, required this.icon, this.busy = false, this.imageKey});

  /// The clip whose miniature is shown (cached thumbnail, fetched on first use, never the video).
  final PublishedClip? clip;
  final IconData icon;
  final bool busy;
  final Key? imageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final c = clip;
    final thumb = c == null ? null : ref.watch(publishedThumbnailProvider((id: c.id, ref: c.thumbnailRef))).value;
    final fallback = SizedBox(width: 28, child: Icon(icon, color: scheme.onSurfaceVariant, size: 24));
    if (busy) return const SizedBox(width: 28, height: 24, child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))));
    if (thumb == null) return fallback;
    return Container(
      width: 64,
      height: 48,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(kChipRadius), border: Border.all(color: scheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: Image.file(
        thumb,
        key: imageKey,
        fit: BoxFit.cover,
        cacheWidth: 192,
        semanticLabel: c == null ? null : l10n.clubCloudThumbnailOf(c.title),
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Flat row shell shared by the three levels: [FlatListRow] plus a 1 px divider below.
class ClubRow extends StatelessWidget {
  const ClubRow({super.key, required this.title, this.meta = const [], this.leading, this.extra, this.trailing, this.onTap});
  final String title;
  final List<String> meta;
  final Widget? leading;
  final Widget? extra;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FlatListRow(
        title: title,
        meta: meta,
        leading: leading,
        extra: extra,
        trailing: trailing,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
      const FlatDivider(),
    ]);
  }
}

/// Level 1: one team (or the whole club).
class ClubTeamCard extends StatelessWidget {
  const ClubTeamCard({super.key, required this.team, required this.onTap});
  final ClubTeam team;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final clips = team.clips;
    return ClubRow(
      onTap: onTap,
      leading: ClubCover(clip: team.groups.first.cover, icon: Icons.groups_outlined),
      title: team.name,
      meta: [clubCountLabel(l10n, clips), l10n.clubTreeLatest(DateFormat.yMMMd(l10n.localeName).format(team.latest))],
      extra: clubVideosOf(clips).isEmpty ? null : ClubSaveBadge(saved: team.savedCount, total: clubVideosOf(clips).length),
      trailing: Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

/// Level 2: a session, a collection or the loose clips of a team.
class ClubGroupCard extends StatelessWidget {
  const ClubGroupCard({super.key, required this.group, required this.onTap, this.onSave, this.saveKey});
  final ClubGroup group;
  final VoidCallback onTap;

  /// Null hides the "save all" button (everything saved, or no connection).
  final VoidCallback? onSave;
  final Key? saveKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final authors = group.authors;
    return ClubRow(
      onTap: onTap,
      leading: ClubCover(clip: group.cover, icon: clubKindIcon(group.kind), imageKey: ValueKey('public-cover-${group.key}')),
      title: clubGroupTitle(l10n, group),
      meta: [
        if (!group.isLoose) clubKindLabel(l10n, group),
        clubCountLabel(l10n, group.clips),
        DateFormat.yMMMd(l10n.localeName).format(group.latest),
      ],
      extra: Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (authors.isNotEmpty) ClubPill(icon: Icons.person_outline, text: l10n.clubTreeBy(authors.join(', '))),
        if (clubVideosOf(group.clips).isNotEmpty) ClubSaveBadge(saved: group.savedCount, total: clubVideosOf(group.clips).length),
      ]),
      trailing: onSave != null
          ? IconButton(
              key: saveKey,
              tooltip: l10n.clubTreeSaveGroup,
              icon: const Icon(Icons.download_rounded),
              onPressed: onSave,
            )
          : Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

/// Level 3 header: what the group is and the explicit "save all" action with its size. Plain
/// hierarchical text, no box.
class ClubGroupHeader extends StatelessWidget {
  const ClubGroupHeader({super.key, required this.group, this.onSave});
  final ClubGroup group;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final videos = clubVideosOf(group.clips);
    final pending = videos.where((c) => !c.downloaded).toList();
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(clubKindIcon(group.kind), color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Text(clubGroupTitle(l10n, group), maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            ClubPill(icon: Icons.video_library_outlined, text: clubCountLabel(l10n, group.clips)),
            if (videos.isNotEmpty) ClubSaveBadge(saved: group.savedCount, total: videos.length),
            if (pending.isNotEmpty) ClubPill(icon: Icons.storage_outlined, text: clubSizeLabel(l10n, pending)),
          ]),
          if (pending.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonalIcon(
                key: const ValueKey('public-save-group'),
                onPressed: onSave,
                icon: const Icon(Icons.download_rounded),
                label: Text(l10n.clubTreeSaveGroup),
              ),
            ),
          ],
        ]),
      ),
      const FlatDivider(),
    ]);
  }
}

/// Level 3: one clip.
class ClubClipTile extends StatelessWidget {
  const ClubClipTile({super.key, required this.clip, required this.busy, required this.onTap, this.onImport, this.showTeam = true});
  final PublishedClip clip;
  final bool busy;
  final VoidCallback onTap;

  /// "Import a copy to edit" (videos only); null hides the button.
  final VoidCallback? onImport;

  /// Flat (filtered) lists show the team; inside a group it is already known.
  final bool showTeam;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final seconds = ((clip.durationMs ?? 0) / 1000).round();
    final author = (clip.authorName ?? '').trim();
    final tags = clip.tags.where((t) => t.name.isNotEmpty).toList();
    return ClubRow(
      onTap: busy ? null : onTap,
      leading: ClubCover(
        clip: clip,
        icon: clip.downloaded ? Icons.check_circle_outline : contentKindIcon(clip.kind),
        busy: busy,
        imageKey: ValueKey('public-thumb-${clip.id}'),
      ),
      title: clip.title,
      trailing: clip.kind != 'video'
          ? Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant)
          : onImport == null
              ? null
              : IconButton(
                  key: ValueKey('public-import-${clip.id}'),
                  tooltip: l10n.clubImportCopyAction,
                  icon: const Icon(Icons.library_add_outlined),
                  onPressed: busy ? null : onImport,
                ),
      meta: [
        if (clip.kind != 'video') contentKindName(l10n, clip.kind),
        if (seconds > 0) l10n.viewerClipDuration(seconds),
        DateFormat.yMMMd(l10n.localeName).format(clip.publishedAt),
        if (showTeam && clip.collectionName != null) clip.collectionName!,
      ],
      extra: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (author.isNotEmpty) ClubAuthorChip(key: ValueKey('public-author-${clip.id}'), name: author, role: clip.authorRole),
          if (showTeam) ClubPill(icon: Icons.groups_outlined, text: l10n.clubPublicFromTeam(clip.teamName ?? l10n.clubPublicWholeClub)),
          if (clip.category != null) ClubPill(icon: Icons.sell_outlined, text: clip.category!),
          if (clip.kind == 'video') ClubSaveBadge(key: ValueKey('public-saved-${clip.id}'), saved: clip.downloaded ? 1 : 0, total: 1),
        ]),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(spacing: 12, runSpacing: 4, children: [
            for (final (i, t) in tags.indexed) _TagPill(key: ValueKey('public-tag-${clip.id}-$i'), tag: t),
          ]),
        ],
      ]),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({super.key, required this.tag});
  final PublishedTag tag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final who = (tag.authorName ?? '').trim();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: Color(tag.color), shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Flexible(
        child: Text(who.isEmpty ? tag.name : '${tag.name} · $who', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall),
      ),
    ]);
  }
}

/// Static placeholder rows while the first load is under way (no animation: it never keeps a
/// frame scheduled).
class ClubSkeleton extends StatelessWidget {
  const ClubSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget box(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
        );
    return ListView(
      key: const ValueKey('public-skeleton'),
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      children: [
        for (var i = 0; i < 4; i++)
          ClubRow(
            leading: box(28, 24),
            title: '',
            extra: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [box(140, 14), const SizedBox(height: 8), box(90, 10)]),
          ),
      ],
    );
  }
}
