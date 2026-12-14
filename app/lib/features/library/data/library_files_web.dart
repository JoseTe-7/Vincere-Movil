import '../../../core/media/media_store_web.dart';

/// Removes the media (and sidecars) the browser keeps for `opfs:` refs.
Future<void> deleteClipFiles(Iterable<String> paths) async {
  for (final ref in paths) {
    if (ref.startsWith('opfs:')) await createMediaStore().delete(ref);
  }
}

Future<void> deleteLegacyNotesDir(String root) async {}
