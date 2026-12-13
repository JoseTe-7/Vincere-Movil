import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../club/club_providers.dart';
import '../../library/data/library_database.dart' show ClipEntry, ContentLinkRow;
import '../../library/library_providers.dart' show sessionClipsProvider;
import '../club_public_providers.dart';
import '../domain/club_publish_repository.dart';
import 'public_document_page.dart';
import 'public_errors.dart';
import 'publish_actions.dart' show publishKindSession;

/// Opens a URL in the app that handles it (Drive, the browser). Overridden in tests.
final externalUrlOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (_) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

IconData contentKindIcon(String kind) => switch (kind) {
      'document' => Icons.description_outlined,
      'image' => Icons.image_outlined,
      _ => Icons.play_arrow_rounded,
    };

String contentKindName(AppLocalizations l10n, String kind) => switch (kind) {
      'document' => l10n.clubKindDocument,
      'image' => l10n.clubKindImage,
      _ => l10n.clubKindVideo,
    };

/// The page where Drive shows [clip]: its web link, or the viewer of its file id. Null when
/// neither is known. Only https is ever opened.
Uri? documentUrlOf(PublishedClip clip) {
  final link = Uri.tryParse(clip.webViewLink ?? '');
  if (link != null && link.scheme == 'https') return link;
  // Items indexed straight from the folder are `drive:<fileId>`.
  const prefix = 'drive:';
  if (!clip.id.startsWith(prefix)) return null;
  return Uri.https('drive.google.com', '/file/d/${clip.id.substring(prefix.length)}/view');
}

/// Opens [clip] in Drive without downloading it; a failure becomes a message.
Future<void> openClubDocument(BuildContext context, WidgetRef ref, PublishedClip clip) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final url = documentUrlOf(clip);
  var opened = false;
  if (url != null) {
    try {
      opened = await ref.read(externalUrlOpenerProvider)(url);
    } catch (_) {
      opened = false;
    }
  }
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(l10n.clubDocsOpenFailed)));
}

/// The ids under which the rest of the club knows the local session [sessionId]: the collection
/// ids it was published with (newest first). Empty while it has not been published as a session.
/// The local session id means nothing on another device, so it is never written to Drive.
final publishedSessionIdsProvider = Provider.autoDispose.family<List<String>, String>((ref, sessionId) {
  final clips = {for (final e in ref.watch(sessionClipsProvider(sessionId)).value ?? const <ClipEntry>[]) e.clip.id};
  return {
    for (final c in ref.watch(visiblePublishedClipsProvider).value ?? const <PublishedClip>[])
      if (c.collectionKind == publishKindSession && clips.contains(c.clipId)) ?c.collectionId,
  }.toList();
});

/// A link is removed by who made it or by a club administrator.
bool canUnlink(ContentLinkRow link, PublishActor actor) {
  String norm(String? v) => (v ?? '').trim().toLowerCase();
  return actor.isClubAdmin || (norm(actor.name).isNotEmpty && norm(link.authorName) == norm(actor.name));
}

/// "Documents" of a video or a session: the PDFs, Google Docs and images linked to any of
/// [targetIds], with "Link document" and unlink. Renders nothing while there is no club library.
class LinkedDocumentsSection extends ConsumerStatefulWidget {
  const LinkedDocumentsSection({super.key, required this.targetIds, required this.targetKind, this.onBeforeOpen});

  /// Published clip id, or the shared ids of a published session (see [publishedSessionIdsProvider]);
  /// empty: the session is not published and nothing can be linked.
  final List<String> targetIds;

  /// 'video' | 'session'.
  final String targetKind;

  /// Called before leaving the screen (the player pauses).
  final VoidCallback? onBeforeOpen;

  @override
  ConsumerState<LinkedDocumentsSection> createState() => _LinkedDocumentsSectionState();
}

