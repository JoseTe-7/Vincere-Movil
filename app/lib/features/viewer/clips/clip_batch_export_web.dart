import 'clip_batch_export.dart';
import 'clip_export.dart';

Future<ClipExportResult> joined(List<BatchClip> clips, String fileName, {required bool share, Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) =>
    throw UnsupportedError('Batch export is Android only');

Future<ClipExportResult> zip(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) =>
    throw UnsupportedError('Batch export is Android only');

Future<String> joinedFile(List<BatchClip> clips, String fileName, {Map<String, List<String>> introPathsByClip = const {}, bool applyTools = true, bool showTitle = true, bool showTags = true, bool includeNotesSlide = false, bool notesAfterClip = false}) =>
    Future.error(UnsupportedError('Batch export is Android only'));
