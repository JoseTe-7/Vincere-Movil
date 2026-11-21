import 'clip_export.dart';
import 'clip_store.dart';

Future<ClipExportResult> saveToGallery(StoredClip clip, String fileName, {required String title, List<ClipOverlayTag> tags = const [], List<String> introVideoPaths = const [], String notes = '', bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) =>
    throw UnsupportedError('Gallery export is Android only');

Future<ClipExportResult> share(StoredClip clip, String fileName, {required String title, List<ClipOverlayTag> tags = const [], List<String> introVideoPaths = const [], String notes = '', bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) =>
    throw UnsupportedError('Share is Android only');
