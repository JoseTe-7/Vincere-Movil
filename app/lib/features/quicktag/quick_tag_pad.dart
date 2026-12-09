import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../library/data/clip_meta.dart';
import '../library/library_providers.dart';
import '../teams/team_catalog.dart';
import '../viewer/tags/tags.dart';
import '../viewer/ui/live_console.dart';
import 'quick_tag.dart';
import 'quick_tag_selection.dart';

/// Saves a clip of [seconds] and returns the id of its request, or null when nothing was saved.
typedef QuickTagSave = FutureOr<String?> Function(int seconds);

/// How many pads the console shows at once in each view: two side by side in the standard view, and
/// three or four when the picture is shrunk or hidden and the buttons get the screen.
int maxPadsFor(LiveViewMode mode) => switch (mode) {
      LiveViewMode.standard => 2,
      LiveViewMode.compact => 3,
      LiveViewMode.tagOnly => 4,
    };

/// The team whose players the console lists: the one picked on the console, else the team of the
/// active session, else the first team.
final quickTagRosterProvider = Provider.autoDispose<TeamRoster?>((ref) {
  final rosters = ref.watch(teamRostersProvider).value ?? const <TeamRoster>[];
  if (rosters.isEmpty) return null;
  final picked = ref.watch(quickTagSelectionProvider.select((s) => s.teamId));
  final sessionId = ref.watch(activeSessionProvider.select((s) => s?.id));
  final assignments = ref.watch(sessionTeamAssignmentsProvider).value ?? const <String, String>{};
  final wanted = picked ?? (sessionId == null ? null : assignments[sessionId]);
  return rosters.where((r) => r.id == wanted).firstOrNull ?? rosters.first;
});

/// Colour of a rating, kept readable on the current theme's surface.
Color ratingColor(BuildContext context, ClipRating rating) {
  final palette = VincerePalette.of(context);
  return switch (rating) {
    ClipRating.positive => palette.success,
    ClipRating.negative => palette.danger,
    ClipRating.favorite => palette.favorite,
  };
}

IconData ratingIcon(ClipRating rating) => switch (rating) {
      ClipRating.positive => Icons.thumb_up_alt_rounded,
      ClipRating.negative => Icons.thumb_down_alt_rounded,
      ClipRating.favorite => Icons.star_rounded,
    };

/// Configurable console of one-touch buttons for the live screens, in the style of LongoMatch:
///
///  * several button pads at once (two in the standard view, up to four in the others), each a
///    template the coach switched on;
///  * a row with the team's players: touch a player, then an action button, and the clip is saved
///    with the action's tag *and* that player;
///  * an optional Positive / Negative / Favourite rating for the next clip.
///
/// Each button saves a clip of its own length and tags it. The same actions run from the keyboard
/// (digits and letters, Space for the normal Save); with several pads showing, a key belongs to the
/// first pad that binds it.
class QuickTagPad extends ConsumerStatefulWidget {
  const QuickTagPad({
    super.key,
    required this.enabled,
    required this.onSave,
    this.onDefaultSave,
    this.grid = false,
    this.maxPads,
  });

  final bool enabled;
  final QuickTagSave onSave;

  /// The normal Save button's action, bound to the configured default key (Space).
  final VoidCallback? onDefaultSave;

  /// Fill the room given (one-screen console) instead of wrapping the buttons at their own size.
  final bool grid;

  /// Pads shown at most; null follows the console's view mode ([maxPadsFor]).
  final int? maxPads;

  @override
  ConsumerState<QuickTagPad> createState() => _QuickTagPadState();
}

class _QuickTagPadState extends ConsumerState<QuickTagPad> {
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

  int get _limit => widget.maxPads ?? maxPadsFor(ref.read(liveViewModeProvider));

  List<QuickTagPadData> _shown(QuickTagState config) => config.pads.take(_limit).toList();

