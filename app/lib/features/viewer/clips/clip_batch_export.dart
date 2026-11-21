import 'clip_batch_export_io.dart' if (dart.library.js_interop) 'clip_batch_export_web.dart' as platform;
import 'clip_export.dart';

/// One clip of a batch export: its file on disk and the name it gets inside a ZIP.
typedef BatchClip = ({String path, String name, String title, List<ClipOverlayTag> tags, String notes});

/// Exports several library clips at once (Android only): joined into one video, or as a ZIP.
abstract final class ClipBatchExport {
  /// Burns each clip's labels and title, then joins them into one MP4 named [fileName] and saves
  /// it to the gallery, or opens the share sheet when [share] is true.
  static Future<ClipExportResult> joined(List<BatchClip> clips, String fileName, {required bool share, Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) =>
      platform.joined(clips, fileName, share: share, introPathsByClip: introPathsByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);

  /// Packs [clips] uncompressed into a ZIP named [fileName] and opens the share sheet.
  static Future<ClipExportResult> zip(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) => platform.zip(clips, fileName, introPathsByClip: introPathsByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);

  /// Builds a merged MP4 in the app's temporary directory for another destination such as Drive.
  static Future<String> joinedFile(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) => platform.joinedFile(clips, fileName, introPathsByClip: introPathsByClip, applyTools: applyTools, showTitle: showTitle, showTags: showTags, includeNotesSlide: includeNotesSlide, notesAfterClip: notesAfterClip);
}
