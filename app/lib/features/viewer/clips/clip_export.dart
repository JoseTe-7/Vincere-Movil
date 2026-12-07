import 'clip_export_io.dart' if (dart.library.js_interop) 'clip_export_web.dart' as platform;
import 'clip_store.dart';

enum ClipExportResult { done, denied, noSpace, failed }

/// A label burned into exported video at the top-left.
class ClipOverlayTag {
  const ClipOverlayTag({required this.name, required this.color});
  final String name;
  final int color;

  Map<String, Object> toJson() => {'name': name, 'color': color};
}

/// Plain export of a stored clip (SPEC §5.4) to the gallery or the system share sheet.
///
/// The fMP4 + `sidx` file plays as is in the gallery and WhatsApp (PLAN-v0.1, 2026-10-29), so there
/// is no remux. Android only (see Capabilities); web keeps [StoredClip.download].
abstract final class ClipExport {
  /// Copies the clip into the gallery's VincereHandball album as [fileName], asking for storage
  /// access first where the Android version needs it.
  static Future<ClipExportResult> saveToGallery(
    StoredClip clip,
    String fileName, {
    required String title,
    List<ClipOverlayTag> tags = const [],
    List<String> introVideoPaths = const [],
    String notes = '',
    bool showTitle = true,
    bool showTags = true,
    bool includeNotesSlide = false,
    bool notesAfterClip = false,
    bool includeDrawings = false,
    int drawingPauseSeconds = 3,
    bool includeWatermark = true,
    String notesTemplate = 'tactical_board',
    int notesBackgroundColor = 0xFF071426,
    int notesAccentColor = 0xFF25C3E8,
    int notesTextColor = 0xFFEAF2FA,
    String? notesBackgroundImagePath,
    String? notesLogoPath,
  }) => platform.saveToGallery(clip, fileName, title: title, tags: tags, introVideoPaths: introVideoPaths, notes: notes, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);

  /// Opens the share sheet with the clip named [fileName].
  static Future<ClipExportResult> share(
    StoredClip clip,
    String fileName, {
    required String title,
    List<ClipOverlayTag> tags = const [],
    List<String> introVideoPaths = const [],
    String notes = '',
    bool showTitle = true,
    bool showTags = true,
    bool includeNotesSlide = false,
    bool notesAfterClip = false,
    bool includeDrawings = false,
    int drawingPauseSeconds = 3,
    bool includeWatermark = true,
    String notesTemplate = 'tactical_board',
    int notesBackgroundColor = 0xFF071426,
    int notesAccentColor = 0xFF25C3E8,
    int notesTextColor = 0xFFEAF2FA,
    String? notesBackgroundImagePath,
    String? notesLogoPath,
  }) => platform.share(clip, fileName, title: title, tags: tags, introVideoPaths: introVideoPaths, notes: notes, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip, includeDrawings: includeDrawings, drawingPauseSeconds: drawingPauseSeconds, includeWatermark: includeWatermark, notesTemplate: notesTemplate, notesBackgroundColor: notesBackgroundColor, notesAccentColor: notesAccentColor, notesTextColor: notesTextColor, notesBackgroundImagePath: notesBackgroundImagePath, notesLogoPath: notesLogoPath);
}
