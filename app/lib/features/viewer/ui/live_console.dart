import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../app/ui_kit.dart';
import '../../../core/preferences.dart';
import '../../multitag/taggers_ui.dart';

/// How much of the screen the live picture takes on the tagging console.
enum LiveViewMode {
  /// Picture on top, save and tagging buttons right below, all in one screen.
  standard(Icons.crop_16_9_rounded, 'Estándar', 'Vídeo arriba, botonera abajo'),

  /// Picture shrunk to a thumbnail so the tagging pad gets the screen.
  compact(Icons.picture_in_picture_alt_rounded, 'Compacta', 'Vídeo reducido (PiP)'),

  /// No picture at all: saves battery and gives the whole screen to the buttons.
  tagOnly(Icons.touch_app_rounded, 'Etiquetado', 'Solo etiquetado: oculta el vídeo');

  const LiveViewMode(this.icon, this.label, this.hint);

  final IconData icon;
  final String label;
  final String hint;
}

/// The coach's last chosen view, kept between sessions.
class LiveViewModeNotifier extends Notifier<LiveViewMode> {
  static const storageKey = 'viewer.live.viewMode';

  @override
  LiveViewMode build() {
    try {
      final stored = ref.watch(sharedPreferencesProvider).getString(storageKey);
      return LiveViewMode.values.asNameMap()[stored] ?? LiveViewMode.standard;
    } catch (_) {
      // Tests and previews without preferences keep the default.
      return LiveViewMode.standard;
    }
  }

  void set(LiveViewMode mode) {
    state = mode;
    try {
      ref.read(sharedPreferencesProvider).setString(storageKey, mode.name);
    } catch (_) {
      // The choice still applies for this session.
    }
  }
}

final liveViewModeProvider = NotifierProvider<LiveViewModeNotifier, LiveViewMode>(LiveViewModeNotifier.new);

/// One-screen tagging console: a slim header with the view-mode switch and a clips shortcut, the
/// live picture sized by [LiveViewMode], and the save + quick-tag controls always in sight. Nothing
/// here scrolls vertically; the clip list opens on demand from the header.
class LiveConsole extends ConsumerWidget {
  const LiveConsole({
    super.key,
    required this.livePanel,
    required this.tagPanel,
    required this.controls,
    required this.clipCount,
    required this.onOpenClips,
    this.recentClipsBuilder,
  });

  /// Live list of the latest clips shown under the reduced picture in compact view
  /// (`horizontal` is a single row of cards; otherwise a vertical list).
  final Widget Function(bool horizontal)? recentClipsBuilder;

  /// The picture, without overlays.
  final Widget livePanel;

  /// The post-save tag panel; slides over the picture, or over the controls when the picture is
  /// small or hidden.
  final Widget tagPanel;

  /// Save buttons and the quick-tag pad (they size themselves to the room they get).
  final Widget controls;
  final int clipCount;
  final VoidCallback onOpenClips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(liveViewModeProvider);
    final notifier = ref.read(liveViewModeProvider.notifier);

    final header = _ConsoleHeader(
      mode: mode,
      onMode: notifier.set,
      clipCount: clipCount,
      onOpenClips: onOpenClips,
    );

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth > c.maxHeight && c.maxWidth >= 560;
      final showPicture = mode != LiveViewMode.tagOnly;

      Widget picture(double? width) => _Picture(
            key: const ValueKey('live-picture'),
            mode: mode,
            width: width,
            livePanel: livePanel,
            // The tag panel overlays the picture only when it is big enough to host it.
            tagPanel: mode == LiveViewMode.standard ? tagPanel : null,
            onExpand: () => notifier.set(LiveViewMode.standard),
          );

      // The panel needs room: in compact / tag-only it floats over the controls instead.
      Widget controlsArea() => Stack(children: [
            Positioned.fill(child: controls),
            if (mode != LiveViewMode.standard) Positioned(left: 0, top: 0, right: 0, child: tagPanel),
          ]);

      if (wide) {
        final panelWidth = !showPicture
            ? c.maxWidth
            : (mode == LiveViewMode.compact ? c.maxWidth * 0.62 : (c.maxWidth * 0.42).clamp(300.0, 420.0)).toDouble();
        final pictureWidth = c.maxWidth - panelWidth;
        return Column(children: [
          header,
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (showPicture)
                SizedBox(
                  width: pictureWidth,
                  child: mode == LiveViewMode.compact
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            picture(pictureWidth - 16),
                            const SizedBox(height: 10),
                            _CompactActions(onExpand: () => notifier.set(LiveViewMode.standard)),
                            if (recentClipsBuilder != null) ...[
                              const SizedBox(height: 10),
                              Expanded(child: recentClipsBuilder!(false)),
                            ],
                          ]),
                        )
                      : picture(null),
                ),
              Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: controlsArea()))),
            ]),
          ),
        ]);
      }

      final short = c.maxHeight < 620;
      // Standard keeps a 16:9 picture but never more than about a third of the screen.
      final standardHeight = (c.maxWidth * 9 / 16).clamp(0.0, c.maxHeight * (short ? 0.30 : 0.36)).toDouble();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header,
        if (mode == LiveViewMode.standard) SizedBox(height: standardHeight, child: picture(null)),
        if (mode == LiveViewMode.compact)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: Builder(builder: (_) {
              final thumb = (c.maxWidth * 0.44).clamp(120.0, 240.0).toDouble();
              // The thumbnail and the expand button side by side, the latest clips right below.
              return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  height: (thumb * 9 / 16) < 56 ? 56 : thumb * 9 / 16,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Align(alignment: Alignment.topLeft, child: picture(thumb)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _CompactActions(onExpand: () => notifier.set(LiveViewMode.standard)),
                    ),
                  ]),
                ),
                if (recentClipsBuilder != null) ...[
                  const SizedBox(height: 8),
                  recentClipsBuilder!(true),
                ],
              ]);
            }),
          ),
        Expanded(child: controlsArea()),
      ]);
    });
  }
}

