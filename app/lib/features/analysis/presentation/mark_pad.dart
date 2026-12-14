import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/ui_kit.dart';
import '../../../core/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../library/data/clip_meta.dart';
import '../../quicktag/quick_tag.dart';
import '../../teams/team_catalog.dart';
import '../../viewer/tags/tags.dart';
import '../analysis_providers.dart';
import 'mark_labels.dart';
import 'mark_margins.dart';

export '../domain/mark_draft.dart';

/// Key of the plain "Mark" button.
const _markKey = 'm';

/// Which tag folder or quick-tag template fills the pad (`set:<id>` or `pad:<id>`).
class _MarkSource extends Notifier<String?> {
  static const storageKey = 'analysis.pad.source';

  @override
  String? build() => ref.watch(sharedPreferencesProvider).getString(storageKey);

  void select(String id) {
    state = id;
    ref.read(sharedPreferencesProvider).setString(storageKey, id);
  }
}

final _markSourceProvider = NotifierProvider<_MarkSource, String?>(_MarkSource.new);

class _PadEntry {
  const _PadEntry({required this.id, required this.label, this.color, this.shortcut, required this.draft});

  final String id;
  final String label;
  final Color? color;
  final String? shortcut;

  /// Tags, title and margins of the button; players and rating are added on tap.
  final MarkDraft draft;
}

/// Buttons to mark moments (tag folders, quick-tag templates, players, rating). One tap reports one
/// [MarkDraft]; no dialogs. Lays out at its own height, so it fits inside a scroll view.
class MarkPad extends ConsumerStatefulWidget {
  const MarkPad({super.key, required this.enabled, required this.onMark, this.teamId});

  final bool enabled;
  final ValueChanged<MarkDraft> onMark;

  /// Team whose roster is offered.
  final String? teamId;

  @override
  ConsumerState<MarkPad> createState() => _MarkPadState();
}

class _MarkPadState extends ConsumerState<MarkPad> {
  /// Lined up for the next mark, in the order picked (the first one is the player of the clip).
  final _players = <String>[];
  ClipRating? _rating;

