# Cambios — compatibilidad Android 8.1 (API 27) y Android 10 (API 29)

## Causa principal
`gal` exige `WRITE_EXTERNAL_STORAGE` para guardar en un álbum hasta Android 10 (API 29), pero el manifest lo limitaba a `maxSdkVersion="28"`. En API 29 el permiso no existía para el sistema, así que `Gal.requestAccess` devolvía siempre "denegado". Además `Permission.storage` se pedía en todas las versiones <= 32 y podía bloquear el guardado en Android 11–12.

## Archivos
- `app/android/app/src/main/AndroidManifest.xml`: WRITE_EXTERNAL_STORAGE `maxSdkVersion` 28 -> 29.
- `packages/replay_capture_android/android/src/main/AndroidManifest.xml`: READ/WRITE `maxSdkVersion` 28 -> 29 (coherencia).
- `app/lib/core/gallery_permissions.dart`: lógica por versión (<=29 permiso legacy, 30+ sin permiso para guardar), cola que serializa peticiones, detección de "denegado permanentemente" con acceso a Ajustes. Nuevas funciones: `requestGallerySaveAccess`, `gallerySaveDeniedSnackBar`, `galleryNeedsLegacyStorage`.
- `app/lib/features/viewer/clips/gallery_save_access.dart` (nuevo): `ensureGalleryWriteAccess()` combina el permiso legacy con la comprobación de `gal`.
- `clip_export_io.dart`, `clip_batch_export_io.dart`: usan `ensureGalleryWriteAccess()`.
- `library_page.dart`, `clip_export_actions.dart`: la comprobación previa al guardado usa `requestGallerySaveAccess()` y el aviso ofrece "Ajustes" si el permiso quedó bloqueado.
- `ReplayCaptureAndroidPlugin.kt`: si llega una segunda petición de permisos mientras hay una pendiente, se resuelve la anterior en vez de dejarla colgada.

## Validación
No se ha podido compilar ni ejecutar (sin Flutter/Android SDK en el entorno). Probar en API 27, 29, 31 y 36: guardar clip, guardar vídeo unificado, ZIP, compartir, grabar sesión, elegir intro.