class _LinkedDocumentsSectionState extends ConsumerState<LinkedDocumentsSection> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() op) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await op();
      HapticFeedback.lightImpact();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(clubPublicErrorMessage(l10n, error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _link(List<PublishedClip> candidates) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(clubPublishRepositoryProvider);
    if (repo == null) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.clubDocsNoneAvailable)));
      return;
    }
    final picked = await showAppPicker<String>(
      context,
      title: l10n.clubDocsPickTitle,
      searchable: true,
      searchHint: l10n.clubDocsSearch,
      emptyLabel: l10n.clubDocsNoMatches,
      items: [
        for (final c in candidates)
          PickerItem(value: c.id, label: c.title, subtitle: c.teamName, icon: contentKindIcon(c.kind)),
      ],
    );
    final id = picked?.value;
    if (id == null || !mounted) return;
    final author = ref.read(authorStampProvider)?.name;
    await _run(() async {
      for (final target in widget.targetIds) {
        await repo.addLink(fromId: id, toId: target, kind: widget.targetKind, authorName: author);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(clubPublishRepositoryProvider);
    if (repo == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final all = ref.watch(visiblePublishedClipsProvider).value ?? const <PublishedClip>[];
    final byId = {for (final c in all) c.id: c};
    final actor = ref.watch(publishActorProvider);
    // The document is the other end of each link, whichever way it was written.
    final linked = <String, List<ContentLinkRow>>{};
    for (final target in widget.targetIds) {
      for (final l in ref.watch(contentLinksProvider(target)).value ?? const <ContentLinkRow>[]) {
        if (l.toId == target) {
          (linked[l.fromId] ??= []).add(l);
        } else if (byId[l.toId] case final other? when other.kind != 'video') {
          (linked[l.toId] ??= []).add(l);
        }
      }
    }
    final candidates = [
      for (final c in all)
        if (c.kind == 'document' && !linked.containsKey(c.id)) c,
    ];

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
        child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Semantics(
            header: true,
            child: Text(l10n.clubDocsTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          if (widget.targetIds.isNotEmpty) TextButton.icon(
            key: const ValueKey('doc-link'),
            onPressed: _busy ? null : () => _link(candidates),
            icon: const Icon(Icons.add_link_rounded),
            label: Text(l10n.clubDocsLink),
          ),
        ]),
      ),
      if (_busy) const LinearProgressIndicator(),
      if (linked.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            widget.targetIds.isEmpty ? l10n.clubDocsSessionNotPublished : l10n.clubDocsNone,
            key: ValueKey(widget.targetIds.isEmpty ? 'docs-not-published' : 'docs-none'),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ),
      for (final MapEntry(key: docId, value: links) in linked.entries) ...[
        _row(l10n, repo, docId, byId[docId], [for (final l in links) if (canUnlink(l, actor)) l]),
        const FlatDivider(indent: 16),
      ],
    ]);
  }

  Widget _row(AppLocalizations l10n, ClubPublishRepository repo, String docId, PublishedClip? doc, List<ContentLinkRow> removable) {
    return FlatListRow(
      key: ValueKey('linked-doc-$docId'),
      icon: contentKindIcon(doc?.kind ?? 'document'),
      title: doc?.title ?? l10n.clubDocsUnavailable,
      meta: [if (doc != null) contentKindName(l10n, doc.kind), ?doc?.teamName],
      trailing: removable.isEmpty
          ? null
          : IconButton(
              key: ValueKey('doc-unlink-$docId'),
              tooltip: l10n.clubDocsUnlink,
              icon: const Icon(Icons.link_off_rounded),
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                        for (final link in removable) {
                          await repo.removeLink(link.id, fromId: link.fromId);
                        }
                      }),
            ),
      onTap: doc == null
          ? null
          : () {
              widget.onBeforeOpen?.call();
              if (doc.kind == 'image') {
                Navigator.of(context).push(PublicDocumentPage.route(doc.id));
              } else {
                openClubDocument(context, ref, doc);
              }
            },
    );
  }
}
