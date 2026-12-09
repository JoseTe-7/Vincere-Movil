import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:replay_protocol/replay_protocol.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../camera/invite_sheet.dart';
import '../club/club_author_chip.dart';
import '../club/club_role.dart';
import '../remote/remote_providers.dart' show scannedRemoteInfoProvider;
import '../viewer/scan/qr_scan_page.dart';
import '../viewer/tags/tags.dart';
import 'multitag_adapters.dart' show taggerSinkProvider, taggerUnsavedProvider;
import 'multitag_host_providers.dart';
import 'multitag_providers.dart';
import 'tagger_client.dart';
import 'tagger_secret.dart';

/// Person row used by both panels: name and role pill, online dot, optional trailing action.
class _TaggerTile extends StatelessWidget {
  const _TaggerTile({required this.info, this.onKick});

  final TaggerInfo info;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      key: ValueKey('tagger-${info.deviceId}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.circle, size: 12, color: info.online ? VincerePalette.of(context).success : scheme.outline),
      title: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ClubAuthorChip(name: info.name, role: ClubRole.parse(info.role)),
      ),
      subtitle: Text(info.online ? l10n.taggersOnline : l10n.taggersOffline),
      trailing: onKick == null
          ? null
          : TextButton(onPressed: onKick, child: Text(l10n.taggersKick)),
    );
  }
}

// region Host (Camera)

/// "Taggers N" chip of the Camera HUD; opens the roster.
class TaggersHostChip extends ConsumerWidget {
  const TaggersHostChip({super.key, required this.builder});

  /// Builds the chip around its label so the HUD keeps its own glass style.
  final Widget Function(String label) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final online = ref.watch(taggerRosterProvider).value?.where((t) => t.online).length ?? 0;
    return Semantics(
      button: true,
      label: '${l10n.taggersTitle} $online',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('camera-taggers-chip'),
        onTap: () => showTaggersHostSheet(context),
        child: builder('${l10n.taggersTitle} $online'),
      ),
    );
  }
}

Future<void> showTaggersHostSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (_) => const TaggersHostSheet(),
    );

class TaggersHostSheet extends ConsumerWidget {
  const TaggersHostSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final host = ref.watch(taggerHostProvider);
    final roster = ref.watch(taggerRosterProvider).value ?? host.roster;
    final discards = host.discards.length;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l10n.taggersTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(l10n.taggersHostHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          if (roster.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text(l10n.taggersEmpty, style: theme.textTheme.bodyMedium)),
            )
          else
            for (final t in roster)
              _TaggerTile(
                info: t,
                onKick: () {
                  host.kick(t.deviceId);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.taggersKicked(t.name))));
                },
              ),
          if (discards > 0) ...[
            const SizedBox(height: 8),
            Text(l10n.taggersDiscarded(discards), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 12),
          Text(l10n.multitagFlowActivityTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _ActivityFeed(events: ref.watch(taggerActivityProvider).value ?? host.activity),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            key: const Key('taggers-show-qr'),
            onPressed: () {
              Navigator.of(context).pop();
              unawaited(showInviteSheet(context));
            },
            icon: const Icon(Icons.qr_code_2_rounded),
            label: Text(l10n.taggersShowQr),
          ),
        ]),
      ),
    );
  }
}

/// What the taggers did lately, newest first, each line with its author.
class _ActivityFeed extends StatelessWidget {
  const _ActivityFeed({required this.events});

  final List<TagEvent> events;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (events.isEmpty) {
      return Text(l10n.multitagFlowActivityEmpty, key: const Key('taggers-activity-empty'), style: theme.textTheme.bodySmall);
    }
    final latest = events.reversed.take(8).toList();
    return Column(key: const Key('taggers-activity'), crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final e in latest)
        Padding(
          key: ValueKey('activity-${e.id}'),
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Icon(
              switch (e.kind) {
                TagEventKind.tagAdd => Icons.add_circle_outline_rounded,
                TagEventKind.tagRemove => Icons.remove_circle_outline_rounded,
                TagEventKind.clipTitle => Icons.edit_outlined,
              },
              size: 16,
              color: e.tagColor == null ? theme.colorScheme.onSurfaceVariant : Color(e.tagColor!),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                switch (e.kind) {
                  TagEventKind.tagAdd => l10n.multitagFlowActivityAdded(e.authorName, e.tagName ?? e.tagId ?? ''),
                  TagEventKind.tagRemove => l10n.multitagFlowActivityRemoved(e.authorName, e.tagName ?? e.tagId ?? ''),
                  TagEventKind.clipTitle => l10n.multitagFlowActivityTitleSet(e.authorName, e.title ?? ''),
                },
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ]),
        ),
    ]);
  }
}

// endregion

// region Client (Viewer)

/// Header button of the live console: shows how many are tagging and opens the team panel.
class TaggersButton extends ConsumerWidget {
  const TaggersButton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(taggerSessionProvider);
    final joined = session.client.phase == TaggerPhase.joined;
    final online = session.client.roster.where((t) => t.online).length;
    final unsaved = ref.watch(taggerUnsavedProvider).length;
    return IconButton(
      key: const ValueKey('live-console-taggers'),
      tooltip: l10n.taggersTitle,
      color: color,
      onPressed: () => showTaggersSheet(context),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      icon: Badge(
        isLabelVisible: (joined && online > 0) || unsaved > 0,
        backgroundColor: unsaved > 0 ? Theme.of(context).colorScheme.error : null,
        label: Text(unsaved > 0 ? '!' : '$online'),
        child: Icon(joined ? Icons.groups_rounded : Icons.groups_outlined),
      ),
    );
  }
}