  /// Shortcut → button, first pad first: a key pressed with two pads showing triggers one button.
  static Map<String, QuickTagButton> _claims(List<QuickTagPadData> pads) {
    final claims = <String, QuickTagButton>{};
    for (final pad in pads) {
      for (final b in pad.buttons) {
        final key = b.shortcut;
        if (key != null) claims.putIfAbsent(key, () => b);
      }
    }
    return claims;
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted || !widget.enabled) return false;
    final config = ref.read(quickTagProvider);
    if (!config.keyboardEnabled) return false;
    // Another screen on top (a dialog, the editor) or a text field in use keeps its keys.
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final focus = FocusManager.instance.primaryFocus;
    if (focus?.context?.widget is EditableText) return false;
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return false;
    }
    final shortcut = shortcutOfKey(character: event.character, keyLabel: event.logicalKey.keyLabel);
    if (shortcut == null) return false;
    if (shortcut == config.defaultKey && widget.onDefaultSave != null) {
      widget.onDefaultSave!();
      return true;
    }
    final button = _claims(_shown(config))[shortcut];
    if (button == null) return false;
    _trigger(button);
    return true;
  }

  /// The library tag a button gives: its own tag id, or (for a pad made before the labels existed
  /// in this library) the tag with the same name.
  String? _tagFor(QuickTagButton button) {
    final tags = ref.read(tagsProvider);
    if (button.tagId != null && tags.any((t) => t.id == button.tagId)) return button.tagId;
    final l10n = AppLocalizations.of(context);
    final wanted = button.label.trim().toLowerCase();
    return tags.where((t) => t.label(l10n).trim().toLowerCase() == wanted).firstOrNull?.id;
  }

  Future<void> _trigger(QuickTagButton button) async {
    if (!widget.enabled) return;
    final requestId = await widget.onSave(button.seconds);
    if (requestId == null || !mounted) return;
    // The player and the rating lined up on the console go to this clip (and, unless the player is
    // pinned, are cleared for the next one).
    applyQuickTagSelection(ref, requestId);
    final tagId = _tagFor(button);
    if (tagId != null) {
      ref.read(clipTagsProvider.notifier).setMany(requestId, [tagId]);
      // The button already tagged the clip: the post-save bar is not needed.
      ref.read(postSaveTagBarProvider.notifier).dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(quickTagProvider);
    final mode = ref.watch(liveViewModeProvider);
    final limit = widget.maxPads ?? maxPadsFor(mode);
    final shown = config.pads.take(limit).toList();
    final claims = _claims(shown);
    final theme = Theme.of(context);
    final hidden = config.pads.length - shown.length;
    return Padding(
      key: const Key('quicktag-pad'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(
              hidden > 0 ? AppLocalizations.of(context).l10nFixQuickTagTitleHidden(hidden) : AppLocalizations.of(context).l10nFixQuickTagTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge,
            ),
          ),
          if (config.ratingEnabled) const _RatingSelector(),
          IconButton(
            key: const Key('quicktag-pads'),
            tooltip: AppLocalizations.of(context).l10nFixQuickTagVisiblePads,
            icon: const Icon(Icons.dashboard_customize_outlined),
            onPressed: () => showQuickTagPadPicker(context, limit: limit),
          ),
          IconButton(
            key: const Key('quicktag-edit'),
            tooltip: AppLocalizations.of(context).l10nFixQuickTagConfigure,
            icon: const Icon(Icons.tune),
            onPressed: () => showQuickTagEditor(context),
          ),
        ]),
        if (config.playersEnabled) const _PlayerStrip(),
        if (shown.every((p) => p.buttons.isEmpty))
          Text(AppLocalizations.of(context).l10nFixQuickTagNoButtons, style: theme.textTheme.bodySmall)
        else if (widget.grid)
          Expanded(
            child: _PadBlocks(
              pads: shown,
              claims: claims,
              showKeys: config.keyboardEnabled,
              enabled: widget.enabled,
              onTrigger: _trigger,
            ),
          )
        else
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final pad in shown) ...[
              if (shown.length > 1) _PadTitle(pad.name),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final b in pad.buttons)
                  _PadButton(
                    key: Key('quicktag-${b.id}'),
                    button: b,
                    shortcut: claims[b.shortcut] == b ? b.shortcut : null,
                    showKey: config.keyboardEnabled,
                    onPressed: widget.enabled ? () => _trigger(b) : null,
                  ),
              ]),
              const SizedBox(height: 6),
            ],
          ]),
      ]),
    );
  }
}

class _PadTitle extends StatelessWidget {
  const _PadTitle(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        name.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          letterSpacing: .8,
        ),
      ),
    );
  }
}

String _ratingName(AppLocalizations l10n, ClipRating rating) => switch (rating) {
      ClipRating.positive => l10n.libraryRatingPositive,
      ClipRating.negative => l10n.libraryRatingNegative,
      ClipRating.favorite => l10n.libraryRatingFavorite,
    };