  /// Shortcut to button, of what is on screen.
  Map<String, _PadEntry> _claims = const {};

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  @override
  void didUpdateWidget(MarkPad old) {
    super.didUpdateWidget(old);
    if (old.teamId != widget.teamId) _players.clear();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted || !widget.enabled) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    if (FocusManager.instance.primaryFocus?.context?.widget is EditableText) return false;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isMetaPressed || keyboard.isAltPressed) return false;
    final key = shortcutOfKey(character: event.character, keyLabel: event.logicalKey.keyLabel);
    final entry = key == null ? null : _claims[key];
    if (entry == null) return false;
    _mark(entry.draft);
    return true;
  }

  void _mark(MarkDraft draft) {
    if (!widget.enabled) return;
    HapticFeedback.mediumImpact();
    final margins = ref.read(markMarginsProvider);
    final result = MarkDraft(
      tagIds: draft.tagIds,
      title: draft.title,
      playerIds: [..._players],
      rating: _rating?.name,
      preMs: draft.preMs ?? margins.preMs,
      postMs: draft.postMs ?? margins.postMs,
    );
    setState(() {
      _players.clear();
      _rating = null;
    });
    widget.onMark(result);
  }

  List<_PadEntry> _folderEntries(MarkTagSet set, AppLocalizations l10n) => [
        for (final (i, tag) in set.tags.indexed)
          _PadEntry(
            id: tag.id,
            label: tag.label(l10n),
            color: tag.colour,
            shortcut: i < 9 ? '${i + 1}' : null,
            draft: MarkDraft(tagIds: [tag.id]),
          ),
      ];

  /// A template button gives its library tag (by id, else by name); its length is the margin before.
  List<_PadEntry> _templateEntries(QuickTagPadData pad, List<MarkTagSet> sets, AppLocalizations l10n) {
    final tags = [for (final s in sets) ...s.tags];
    return [
      for (final b in pad.buttons)
        () {
          final wanted = b.label.trim().toLowerCase();
          bool sameName(ViewerTag t) => t.label(l10n).trim().toLowerCase() == wanted;
          final tag = tags.where((t) => t.id == b.tagId).firstOrNull ?? tags.where(sameName).firstOrNull;
          return _PadEntry(
            id: b.id,
            label: b.label,
            color: Color(b.color),
            shortcut: b.shortcut,
            draft: MarkDraft(
              tagIds: [?tag?.id],
              title: tag != null && sameName(tag) ? null : b.label,
              preMs: b.seconds * 1000,
              postMs: kLiveDefaultPostMs,
            ),
          );
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final sets = ref.watch(markTagSetsProvider(l10n)).value ?? const <MarkTagSet>[];
    final pads = [for (final p in ref.watch(quickTagProvider).allPads) if (p.buttons.isNotEmpty) p];
    final sources = <String, String>{
      for (final s in sets) 'set:${s.id}': s.name,
      for (final p in pads) 'pad:${p.id}': p.name,
    };
    final picked = ref.watch(_markSourceProvider);
    final source = sources.containsKey(picked) ? picked! : sources.keys.firstOrNull;
    final entries = source == null
        ? const <_PadEntry>[]
        : source.startsWith('set:')
            ? _folderEntries(sets.firstWhere((s) => 'set:${s.id}' == source), l10n)
            : _templateEntries(pads.firstWhere((p) => 'pad:${p.id}' == source), sets, l10n);
    final plain = _PadEntry(id: 'mark', label: l10n.livetagPadMark, shortcut: _markKey, draft: const MarkDraft());
    _claims = {
      _markKey: plain,
      for (final e in entries.reversed)
        if (e.shortcut != null) e.shortcut!: e,
    };

    final rosters = ref.watch(teamRostersProvider).value ?? const <TeamRoster>[];
    final roster = rosters.where((r) => r.id == widget.teamId).firstOrNull;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          if (sources.isNotEmpty)
            TextButton.icon(
              key: const Key('markpad-source'),
              icon: const Icon(Icons.unfold_more_rounded, size: 20),
              label: Text(sources[source]!, maxLines: 1, overflow: TextOverflow.ellipsis),
              onPressed: () async {
                final result = await showAppPicker<String>(
                  context,
                  title: l10n.livetagPadTags,
                  selected: source,
                  items: [
                    for (final e in sources.entries)
                      PickerItem(
                        value: e.key,
                        label: e.value,
                        subtitle: e.key.startsWith('set:') ? l10n.livetagPadTagSet : l10n.livetagPadTemplate,
                      ),
                  ],
                );
                if (result?.value != null && mounted) {
                  ref.read(_markSourceProvider.notifier).select(result!.value!);
                }
              },
            ),
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (final rating in ClipRating.values)
              IconButton(
                key: Key('markpad-rating-${rating.name}'),
                tooltip: ratingName(l10n, rating),
                isSelected: _rating == rating,
                onPressed: () => setState(() => _rating = _rating == rating ? null : rating),
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: _rating == rating
                      ? markRatingColor(context, rating).withValues(alpha: .24)
                      : Colors.transparent,
                ),
                icon: Icon(markRatingIcon(rating), color: markRatingColor(context, rating)),
              ),
            IconButton(
              key: const Key('markpad-margins'),
              tooltip: l10n.livetagPadMargins,
              icon: const Icon(Icons.tune),
              onPressed: () => showAppSheet<void>(context, builder: (_) => const _MarginsSheet()),
            ),
          ]),
        ],
      ),
      if (widget.teamId == null)
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(l10n.livetagPadNoTeam, style: muted))
      else if (roster != null && roster.players.isEmpty)
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(l10n.livetagPadNoPlayers, style: muted))
      else if (roster != null)
        SingleChildScrollView(
          key: const Key('markpad-players'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            for (final player in roster.players)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _player(theme, player),
              ),
            if (_players.isNotEmpty)
              IconButton(
                tooltip: l10n.livetagPadClearPlayers,
                icon: const Icon(Icons.close),
                onPressed: () => setState(_players.clear),
              ),
          ]),
        ),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, constraints) {
        const gap = 8.0;
        final scale = (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(1.0, 1.5);
        final columns = (constraints.maxWidth / (130 * scale)).floor().clamp(2, 5);
        final width = ((constraints.maxWidth - gap * (columns - 1)) / columns).floorToDouble();
        Widget button(_PadEntry e, double w) => SizedBox(
              width: w,
              child: _Press(
                key: Key('markpad-${e.id}'),
                semanticsLabel: e.label,
                color: Color.alphaBlend(
                    (e.color ?? scheme.primary).withValues(alpha: .22), scheme.surfaceContainerHigh),
                onTap: widget.enabled ? () => _mark(e.draft) : null,
                child: _ButtonFace(entry: e, showKey: kIsWeb),
              ),
            );
        return Opacity(
          opacity: widget.enabled ? 1 : .45,
          child: Wrap(spacing: gap, runSpacing: gap, children: [
            button(plain, constraints.maxWidth),
            for (final e in entries) button(e, width),
          ]),
        );
      }),
      if (kIsWeb)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(l10n.livetagPadShortcutsHint, style: muted),
        ),
    ]);
  }

  Widget _player(ThemeData theme, TeamPlayerSummary player) {
    final scheme = theme.colorScheme;
    final chosen = _players.contains(player.id);
    return _Press(
      key: Key('markpad-player-${player.id}'),
      semanticsLabel: '${player.number} ${player.name}',
      selected: chosen,
      color: chosen ? scheme.primary : scheme.surfaceContainerHigh,
      onTap: () => setState(() => chosen ? _players.remove(player.id) : _players.add(player.id)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${player.number}',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700, color: chosen ? scheme.onPrimary : scheme.onSurface)),
            Text(player.name.split(' ').first,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: chosen ? scheme.onPrimary : scheme.onSurfaceVariant)),
          ]),
        ),
      ),
    );
  }
}

