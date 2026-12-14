import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/gallery_permissions.dart';
import '../../../core/widgets/text_input_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/drive_folder_picker.dart';
import '../../profile/drive_provider.dart';
import '../../profile/analyst_profile.dart';
import '../clips/clip_batch_export.dart';
import '../clips/clip_export.dart';
import '../clips/clip_intro_config.dart';
import '../clips/clip_store.dart';
import '../clips/export_preferences.dart';
import '../tags/tags.dart';
import '../../teams/team_catalog.dart';

/// One export entry point for both the device gallery and Google Drive.
class ClipExportActions extends ConsumerStatefulWidget {
  const ClipExportActions({
    super.key,
    required this.stored,
    this.sessionId,
    required this.fileName,
    required this.title,
    required this.tags,
    this.notes = '',
  });

  final StoredClip stored;
  final String? sessionId;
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
    final value = await showTextInputDialog(
      context: context,
      title: 'Nombre del archivo',
      label: 'Nombre',
      initialValue: p.basenameWithoutExtension(widget.fileName),
      suffixText: '.mp4',
      textCapitalization: TextCapitalization.sentences,
    );
    if (value == null || value.trim().isEmpty) return null;
    final safe = p.basename(value.trim())
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\.mp4$', caseSensitive: false), '');
    return safe.isEmpty ? null : '$safe.mp4';
  }

  Future<int?> _chooseDestination() => showModalBottomSheet<int>(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: const Text('Guardar en Local'),
              subtitle: const Text('Guardar el vídeo en la galería del dispositivo'),
              onTap: () => Navigator.pop(sheetContext, 0),
            ),
            ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: const Text('Subir a Google Drive'),
              subtitle: const Text('Guardar el vídeo en una carpeta de Drive'),
              onTap: () => Navigator.pop(sheetContext, 1),
            ),
          ]),
        ),
      );

  Future<void> _export() async {
    if (_busy || widget.stored.filePath == null) return;
    final destination = await _chooseDestination();
    if (destination == null || !mounted) return;

    // Browser clips live as Blob URLs rather than filesystem paths. Keep their existing
    // direct-download behavior behind the same single Export button.
    if (widget.stored.canDownload) {
      if (destination != 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google Drive requiere un archivo local del dispositivo.')),
        );
        return;
      }
      final exportName = await _askExportFileName();
      if (exportName == null || !mounted) return;
      try {
        await widget.stored.download(exportName);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Descarga iniciada.')));
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo descargar el clip: $error')));
        }
      }
      return;
    }

    final options = await showClipExportModeDialog(context, availableTags: widget.tags);
    if (options == null || !mounted) return;
    final exportName = await _askExportFileName();
    if (exportName == null || !mounted) return;

    setState(() => _busy = true);
    var success = false;
    String? temporaryOutput;
    try {
      final l10n = AppLocalizations.of(context);
      final overlayTags = [
        for (final tag in widget.tags)
          ClipOverlayTag(name: tag.label(l10n), color: tag.color),
      ];
      var introPaths = options.introsFor(widget.tags);
      var introSlides = <Map<String, Object?>>[];
      if (options.applyTools && widget.sessionId != null) {
        final teamId = (await TeamCatalog.assignments())[widget.sessionId];
        final player = await TeamCatalog.playerForLabels(
          teamId,
          widget.tags.map((tag) => tag.label(l10n)),
        );
        final assignedIntro = await ClipIntroRepository.resolve(
          teamId: teamId,
          playerId: player?.id,
        );
        if (assignedIntro != null) {
          // The native slide payload supports both video and image intros and carries title/logo.
          introPaths = <String>[];
          introSlides = [assignedIntro.toNativeMap()];
        }
      }

      final filePath = widget.stored.filePath!;
      final batch = <BatchClip>[
        (
          path: filePath,
          name: exportName,
          title: widget.title,
          tags: overlayTags,
          notes: widget.notes,
        ),
      ];
      final introVideoMap = <String, List<String>>{
        if (introPaths.isNotEmpty) filePath: introPaths,
      };
      final introSlideMap = <String, List<Map<String, Object?>>>{
        if (introSlides.isNotEmpty) filePath: introSlides,
      };

      if (destination == 0) {
        if (!await requestGallerySaveAccess()) {
          if (mounted) {
            final denied = await gallerySaveDeniedSnackBar(l10n.viewerClipGalleryDenied);
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(denied);
          }
          return;
        }
        final result = await ClipBatchExport.joined(
          batch,
          exportName,
          share: false,
          introPathsByClip: introVideoMap,
          introSlidesByClip: introSlideMap,
          applyTools: options.applyTools,
          showTitle: options.showTitle,
          showTags: options.showTags,
          includeNotesSlide: options.includeNotesSlide,
          notesAfterClip: options.notesAfterClip,
          includeDrawings: options.includeDrawings,
          drawingPauseSeconds: options.drawingPauseSeconds,
          includeWatermark: true,
          notesTemplate: options.notesTemplate,
          notesBackgroundColor: options.notesBackgroundColor,
          notesAccentColor: options.notesAccentColor,
          notesTextColor: options.notesTextColor,
          notesBackgroundImagePath: options.notesBackgroundImagePath,
          notesLogoPath: options.notesLogoPath,
        );
        success = result == ClipExportResult.done;
        if (!success && mounted) {
          final message = switch (result) {
            ClipExportResult.done => l10n.viewerClipSavedToGallery,
            ClipExportResult.denied => l10n.viewerClipGalleryDenied,
            ClipExportResult.noSpace => l10n.viewerClipExportNoSpace,
            ClipExportResult.failed => l10n.viewerClipExportFailed,
          };
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        }
      } else {
        final drive = ref.read(googleDriveServiceProvider);
        final account = await drive.restoreAccount();
        if (account == null) throw StateError('Conecta Google Drive desde Usuario / Perfil antes de subir archivos.');
        if (!mounted) return;
        final folder = await showDriveFolderPicker(context, drive, initial: ref.read(driveTargetProvider).folder);
        if (!mounted || folder == null) return;
        temporaryOutput = await ClipBatchExport.joinedFile(
          batch,
          exportName,
          introPathsByClip: introVideoMap,
          introSlidesByClip: introSlideMap,
          applyTools: options.applyTools,
          showTitle: options.showTitle,
          showTags: options.showTags,
          includeNotesSlide: options.includeNotesSlide,
          notesAfterClip: options.notesAfterClip,
          includeDrawings: options.includeDrawings,
          drawingPauseSeconds: options.drawingPauseSeconds,
          includeWatermark: true,
          notesTemplate: options.notesTemplate,
          notesBackgroundColor: options.notesBackgroundColor,
          notesAccentColor: options.notesAccentColor,
          notesTextColor: options.notesTextColor,
          notesBackgroundImagePath: options.notesBackgroundImagePath,
          notesLogoPath: options.notesLogoPath,
        );
        await drive.upload(
          filePath: temporaryOutput,
          fileName: exportName,
          mimeType: 'video/mp4',
          parentFolderId: folder.id,
        );
        success = true;
      }

    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo exportar el clip: $error')));
      }
    } finally {
      final outputPathToClean = temporaryOutput;
      if (outputPathToClean != null) {
        try {
          final directory = Directory(p.dirname(outputPathToClean));
          if (await directory.exists()) await directory.delete(recursive: true);
        } catch (_) {}
      }
      if (mounted) setState(() => _busy = false);
    }
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(destination == 0 ? AppLocalizations.of(context).viewerClipSavedToGallery : 'Clip subido a Google Drive.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.stored.filePath;
    // Empty: the file is on another device.
    if ((path == null && !widget.stored.canDownload) || path == '') return const SizedBox.shrink();
    return IconButton(
      key: const ValueKey('review-export'),
      tooltip: 'Exportar',
      icon: _busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.ios_share_rounded),
      onPressed: _busy ? null : _export,
    );
  }
}
