# VincereHandball Android — fase 1 de biblioteca avanzada (0.1.5+9)

## Incluido

- Vista de cuadrícula y lista para los clips de una sesión, con cambio inmediato.
- Miniaturas JPEG automáticas bajo demanda en Android mediante `MediaMetadataRetriever`; se guardan junto al MP4 como `<clip>.mp4.thumb.jpg`.
- Marcador genérico cuando el vídeo no existe o Android no consigue extraer fotograma. La miniatura no interviene en captura, recepción ni reproducción.
- Búsqueda dentro de la sesión por título, notas y etiqueta; filtros de etiqueta y orden por fecha o título.
- Selección múltiple, exportación existente y confirmación de borrado. El borrado incluye la miniatura y usa renombrado temporal para que un error al apartar archivos no borre los registros.

## Compatibilidad y futura sincronización

- Sin migración de base de datos: se conservan el esquema Drift, IDs de clip/sesión y rutas de MP4.
- El JPEG es un dato derivado, separado del registro; un PC podrá volver a generarlo sin cambiar la identidad del clip.
- Se mantienen el almacenamiento offline, el SHA-256 opcional ya existente y la estructura por sesión. No se añade sincronización ni servicio online en esta fase.

## Validación pendiente

Este entorno no dispone de Flutter ni Dart, por lo que aquí no se puede ejecutar `flutter test`, `flutter analyze` ni `flutter build apk`. Se han actualizado las pruebas de widgets/DB y añadido una prueba local para borrado conjunto de vídeo y miniatura. La compilación y la prueba de cámara/replay deben ejecutarse con Flutter en Windows y después en la Samsung SM-T580 con Android 8.1.
