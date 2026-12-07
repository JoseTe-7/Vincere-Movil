import 'clip_export.dart';
import 'clip_store.dart';

Future<ClipExportResult> saveToGallery(StoredClip clip, String fileName, {required String title, List<ClipOverlayTag> tags = const [], List<String> introVideoPaths = const [], String notes = '', bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false, bool includeDrawings = false, int drawingPauseSeconds = 3, bool includeWatermark = true, String notesTemplate = 'tactical_board', int notesBackgroundColor = 0xFF071426, int notesAccentColor = 0xFF25C3E8, int notesTextColor = 0xFFEAF2FA, String? notesBackgroundImagePath, String? notesLogoPath}) =>
    throw UnsupportedError('Gallery export is Android only');

Future<ClipExportResult> share(StoredClip clip, String fileName, {required String title, List<ClipOverlayTag> tags = const [], List<String> introVideoPaths = const [], String notes = '', bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false, bool includeDrawings = false, int drawingPauseSeconds = 3, bool includeWatermark = true, String notesTemplate = 'tactical_board', int notesBackgroundColor = 0xFF071426, int notesAccentColor = 0xFF25C3E8, int notesTextColor = 0xFFEAF2FA, String? notesBackgroundImagePath, String? notesLogoPath}) =>
    throw UnsupportedError('Share is Android only');
