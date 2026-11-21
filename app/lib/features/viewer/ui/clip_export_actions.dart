import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/capabilities.dart';
import '../../../core/gallery_permissions.dart';
import '../../../l10n/app_localizations.dart';
import '../clips/clip_export.dart';
import '../clips/clip_store.dart';
import '../clips/export_preferences.dart';
import '../tags/tags.dart';

/// Save to gallery and Share buttons for the review app bar (SPEC §5.4, UX §3.4), per [Capabilities].
/// Empty on web, which downloads instead.
class ClipExportActions extends ConsumerStatefulWidget {
  const ClipExportActions({
    super.key,
    required this.stored,
    required this.fileName,
    required this.title,
    required this.tags,
    this.notes = '',
  });

  final StoredClip stored;
  final String fileName;
  final String title;
  final List<ViewerTag> tags;
  final String notes;

  @override
  ConsumerState<ClipExportActions> createState() => _ClipExportActionsState();
}

class _ClipExportActionsState extends ConsumerState<ClipExportActions> {
  bool _busy = false;

  Future<String?> _askExportFileName() async {
    final controller = TextEditingController(text: p.basenameWithoutExtension(widget.fileName));
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nombre del archivo'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nombre', suffixText: '.mp4'),
          onSubmitted: (name) => Navigator.pop(dialogContext, name.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Continuar')),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.trim().isEmpty) return null;
    final safe = p.basename(value.trim())
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\.mp4$', caseSensitive: false), '');
    return safe.isEmpty ? null : '$safe.mp4';
  }

  Future<ClipExportRunOptions?> _askMode() => showClipExportModeDialog(
        context,
        availableTags: widget.tags,
      );

  Future<void> _run(Future<ClipExportResult> Function() export, {String? doneMessage}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await export();
    if (!mounted) return;
    setState(() => _busy = false);
    final l10n = AppLocalizations.of(context);
    final message = switch (result) {
      ClipExportResult.done => doneMessage,
      ClipExportResult.denied => l10n.viewerClipGalleryDenied,
      ClipExportResult.noSpace => l10n.viewerClipExportNoSpace,
      ClipExportResult.failed => l10n.viewerClipExportFailed,
    };
    if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final caps = ref.watch(capabilitiesProvider);
    if (widget.stored.filePath == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        tooltip: 'Configuración de exportación',
        icon: Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
        onPressed: _busy ? null : () => showClipExportSettingsDialog(context, availableTags: widget.tags),
      ),
      if (caps.canExportToGallery)
        IconButton(
          key: const ValueKey('review-gallery'),
          tooltip: l10n.viewerClipSaveToGallery,
          icon: const Icon(Icons.save_alt),
          onPressed: _busy ? null : () async {
            final options = await _askMode();
            if (options == null || !mounted) return;
            final exportName = await _askExportFileName();
            if (exportName == null || !mounted) return;
            if (!await requestGallerySaveAccess()) {
              if (!context.mounted) return;
              final deniedBar = await gallerySaveDeniedSnackBar(l10n.viewerClipGalleryDenied);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(deniedBar);
              return;
            }
            await _run(
              () => ClipExport.saveToGallery(
                widget.stored,
                exportName,
                title: widget.title,
                tags: [for (final tag in widget.tags) ClipOverlayTag(name: tag.label(l10n), color: tag.color)],
                introVideoPaths: options.introsFor(widget.tags),
                notes: widget.notes,
                showTitle: options.showTitle,
                showTags: options.showTags,
                includeNotesSlide: options.includeNotesSlide,
                notesAfterClip: options.notesAfterClip,
              ),
              doneMessage: l10n.viewerClipSavedToGallery,
            );
          },
        ),
      if (caps.canShare)
        IconButton(
          key: const ValueKey('review-share'),
          tooltip: l10n.viewerClipShare,
          icon: const Icon(Icons.share),
          onPressed: _busy ? null : () async {
            final options = await _askMode();
            if (options == null || !mounted) return;
            final exportName = await _askExportFileName();
            if (exportName == null || !mounted) return;
            await _run(() => ClipExport.share(
              widget.stored,
              exportName,
              title: widget.title,
              tags: [for (final tag in widget.tags) ClipOverlayTag(name: tag.label(l10n), color: tag.color)],
              introVideoPaths: options.introsFor(widget.tags),
              notes: widget.notes,
              showTitle: options.showTitle,
              showTags: options.showTags,
              includeNotesSlide: options.includeNotesSlide,
              notesAfterClip: options.notesAfterClip,
            ));
          },
        ),
    ]);
  }
}