/// The three-state rating of the next clip, as icon toggles that fit in the console header.
class _RatingSelector extends ConsumerWidget {
  const _RatingSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(quickTagSelectionProvider.select((s) => s.rating));
    final scheme = Theme.of(context).colorScheme;
    return Row(key: const Key('quicktag-rating'), mainAxisSize: MainAxisSize.min, children: [
      for (final rating in ClipRating.values)
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Semantics(
            button: true,
            selected: selected == rating,
            label: l10n.l10nFixQuickTagRatingSemantics(_ratingName(l10n, rating)),
            child: Tooltip(
              message: _ratingName(l10n, rating),
              child: Material(
                key: Key('quicktag-rating-${rating.name}'),
                color: selected == rating
                    ? ratingColor(context, rating).withValues(alpha: .22)
                    : scheme.surfaceContainerHighest,
                shape: CircleBorder(
                  side: BorderSide(
                    color: selected == rating ? ratingColor(context, rating) : scheme.outlineVariant,
                    width: selected == rating ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => ref.read(quickTagSelectionProvider.notifier).toggleRating(rating),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(ratingIcon(rating), size: 19, color: ratingColor(context, rating)),
                  ),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// Row of the team's players (dorsal + name) to line up a player before touching an action.
/// A tap selects for one clip; a long press (or the lock) keeps the player for the next ones.
class _PlayerStrip extends ConsumerWidget {
  const _PlayerStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roster = ref.watch(quickTagRosterProvider);
    if (roster == null || roster.players.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final rosters = ref.watch(teamRostersProvider).value ?? const <TeamRoster>[];
    final selection = ref.watch(quickTagSelectionProvider);
    final notifier = ref.read(quickTagSelectionProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      key: const Key('quicktag-players'),
      height: 46,
      child: Row(children: [
        if (rosters.length > 1)
          IconButton(
            key: const Key('quicktag-team'),
            tooltip: l10n.l10nFixQuickTagTeamTooltip(roster.name),
            icon: const Icon(Icons.groups_2_outlined, size: 20),
            padding: EdgeInsets.zero,
            onPressed: () async {
              final r = await showAppPicker<String>(
                context,
                title: l10n.libraryTeam,
                selected: roster.id,
                items: [for (final team in rosters) PickerItem(value: team.id, label: team.name)],
              );
              if (r?.value != null) notifier.setTeam(r!.value!);
            },
          ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: roster.players.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final player = roster.players[i];
              final chosen = selection.playerId == player.id;
              return Semantics(
                button: true,
                selected: chosen,
                label: l10n.l10nFixQuickTagPlayerSemantics(player.number, player.name),
                child: Tooltip(
                  message: [player.name, if (player.position != null) player.position!].join(' · '),
                  child: Material(
                    key: Key('quicktag-player-${player.id}'),
                    color: chosen ? scheme.primary : scheme.surfaceContainerHighest,
                    shape: StadiumBorder(side: BorderSide(color: chosen ? scheme.primary : scheme.outlineVariant)),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => notifier.togglePlayer(player.id),
                      onLongPress: () {
                        HapticFeedback.selectionClick();
                        notifier.pinPlayer(player.id);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(
                              '${player.number}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: chosen ? scheme.onPrimary : scheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              player.name.split(' ').first,
                              style: TextStyle(
                                fontSize: 13,
                                color: chosen ? scheme.onPrimary : scheme.onSurfaceVariant,
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        IconButton(
          key: const Key('quicktag-player-pin'),
          tooltip: selection.pinned ? l10n.l10nFixQuickTagPinned : l10n.l10nFixQuickTagPin,
          isSelected: selection.pinned,
          icon: const Icon(Icons.lock_open_rounded, size: 20),
          selectedIcon: Icon(Icons.lock_rounded, size: 20, color: scheme.primary),
          onPressed: selection.playerId == null ? null : () => notifier.setPinned(!selection.pinned),
        ),
      ]),
    );
  }
}

/// Lays the active pads out so all of them are on screen without scrolling: one pad takes the
/// whole area, two sit in columns, three or four make a two-by-two block layout.
class _PadBlocks extends StatelessWidget {
  const _PadBlocks({
    required this.pads,
    required this.claims,
    required this.showKeys,
    required this.enabled,
    required this.onTrigger,
  });

  final List<QuickTagPadData> pads;
  final Map<String, QuickTagButton> claims;
  final bool showKeys;
  final bool enabled;
  final void Function(QuickTagButton) onTrigger;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        const gap = 8.0;
        final columns = pads.length == 1 ? 1 : (c.maxWidth >= 340 ? 2 : 1);
        final rows = <List<QuickTagPadData>>[
          for (var i = 0; i < pads.length; i += columns) pads.sublist(i, (i + columns).clamp(0, pads.length)),
        ];
        Widget block(QuickTagPadData pad) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (pads.length > 1) _PadTitle(pad.name),
              Expanded(
                child: _PadGrid(
                  buttons: pad.buttons,
                  claims: claims,
                  showKey: showKeys,
                  enabled: enabled,
                  onTrigger: onTrigger,
                ),
              ),
            ]);
        return Column(children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const SizedBox(height: gap),
            Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (j, pad) in row.indexed) ...[
                  if (j > 0) const SizedBox(width: gap),
                  Expanded(key: Key('quicktag-block-${pad.id}'), child: block(pad)),
                ],
              ]),
            ),
          ],
        ]);
      });
}

/// Even grid that picks its column count from the width and its row height from the room left, so
/// every button stays on screen. It only scrolls when even the smallest buttons do not fit.
class _PadGrid extends StatelessWidget {
  const _PadGrid({
    required this.buttons,
    required this.claims,
    required this.showKey,
    required this.enabled,
    required this.onTrigger,
  });

  final List<QuickTagButton> buttons;
  final Map<String, QuickTagButton> claims;
  final bool showKey;
  final bool enabled;
  final void Function(QuickTagButton) onTrigger;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        if (buttons.isEmpty) return const SizedBox.shrink();
        const gap = 8.0;
        final columns = (c.maxWidth / 112).floor().clamp(1, 5);
        final rows = (buttons.length / columns).ceil();
        final fitted = (c.maxHeight - gap * (rows - 1)) / rows;
        final rowHeight = fitted.clamp(40.0, 96.0).toDouble();
        return GridView.builder(
          key: const Key('quicktag-grid'),
          padding: EdgeInsets.zero,
          itemCount: buttons.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: rowHeight,
          ),
          itemBuilder: (context, i) => _PadButton(
            key: Key('quicktag-${buttons[i].id}'),
            button: buttons[i],
            shortcut: claims[buttons[i].shortcut] == buttons[i] ? buttons[i].shortcut : null,
            showKey: showKey,
            fill: true,
            onPressed: enabled ? () => onTrigger(buttons[i]) : null,
          ),
        );
      });
}

class _PadButton extends StatelessWidget {
  const _PadButton({
    super.key,
    required this.button,
    required this.shortcut,
    required this.showKey,
    required this.onPressed,
    this.fill = false,
  });

