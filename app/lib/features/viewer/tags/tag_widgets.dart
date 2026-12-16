import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../library/data/clip_meta.dart';
import '../../quicktag/quick_tag_pad.dart' show ratingColor, ratingIcon;
import 'tag_editor_page.dart';
import 'tags.dart';

/// One tag as a tappable button with its colour.
class TagButton extends StatelessWidget {
  const TagButton({super.key, required this.tag, required this.onPressed, this.selected = false, this.large = false});

  final ViewerTag tag;
  final VoidCallback onPressed;
  final bool selected;

  /// Bigger target and text, for the post-save panel.
  final bool large;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        key: ValueKey('tag-${tag.id}'),
        style: OutlinedButton.styleFrom(
          minimumSize: large ? const Size(112, 56) : const Size(72, 48),
          padding: large ? const EdgeInsets.symmetric(horizontal: 20) : null,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide.none,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          backgroundColor: tag.colour.withValues(alpha: selected ? 0.32 : 0.14),
        ),
        onPressed: onPressed,
        icon: Icon(selected ? Icons.check_circle : Icons.circle, size: large ? 18 : 14, color: tag.colour),
        label: Text(
          tag.label(AppLocalizations.of(context)),
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: large ? 18 : null),
        ),
      );
}

/// Sheet to assign one or more tags to a clip. Changes are staged locally and only committed
/// when the user taps Save; dismissing the sheet or tapping Cancel never changes persisted tags.
Future<bool> showClipTagPicker(BuildContext context, String requestId, {ClipLabelChoices? choices}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final selected = <String>{
    ...(container.read(clipTagsProvider)[requestId] ?? const <String>[]),
  };
  final saved = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => Consumer(
        builder: (sheetContext, ref, _) {
          final l10n = AppLocalizations.of(sheetContext);
          final tags = choices?.tags ?? ref.watch(tagsProvider);
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(sheetContext).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Etiquetas de la acción', style: Theme.of(sheetContext).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in (tags ?? const <ViewerTag>[]))
                        FilterChip(
                          key: ValueKey('clip-tag-select-${tag.id}'),
                          selected: selected.contains(tag.id),
                          avatar: Icon(Icons.circle, size: 18, color: tag.colour),
                          label: Text(tag.label(l10n)),
                          onSelected: (value) => setSheetState(() {
                            if (value) {
                              selected.add(tag.id);
                            } else {
                              selected.remove(tag.id);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    TextButton(
                      onPressed: () => setSheetState(selected.clear),
                      child: const Text('Quitar todas'),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      child: Text(l10n.viewerTagCancel),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      child: const Text('Guardar'),
                    ),
                  ]),
                  if (choices == null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () {
                          final navigator = Navigator.of(sheetContext);
                          navigator.pop(false);
                          navigator.push(TagEditorPage.route());
                        },
                        icon: const Icon(Icons.edit),
                        label: Text(l10n.viewerTagsEdit),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
  if (saved == true) {
    container.read(clipTagsProvider.notifier).setMany(requestId, selected.toList());
    return true;
  }
  return false;
}

/// After a save, a panel slides in from the left over the live view for [PostSaveTagBarNotifier.visibleFor]
/// with large buttons for the clip's tag (UX §3.2). The buttons wrap freely over the whole panel,
/// so long tag sets need no sideways scrolling; Save and the quick chips stay free for the next
/// play. Picking a tag (or the close button) hides it.
class PostSaveTagPanel extends ConsumerWidget {
  const PostSaveTagPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestId = ref.watch(postSaveTagBarProvider);
    final tags = ref.watch(tagsProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween(begin: const Offset(-1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
        child: child,
      ),
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      child: requestId != null && tags.isNotEmpty
          ? _Panel(key: ValueKey(requestId), tags: tags, requestId: requestId)
          : null,
    );
  }
}

class _Panel extends ConsumerStatefulWidget {
  const _Panel({super.key, required this.tags, required this.requestId});

  final List<ViewerTag> tags;
  final String requestId;

  @override
  ConsumerState<_Panel> createState() => _PanelState();
}

class _PanelState extends ConsumerState<_Panel> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = {...ref.read(clipTagsProvider)[widget.requestId] ?? const <String>[]};
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bar = ref.read(postSaveTagBarProvider.notifier);
    return Material(
      key: const ValueKey('viewer-tag-panel'),
      elevation: 8,
      color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.96),
      borderRadius: const BorderRadiusDirectional.horizontal(end: Radius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 0),
            duration: PostSaveTagBarNotifier.visibleFor,
            builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 3),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 0),
            child: Row(children: [
              Expanded(child: Text('Etiquetas de la acción', style: theme.textTheme.titleLarge)),
              IconButton(
                key: const ValueKey('viewer-tag-panel-close'),
                tooltip: l10n.viewerTagCancel,
                icon: const Icon(Icons.close),
                onPressed: bar.dismiss,
              ),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              key: const ValueKey('viewer-tag-bar'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in widget.tags)
                    FilterChip(
                      key: ValueKey('tag-${tag.id}'),
                      selected: _selected.contains(tag.id),
                      avatar: Icon(Icons.circle, size: 18, color: tag.colour),
                      label: Text(tag.label(l10n)),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _selected.add(tag.id);
                        } else {
                          _selected.remove(tag.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Wrap(
              key: const ValueKey('viewer-tag-panel-rating'),
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final rating in ClipRating.values)
                  ChoiceChip(
                    key: ValueKey('tag-panel-rating-${rating.name}'),
                    avatar: Icon(ratingIcon(rating), size: 18, color: ratingColor(context, rating)),
                    label: Text(rating.label),
                    selected: ref.watch(clipMetaProvider.select((m) => m[widget.requestId]?.rating)) == rating,
                    onSelected: (value) {
                      final meta = ref.read(clipMetaProvider)[widget.requestId] ?? ClipMeta.none;
                      ref.read(clipMetaProvider.notifier).set(
                            widget.requestId,
                            value ? meta.copyWith(rating: rating) : meta.copyWith(clearRating: true),
                          );
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => bar.save(_selected),
                child: const Text('Aplicar etiquetas'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