Future<void> showTaggersSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (_) => const TaggersSheet(),
    );

class TaggersSheet extends ConsumerWidget {
  const TaggersSheet({super.key});

  Future<void> _scan(BuildContext context, WidgetRef ref) async {
    final scanned = ref.read(scannedTaggerSecretProvider.notifier);
    await Navigator.of(context).push<Object?>(MaterialPageRoute(builder: (_) => const QrScanPage()));
    final secret = ref.read(scannedTaggerSecretProvider);
    scanned.set(null);
    ref.read(scannedRemoteInfoProvider.notifier).set(null);
    if (secret != null) await ref.read(taggerKeyProvider.notifier).set(secret);
  }

  Future<void> _paste(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.taggersPasteLink),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.taggersLinkLabel),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: Text(MaterialLocalizations.of(ctx).okButtonLabel)),
        ],
      ),
    );
    controller.dispose();
    if (text == null || !context.mounted) return;
    final secret = parseTaggerSecret(text);
    if (secret == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.taggersLinkInvalid)));
      return;
    }
    await ref.read(taggerKeyProvider.notifier).set(secret);
  }

  static String? _statusText(AppLocalizations l10n, TaggerClientState c) => switch (c.phase) {
        TaggerPhase.joining => l10n.taggersJoining,
        TaggerPhase.joined => l10n.taggersJoined(c.roster.where((t) => t.online).length),
        TaggerPhase.offline => l10n.taggersWaiting,
        TaggerPhase.kicked => l10n.taggersKickedYou,
        TaggerPhase.rejected => switch (c.reason) {
            'bad_signature' => l10n.taggersRejectedKey,
            'stale_ts' => l10n.taggersRejectedClock,
            _ => l10n.taggersRejectedOther,
          },
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(taggerSessionProvider);
    final c = session.client;
    final unsaved = ref.watch(taggerUnsavedProvider).length;
    final scannerAvailable = ref.watch(qrScannerAvailableProvider).value ?? false;
    final failed = c.phase == TaggerPhase.rejected || c.phase == TaggerPhase.kicked;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l10n.taggersTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (!session.hasKey)
            Text(l10n.taggersNeedKey, style: theme.textTheme.bodyMedium)
          else ...[
            Text(
              _statusText(l10n, c) ?? '',
              key: const Key('taggers-status'),
              style: theme.textTheme.bodyMedium?.copyWith(color: failed ? theme.colorScheme.error : null),
            ),
            if (c.pending > 0) ...[
              const SizedBox(height: 4),
              Text(l10n.taggersPending(c.pending), style: theme.textTheme.bodySmall),
            ],
            if (unsaved > 0) ...[
              const SizedBox(height: 4),
              Row(key: const Key('taggers-unsaved'), children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: theme.colorScheme.error),
                const SizedBox(width: 6),
                Expanded(child: Text(l10n.multitagFixUnsaved(unsaved), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error))),
                TextButton(
                  key: const Key('taggers-unsaved-retry'),
                  onPressed: () => unawaited(ref.read(taggerSinkProvider).retryUnsaved()),
                  child: Text(l10n.multitagFixRetry),
                ),
              ]),
            ],
            const SizedBox(height: 8),
            for (final t in c.roster) _TaggerTile(info: t),
          ],
          const SizedBox(height: 12),
          if (!session.hasKey || failed)
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (scannerAvailable)
                FilledButton.icon(
                  key: const Key('taggers-scan'),
                  onPressed: () => _scan(context, ref),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(l10n.taggersJoinScan),
                ),
              OutlinedButton.icon(
                key: const Key('taggers-paste'),
                onPressed: () => _paste(context, ref),
                icon: const Icon(Icons.link_rounded),
                label: Text(l10n.taggersPasteLink),
              ),
            ]),
        ]),
      ),
    );
  }
}

/// A subtle notice that fades in (150 ms, instant with Reduce Motion) when another tagger
/// tags or untags, and fades out a few seconds later.
class RemoteTagNotice extends ConsumerStatefulWidget {
  const RemoteTagNotice({super.key});

  @override
  ConsumerState<RemoteTagNotice> createState() => _RemoteTagNoticeState();
}

class _RemoteTagNoticeState extends ConsumerState<RemoteTagNotice> {
  static const _visibleFor = Duration(seconds: 3);
  Timer? _hide;
  TagEvent? _event;
  bool _visible = false;

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  void _show(TagEvent e) {
    _hide?.cancel();
    setState(() {
      _event = e;
      _visible = true;
    });
    _hide = Timer(_visibleFor, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(taggerSessionProvider.select((s) => s.client.remoteCount), (_, _) {
      final e = ref.read(taggerSessionProvider).client.lastRemote;
      if (e != null && e.kind != TagEventKind.clipTitle) _show(e);
    });
    final e = _event;
    if (e == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final labels = {...ref.watch(knownLabelsProvider), for (final t in ref.watch(tagsProvider)) t.id: t};
    final tag = e.tagName ?? labels[e.tagId]?.name ?? l10n.taggerUnknownTag;
    final text = e.kind == TagEventKind.tagRemove
        ? l10n.taggerRemoteUntag(e.authorName, tag)
        : l10n.taggerRemoteNotice(e.authorName, tag);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: AnimatedOpacity(
        key: const ValueKey('remote-tag-notice'),
        opacity: _visible ? 1 : 0,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: Align(
          alignment: Alignment.topCenter,
          child: Material(
            color: theme.colorScheme.inverseSurface.withValues(alpha: .92),
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                text,
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onInverseSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// endregion