  final QuickTagButton button;

  /// The key this button answers to (null when another pad's button owns it, or it has none).
  final String? shortcut;
  final bool showKey;
  final VoidCallback? onPressed;

  /// Stretch to the cell it is given (grid) instead of using the fixed minimum size.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final color = Color(button.color);
    final fg = ThemeData.estimateBrightnessForColor(color) == Brightness.dark ? Colors.white : Colors.black87;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: fg,
        disabledBackgroundColor: color.withValues(alpha: .25),
        minimumSize: fill ? Size.zero : const Size(96, 52),
        padding: EdgeInsets.symmetric(horizontal: fill ? 8 : 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onPressed,
      child: _label(fg),
    );
  }

  Widget _label(Color fg) {
    final key = shortcut;
    final row = Row(mainAxisSize: MainAxisSize.min, children: [
      Text('${button.label} ${button.seconds}s', style: const TextStyle(fontWeight: FontWeight.w600)),
      if (showKey && key != null) ...[
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            border: Border.all(color: fg.withValues(alpha: .7)),
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          ),
          child: Text(key == spaceShortcut ? '␣' : key.toUpperCase(), style: const TextStyle(fontSize: 11)),
        ),
      ],
    ]);
    return fill ? FittedBox(fit: BoxFit.scaleDown, child: row) : row;
  }
}

/// Sheet to switch pads on and off. [limit] is how many the current view can show; the rest stay
/// switched on but wait for a roomier view.
Future<void> showQuickTagPadPicker(BuildContext context, {required int limit}) => showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _PadPicker(limit: limit),
    );

