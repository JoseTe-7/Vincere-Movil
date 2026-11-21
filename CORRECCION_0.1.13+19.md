# VincereHandball 0.1.13+19

## Correcciones

- Se actualizó la firma de los dobles de prueba de `ViewerClipsNotifier.save` para incluir el parámetro opcional `postSeconds`.
- Se añadieron `title` y `tags` obligatorios al test de `ClipExportActions`.
- Se añadió el import directo de `clip_transfers.dart` en `library_page.dart`, donde se utiliza `SessionClip`.
- Se incrementó la versión a `0.1.13+19`.

No se han cambiado las funciones de biblioteca, Google Drive, YouTube, grabación ni reproducción. Tampoco se han actualizado las versiones de dependencias.

## Validación

Los cambios se han contrastado con las firmas de producción y con las líneas de error comunicadas por el usuario. No se ha ejecutado `flutter analyze`, los tests ni una compilación Android en este entorno porque no hay instalación de Flutter/Android SDK disponible.