/// The picture frame. In compact mode it is a rounded thumbnail that expands again when tapped.
class _Picture extends StatelessWidget {
  const _Picture({
    super.key,
    required this.mode,
    required this.width,
    required this.livePanel,
    required this.tagPanel,
    required this.onExpand,
  });

  final LiveViewMode mode;
  final double? width;
  final Widget livePanel;
  final Widget? tagPanel;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    if (mode == LiveViewMode.compact) {
      final scheme = Theme.of(context).colorScheme;
      return SizedBox(
        width: width,
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.primary.withValues(alpha: .7), width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.5),
              child: Stack(fit: StackFit.expand, children: [
                livePanel,
                Positioned.fill(
                  child: Tooltip(
                    message: 'Ampliar vídeo',
                    child: GestureDetector(
                      key: const ValueKey('live-picture-expand'),
                      behavior: HitTestBehavior.translucent,
                      onTap: onExpand,
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    }
    return Stack(fit: StackFit.expand, children: [
      livePanel,
      if (tagPanel != null)
        LayoutBuilder(
          builder: (context, c) => Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: c.maxWidth < 600 ? c.maxWidth : (c.maxWidth * 0.6).clamp(420.0, 640.0),
              // A small picture scrolls the panel instead of overflowing it.
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: c.maxHeight),
                child: SingleChildScrollView(child: tagPanel),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _ConsoleHeader extends StatelessWidget {
  const _ConsoleHeader({
    required this.mode,
    required this.onMode,
    required this.clipCount,
    required this.onOpenClips,
  });

  final LiveViewMode mode;
  final ValueChanged<LiveViewMode> onMode;
  final int clipCount;
  final VoidCallback onOpenClips;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = VincerePalette.of(context);
    return Container(
      key: const ValueKey('live-console-header'),
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: palette.heroColors),
        border: Border(bottom: BorderSide(color: palette.heroBorder.withValues(alpha: .6))),
      ),
      child: Row(children: [
        // Three-way switch: one tap changes the view, the active segment names itself.
        // Scales down on very narrow screens instead of overflowing.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.scrim.withValues(alpha: .4),
                borderRadius: BorderRadius.circular(kControlRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final m in LiveViewMode.values)
                    _ModeSegment(mode: m, selected: m == mode, onTap: () => onMode(m)),
                ]),
              ),
            ),
          ),
        ),
        const Spacer(),
        TaggersButton(color: palette.onHero),
        if (MediaQuery.sizeOf(context).width < 460)
          IconButton(
            key: const ValueKey('live-console-clips'),
            tooltip: 'Clips',
            onPressed: onOpenClips,
            color: palette.onHero,
            icon: Badge(
              isLabelVisible: clipCount > 0,
              label: Text('$clipCount'),
              backgroundColor: scheme.primary,
              textColor: scheme.onPrimary,
              child: const Icon(Icons.video_library_outlined),
            ),
          )
        else
        TextButton.icon(
          key: const ValueKey('live-console-clips'),
          onPressed: onOpenClips,
          style: TextButton.styleFrom(
            foregroundColor: palette.onHero,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          icon: Badge(
            isLabelVisible: clipCount > 0,
            label: Text('$clipCount'),
            backgroundColor: scheme.primary,
            textColor: scheme.onPrimary,
            child: const Icon(Icons.video_library_outlined),
          ),
          label: const Text('Clips', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({required this.mode, required this.selected, required this.onTap});

  final LiveViewMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : Colors.white70;
    return Semantics(
      button: true,
      selected: selected,
      label: '${mode.label}: ${mode.hint}',
      child: Tooltip(
        message: mode.hint,
        child: Material(
          key: ValueKey('live-mode-${mode.name}'),
          color: selected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(mode.icon, size: 21, color: fg),
                    if (selected) ...[
                      const SizedBox(width: 6),
                      Text(
                        mode.label,
                        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The "expand video" button next to (or under) the reduced picture. The clips shortcut lives in
/// the header, so the latest clips are listed below instead of a second button.
class _CompactActions extends StatelessWidget {
  const _CompactActions({required this.onExpand});

  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FilledButton.tonalIcon(
        key: const ValueKey('live-compact-expand'),
        onPressed: onExpand,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: const Icon(Icons.open_in_full_rounded),
        label: const Text('Ampliar vídeo'),
      ),
    );
  }
}