class _PadPicker extends ConsumerWidget {
  const _PadPicker({required this.limit});

  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(quickTagProvider);
    final notifier = ref.read(quickTagProvider.notifier);
    final theme = Theme.of(context);
    final active = config.activePads;
    final l10n = AppLocalizations.of(context);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Text(l10n.l10nFixQuickTagVisiblePads, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(
          l10n.l10nFixQuickTagVisibleHint(limit),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        for (final pad in config.allPads)
          CheckboxListTile(
            key: Key('quicktag-pad-toggle-${pad.id}'),
            contentPadding: EdgeInsets.zero,
            value: active.contains(pad.id),
            title: Text(pad.name),
            subtitle: Text(
              [
                if (pad.category != null) pad.category!.label,
                l10n.l10nFixQuickTagButtonCount(pad.buttons.length),
                if (active.contains(pad.id) && active.indexOf(pad.id) >= limit) l10n.l10nFixQuickTagHiddenInView,
              ].join(' · '),
            ),
            onChanged: (_) {
              if (!notifier.togglePad(pad.id)) {
                final message = active.contains(pad.id)
                    ? l10n.l10nFixQuickTagMinOne
                    : l10n.l10nFixQuickTagMaxActive(maxActivePads);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
              }
            },
          ),
      ],
    );
  }
}

/// Editor of the pad: buttons (name, colour, length, tag, key), templates and keyboard options.
Future<void> showQuickTagEditor(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (_) => const _QuickTagEditor(),
    );