class _ButtonFace extends StatelessWidget {
  const _ButtonFace({required this.entry, required this.showKey});

  final _PadEntry entry;
  final bool showKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (entry.color != null) ...[
            Container(width: 10, height: 10, decoration: BoxDecoration(color: entry.color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              entry.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (showKey && entry.shortcut != null) ...[
            const SizedBox(width: 6),
            Text(entry.shortcut!.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ]),
      ),
    );
  }
}

/// Borderless pressable surface that shrinks a little while held.
class _Press extends StatefulWidget {
  const _Press({
    super.key,
    required this.color,
    required this.onTap,
    required this.child,
    required this.semanticsLabel,
    this.selected,
  });

  final Color color;
  final VoidCallback? onTap;
  final Widget child;
  final String semanticsLabel;
  final bool? selected;

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: widget.onTap != null,
        selected: widget.selected,
        label: widget.semanticsLabel,
        excludeSemantics: true,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? .95 : 1,
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Material(
            color: widget.color,
            borderRadius: BorderRadius.circular(kGroupRadius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              // Keys mark through their shortcut; a focused button would mark twice.
              canRequestFocus: false,
              onHighlightChanged: (v) => setState(() => _down = v),
              child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
            ),
          ),
        ),
      );
}

class _MarginsSheet extends ConsumerWidget {
  const _MarginsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final margins = ref.watch(markMarginsProvider);
    final notifier = ref.read(markMarginsProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(l10n.livetagPadMargins, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(l10n.livetagPadMarginsHint,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 12),
        MarginStepper(label: l10n.livetagPadBefore, ms: margins.preMs, onChanged: (v) => notifier.set(preMs: v)),
        MarginStepper(label: l10n.livetagPadAfter, ms: margins.postMs, onChanged: (v) => notifier.set(postMs: v)),
      ]),
    );
  }
}
