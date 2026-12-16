import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../library/data/library_database.dart' show ContentLinkRow, SessionRow;
import '../../library/library_providers.dart';
import '../club_public_providers.dart';
import '../domain/club_publish_repository.dart';
import 'linked_documents.dart';
import 'public_errors.dart';
import 'public_player_page.dart';
import '../../../app/vincere_app_bar.dart';

/// Name of a session of this device, null when the link points to one made on another device.
final _linkedSessionProvider = FutureProvider.autoDispose.family<SessionRow?, String>(
  (ref, id) => ref.read(libraryDatabaseProvider).session(id),
);

/// A document or image of the club library: open it in Drive (images are also shown here, streamed
/// with the session's authorization) and see the videos and sessions it is linked to. Nothing is
/// written to disk.
class PublicDocumentPage extends ConsumerWidget {
  const PublicDocumentPage({super.key, required this.clipId});

  final String clipId;

  static Route<void> route(String clipId) =>
      MaterialPageRoute<void>(builder: (_) => PublicDocumentPage(clipId: clipId));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final all = ref.watch(visiblePublishedClipsProvider).value ?? const <PublishedClip>[];
    final byId = {for (final c in all) c.id: c};
    final doc = byId[clipId];
    final links = ref.watch(contentLinksProvider(clipId)).value ?? const <ContentLinkRow>[];
    return Scaffold(
      appBar: VincereAppBar(leading: const BackButton(), title: Text(doc?.title ?? l10n.clubDocsTitle, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: doc == null
            ? Center(child: Text(l10n.clubDocsUnavailable, textAlign: TextAlign.center))
            : ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Icon(contentKindIcon(doc.kind), color: muted),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(doc.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                        [contentKindName(l10n, doc.kind), ?doc.teamName, DateFormat.yMMMd(l10n.localeName).format(doc.publishedAt)].join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        key: const ValueKey('doc-open'),
                        onPressed: () => openClubDocument(context, ref, doc),
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: Text(l10n.clubDocsOpen),
                      ),
                    ]),
                  ),
                  if (doc.kind == 'image') _RemoteImage(clip: doc),
                  const FlatDivider(),
                  SectionHeader.editorial(l10n.clubDocsLinked),
                  if (links.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(l10n.clubDocsLinkedNone, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                    ),
                  for (final link in links) ...[
                    _LinkedRow(link: link, other: link.fromId == clipId ? link.toId : link.fromId, byId: byId),
                    const FlatDivider(indent: 16),
                  ],
                ],
              ),
      ),
    );
  }
}

class _LinkedRow extends ConsumerWidget {
  const _LinkedRow({required this.link, required this.other, required this.byId});

  final ContentLinkRow link;
  final String other;
  final Map<String, PublishedClip> byId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final clip = byId[other];
    // A published session is known by the collection id its clips carry.
    final published = clip == null ? byId.values.where((c) => c.collectionId == other).firstOrNull : null;
    final session = clip == null && published == null ? ref.watch(_linkedSessionProvider(other)).value : null;
    return FlatListRow(
      key: ValueKey('linked-item-$other'),
      icon: clip != null ? contentKindIcon(clip.kind) : Icons.event_note_outlined,
      title: clip?.title ?? published?.collectionName ?? session?.name ?? l10n.clubDocsUnavailable,
      meta: [
        if (clip != null) contentKindName(l10n, clip.kind) else if (published != null || session != null) l10n.clubDocsSession,
        ?(clip ?? published)?.teamName,
      ],
      trailing: !canUnlink(link, ref.watch(publishActorProvider)) ? null : IconButton(
        key: ValueKey('doc-unlink-$other'),
        tooltip: l10n.clubDocsUnlink,
        icon: const Icon(Icons.link_off_rounded),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          final repo = ref.read(clubPublishRepositoryProvider);
          if (repo == null) return;
          try {
            await repo.removeLink(link.id, fromId: link.fromId);
            HapticFeedback.lightImpact();
          } catch (error) {
            messenger.showSnackBar(SnackBar(content: Text(clubPublicErrorMessage(l10n, error))));
          }
        },
      ),
      onTap: clip == null || clip.kind != 'video'
          ? null
          : () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              final repo = ref.read(clubPublishRepositoryProvider);
              if (repo == null) return;
              try {
                final source = await repo.playbackSource(clip.id);
                await navigator.push(MaterialPageRoute<void>(
                  builder: (_) => PublicPlayerPage(source: source, title: clip.title, clipId: clip.id),
                ));
              } catch (error) {
                messenger.showSnackBar(SnackBar(content: Text(clubPublicErrorMessage(l10n, error))));
              }
            },
    );
  }
}

class _RemoteImage extends ConsumerStatefulWidget {
  const _RemoteImage({required this.clip});

  final PublishedClip clip;

  @override
  ConsumerState<_RemoteImage> createState() => _RemoteImageState();
}

class _RemoteImageState extends ConsumerState<_RemoteImage> {
  late final Future<({String url, Map<String, String> headers})?> _source = _load();

  Future<({String url, Map<String, String> headers})?> _load() async {
    final repo = ref.read(clubPublishRepositoryProvider);
    if (repo == null) return null;
    try {
      final source = await repo.playbackSource(widget.clip.id);
      if (source is! RemotePlayback) return null;
      return (url: source.uri.toString(), headers: await source.headers());
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = SizedBox(height: 120, child: Icon(Icons.broken_image_outlined, size: 40, color: scheme.onSurfaceVariant));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: FutureBuilder(
        future: _source,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
          }
          final data = snapshot.data;
          if (data == null) return fallback;
          return ClipRRect(
            borderRadius: BorderRadius.circular(kChipRadius),
            child: Image.network(
              data.url,
              key: const ValueKey('doc-image'),
              headers: data.headers,
              fit: BoxFit.contain,
              cacheWidth: 1600,
              semanticLabel: widget.clip.title,
              errorBuilder: (_, _, _) => fallback,
            ),
          );
        },
      ),
    );
  }
}
