import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';

import '../../../core/gallery_permissions.dart';

/// Makes sure a video can be written to the gallery album. Mobile only (imported from the `_io`
/// export files, never from web code).
///
/// 1. [requestGallerySaveAccess] covers the Android storage model (WRITE_EXTERNAL_STORAGE on API
///    <= 29, nothing on API 30+).
/// 2. `gal` then performs its own check. A refusal there on API >= 30 is not trusted blindly:
///    `gal` only needs a permission up to API 29, so on newer versions the save is attempted anyway
///    and a real failure surfaces as a [GalException] from `putVideo`.
Future<bool> ensureGalleryWriteAccess() async {
  if (!await requestGallerySaveAccess()) return false;
  try {
    if (await Gal.hasAccess(toAlbum: true)) return true;
    if (await Gal.requestAccess(toAlbum: true)) return true;
  } catch (error) {
    debugPrint('Gal no pudo comprobar el acceso a la galería: $error');
  }
  // Legacy Android (<= 29) really needs the permission: stop here. Newer versions try the save.
  return !await galleryNeedsLegacyStorage();
}
