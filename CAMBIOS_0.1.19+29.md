# Cambios 0.1.19+29

## Permisos y galería
- Se centraliza la solicitud de permisos según el SDK Android con `device_info_plus` y `permission_handler`.
- En API 27–32 se solicita almacenamiento; en API 33+ se solicitan imágenes y vídeo.
- Se declara `READ_MEDIA_VISUAL_USER_SELECTED` para permitir el flujo de acceso parcial de Android 14+.
- Se solicita acceso después de mostrar la primera pantalla y antes de operaciones de galería.
- Se ajustan las declaraciones de almacenamiento del manifiesto principal para resolver la combinación con el plugin local `replay_capture_android`.

## Exportación
- Se pregunta el nombre de archivo antes de exportar clips y lotes.
- El nombre elegido se conserva también al guardar en la galería.
- La exportación de vídeo unificado a Drive permite personalizar el nombre del MP4.
- El selector de Drive permite crear una carpeta y entrar directamente en ella para seleccionarla como destino.

## Biblioteca
- Desde la reproducción de un clip abierto en Biblioteca se puede editar su nombre, fecha/hora, notas y etiquetas.
- Los cambios se guardan en la base de datos local existente, sin modificar rutas ni archivos de vídeo.

## Compatibilidad y preservación
- `applicationId`, `namespace` y `minSdk` se mantienen sin cambios.
- Se incrementa la versión a `0.1.19+29`.
- No se han modificado cámara, grabación, YouTube ni el sistema de intros.

## Validación
- ZIP comprobado con `unzip -t`.
- No se ha ejecutado `flutter analyze`, pruebas Flutter ni `flutter build apk --release` en este entorno.