class _QuickTagEditor extends ConsumerWidget {
  const _QuickTagEditor();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(quickTagProvider);
    final notifier = ref.read(quickTagProvider.notifier);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      minChildSize: .4,
      maxChildSize: 1,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(l10n.l10nFixQuickTagEditorTitle,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(l10n.l10nFixQuickTagEditorHint,
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          const _TemplatesSection(),
          const Divider(height: 28),
          for (final b in config.buttons) _ButtonEditor(key: ValueKey('quicktag-edit-${b.id}'), button: b),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const Key('quicktag-add'),
              onPressed: notifier.create,
              icon: const Icon(Icons.add),
              label: Text(l10n.l10nFixQuickTagAddButton),
            ),
          ),
          const Divider(height: 28),
          SwitchListTile(
            key: const Key('quicktag-rating-enabled'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.l10nFixQuickTagRating),
            subtitle: Text(l10n.l10nFixQuickTagRatingHint),
            value: config.ratingEnabled,
            onChanged: notifier.setRatingEnabled,
          ),
          SwitchListTile(
            key: const Key('quicktag-players-enabled'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.l10nFixQuickTagPlayers),
            subtitle: Text(l10n.l10nFixQuickTagPlayersHint),
            value: config.playersEnabled,
            onChanged: notifier.setPlayersEnabled,
          ),
          SwitchListTile(
            key: const Key('quicktag-keyboard'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.l10nFixQuickTagKeyboard),
            subtitle: Text(l10n.l10nFixQuickTagKeyboardHint),
            value: config.keyboardEnabled,
            onChanged: notifier.setKeyboardEnabled,
          ),
          Row(children: [
            Expanded(child: Text(l10n.l10nFixQuickTagDefaultKeyLabel)),
            SizedBox(
              width: 140,
              child: PickerField<String>(
                key: const Key('quicktag-default-key'),
                label: l10n.l10nFixQuickTagKey,
                selected: config.defaultKey,
                noneLabel: l10n.l10nFixNone,
                searchable: true,
                items: [
                  PickerItem(value: spaceShortcut, label: l10n.l10nFixQuickTagSpace),
                  for (final k in quickTagShortcutKeys) PickerItem(value: k, label: k.toUpperCase()),
                ],
                onChanged: notifier.setDefaultKey,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _ButtonEditor extends ConsumerStatefulWidget {
  const _ButtonEditor({super.key, required this.button});

  final QuickTagButton button;

  @override
  ConsumerState<_ButtonEditor> createState() => _ButtonEditorState();
}

class _ButtonEditorState extends ConsumerState<_ButtonEditor> {
  late final _name = TextEditingController(text: widget.button.label);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.button;
    final notifier = ref.read(quickTagProvider.notifier);
    final tags = ref.watch(tagsProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final taken = {
      for (final other in ref.watch(quickTagProvider).buttons)
        if (other.id != b.id && other.shortcut != null) other.shortcut!,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: TextField(
                controller: _name,
                decoration: InputDecoration(labelText: l10n.viewerTagName, isDense: true, border: const OutlineInputBorder()),
                onChanged: (v) => notifier.update(b.copyWith(label: v.trim().isEmpty ? b.label : v.trim())),
              ),
            ),
            IconButton(
              tooltip: l10n.l10nFixDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => notifier.remove(b.id),
            ),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 0, runSpacing: 0, children: [
            for (final c in tagPalette)
              Semantics(
                button: true,
                selected: b.color == c,
                label: l10n.l10nFixQuickTagPadColor,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => notifier.update(b.copyWith(color: c)),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: b.color == c ? theme.colorScheme.onSurface : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          Row(children: [
            Text(l10n.l10nFixQuickTagDuration(b.seconds)),
            Expanded(
              child: Slider(
                min: quickTagMinSeconds.toDouble(),
                max: quickTagMaxSeconds.toDouble(),
                divisions: quickTagMaxSeconds - quickTagMinSeconds,
                value: b.seconds.toDouble(),
                onChanged: (v) => notifier.update(b.copyWith(seconds: v.round())),
              ),
            ),
          ]),
          Row(children: [
            Expanded(
              child: PickerField<String>(
                key: const Key('quicktag-button-tag'),
                label: l10n.l10nFixQuickTagTag,
                selected: tags.any((t) => t.id == b.tagId) ? b.tagId : null,
                noneLabel: l10n.l10nFixQuickTagNoTag,
                searchable: true,
                items: [for (final t in tags) PickerItem(value: t.id, label: t.label(l10n))],
                onChanged: (v) => notifier.update(v == null ? b.copyWith(clearTag: true) : b.copyWith(tagId: v)),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 120,
              child: PickerField<String>(
                key: const Key('quicktag-button-key'),
                label: l10n.l10nFixQuickTagKey,
                selected: b.shortcut,
                noneLabel: '—',
                searchable: true,
                items: [
                  for (final k in quickTagShortcutKeys)
                    if (!taken.contains(k) || k == b.shortcut) PickerItem(value: k, label: k.toUpperCase()),
                ],
                onChanged: (v) => notifier.update(v == null ? b.copyWith(clearShortcut: true) : b.copyWith(shortcut: v)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _TemplatesSection extends ConsumerWidget {
  const _TemplatesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(quickTagProvider);
    final notifier = ref.read(quickTagProvider.notifier);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    Widget chip(QuickTagTemplate t, {bool custom = false}) => InputChip(
          key: Key('quicktag-template-${t.id}'),
          avatar: const Icon(Icons.dashboard_customize_outlined, size: 18),
          label: Text(t.name),
          onPressed: () => notifier.load(t),
          onDeleted: custom ? () => notifier.deleteTemplate(t.id) : null,
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l10n.l10nFixQuickTagTemplates, style: theme.textTheme.titleSmall),
      const SizedBox(height: 4),
      Text(
        l10n.l10nFixQuickTagTemplatesHint,
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 8),
      for (final category in QuickTagCategory.values) ...[
        Text(category.label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final t in builtInQuickTagTemplates.where((t) => t.category == category)) chip(t),
          for (final t in config.templates.where((t) => t.category == category)) chip(t, custom: true),
        ]),
        const SizedBox(height: 6),
      ],
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const Key('quicktag-save-template'),
          icon: const Icon(Icons.save_outlined),
          label: Text(l10n.l10nFixQuickTagSaveAsTemplate),
          onPressed: () => _askTemplate(context, notifier),
        ),
      ),
    ]);
  }

  Future<void> _askTemplate(BuildContext context, QuickTagNotifier notifier) async {
    final l10n = AppLocalizations.of(context);
    final name = TextEditingController();
    var category = QuickTagCategory.attack;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.l10nFixQuickTagSaveTemplate),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              key: const Key('quicktag-template-name'),
              controller: name,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.viewerTagName),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final c in QuickTagCategory.values)
                ChoiceChip(label: Text(c.label), selected: c == category, onSelected: (_) => setState(() => category = c)),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.viewerTagCancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.libraryDialogSave)),
          ],
        ),
      ),
    );
    if (ok == true) notifier.saveTemplate(name.text, category);
    name.dispose();
  }
}
