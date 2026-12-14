import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../viewer/clips/clip_batch_export.dart';
import '../viewer/clips/clip_export.dart';
import '../viewer/clips/export_preferences.dart';
import 'clip_filter.dart';
import 'dossier.dart';

/// What the unified export needs, built from a dossier's clips in order.
class DossierPlan {
  const DossierPlan({required this.clips, required this.slides, required this.hasNotes});

  final List<BatchClip> clips;

  /// Title / section slides keyed by the path of the clip they precede.
  final Map<String, List<Map<String, Object?>>> slides;
  final bool hasNotes;
}

/// Pure planning step (testable): resolves items to clips, keeps the dossier order and decides
/// where the hierarchical intros go: the cover before the first clip, then one section slide
/// before each run of clips of the same session (when [Dossier.sectionIntros] is on).
/// [slideFor] makes the slide payload for a title (the exporter owns the colours and template).
/// Items whose clip no longer exists are skipped.
DossierPlan planDossier(
  Dossier dossier,
  Map<String, LibraryClip> clipsById, {
  required String Function(LibraryClip clip, int index) titleOf,
  required List<ClipOverlayTag> Function(LibraryClip clip) tagsOf,
  required Map<String, Object?> Function(String title) slideFor,
}) {
  final clips = <BatchClip>[];
  final slides = <String, List<Map<String, Object?>>>{};
  String? lastSession;
  var hasNotes = false;
  for (final item in dossier.items) {
    final clip = clipsById[item.clipId];
    // A clip whose file is on another device cannot be rendered.
    if (clip == null || clip.entry.clip.filePath.isEmpty) continue;
    final path = clip.entry.clip.filePath;
    final index = clips.length;
    final title = titleOf(clip, index);
    final note = item.note.trim().isNotEmpty ? item.note.trim() : (clip.entry.clip.notes ?? '').trim();
    if (note.isNotEmpty) hasNotes = true;
    final before = <Map<String, Object?>>[];
    if (index == 0) before.add(slideFor('RECOPILACIÓN\n${dossier.name}'));
    if (dossier.sectionIntros && clip.session.id != lastSession) before.add(slideFor(clip.session.name));
    lastSession = clip.session.id;
    if (before.isNotEmpty) slides[path] = before;
    clips.add((path: path, name: '${index + 1} - ${_safe(title)}.mp4', title: title, tags: tagsOf(clip), notes: note));
  }
  return DossierPlan(clips: clips, slides: slides, hasNotes: hasNotes);
}

String _safe(String value) => value.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();

/// Exports the dossier as one video: intros, clips with their tags/title and a 5 s notes slide
/// carrying the coach's tactical note. Saves to the gallery, or shares when [share] is true.
Future<ClipExportResult> exportDossier(
  DossierPlan plan,
  String fileName,
  ClipExportRunOptions options, {
  required bool share,
}) async {
  final tmp = await getTemporaryDirectory();
  final dir = await Directory('${tmp.path}/dossier_slides').create(recursive: true);
  // The native slide renderer needs an existing file; a non-image one yields the plain template
  // background with the title drawn on it.
  final placeholder = File('${dir.path}/title_slide.bin');
  await placeholder.writeAsBytes(const [0]);
  final slides = {
    for (final e in plan.slides.entries)
      e.key: [
        for (final s in e.value) {...s, 'path': placeholder.path},
      ],
  };
  final withNotes = options.applyTools && plan.hasNotes;
  final effective = options.applyTools
      ? ClipExportRunOptions.tools(
          showTags: options.showTags,
          showTitle: options.showTitle,
          includeNotesSlide: withNotes || options.includeNotesSlide,
          notesAfterClip: options.notesAfterClip,
          introPathsByTag: const {},
          includeDrawings: options.includeDrawings,
          drawingPauseSeconds: options.drawingPauseSeconds,
          includeWatermark: options.includeWatermark,
          notesTemplate: options.notesTemplate,
          notesBackgroundColor: options.notesBackgroundColor,
          notesAccentColor: options.notesAccentColor,
          notesTextColor: options.notesTextColor,
          notesBackgroundImagePath: options.notesBackgroundImagePath,
          notesLogoPath: options.notesLogoPath,
        )
      : options;
  try {
    return await ClipBatchExport.joined(
      plan.clips,
      fileName,
      share: share,
      introSlidesByClip: effective.applyTools ? slides : const {},
      applyTools: effective.applyTools,
      showTitle: effective.showTitle,
      showTags: effective.showTags,
      includeNotesSlide: effective.includeNotesSlide,
      notesAfterClip: effective.notesAfterClip,
      includeDrawings: effective.includeDrawings,
      drawingPauseSeconds: effective.drawingPauseSeconds,
      includeWatermark: effective.includeWatermark,
      notesTemplate: effective.notesTemplate,
      notesBackgroundColor: effective.notesBackgroundColor,
      notesAccentColor: effective.notesAccentColor,
      notesTextColor: effective.notesTextColor,
      notesBackgroundImagePath: effective.notesBackgroundImagePath,
      notesLogoPath: effective.notesLogoPath,
    );
  } finally {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  }
}

/// The slide payload for a title, in the notes template and colours the coach picked.
Map<String, Object?> titleSlide(String title, ClipExportRunOptions options) => {
      'path': '',
      'isVideo': false,
      'template': options.notesTemplate,
      'backgroundColor': options.notesBackgroundColor,
      'accentColor': options.notesAccentColor,
      'textColor': options.notesTextColor,
      'logoPath': options.notesLogoPath,
      'title': title,
    };
