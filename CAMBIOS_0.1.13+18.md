# Cambios 0.1.13+18

## Biblioteca y Google Drive
- En la selección múltiple de clips se puede elegir entre unificar la selección en un único MP4 y subirlo a Drive, o subir cada MP4 por separado dentro de una carpeta nueva.
- La biblioteca incorpora una acción para seleccionar una carpeta de entrenamiento existente en Google Drive e importar sus MP4 como una nueva sesión local.
- Las nuevas subidas de sesiones/selecciones por separado incluyen `vincerehandball-session.json` con nombres, fechas y etiquetas para reconstruir mejor la biblioteca al importar. Las carpetas antiguas sin ese manifiesto siguen siendo importables, pero sus etiquetas/nombres no siempre se podrán reconstruir.
- La importación descarga a un área temporal y después mueve los vídeos al almacenamiento privado de la biblioteca; los archivos originales de Drive no se modifican. La eliminación local de la sesión sigue siendo una operación local.

## Reproductor de clips
- Se añaden botones laterales anterior/siguiente sobre la imagen del vídeo.
- Se mantienen los gestos de deslizamiento y los controles de navegación existentes en la barra superior.

## Directo de YouTube
- Se puede seleccionar la imagen completa, la zona superior izquierda, la zona superior derecha o la franja panorámica inferior.
- El recorte se aplica en el pipeline nativo antes de enviar la imagen tanto al codificador H.264 como a la vista previa; por ello los clips guardados reflejan el mismo recorte.
- La panorámica inferior conserva su proporción de imagen y se ajusta con bandas negras cuando hace falta, en lugar de estirarse.
- Se añaden registros Android y manejo explícito de `LinkageError` en la inicialización yt-dlp y el arranque del reproductor. Si el fallo Release es una biblioteca nativa no cargable, la app ahora puede devolver un error identificable en vez de cerrar la pantalla. No permite capturar fallos fatales del proceso/CPU; el motivo exacto del cierre anterior requiere el Logcat del dispositivo.

## Validación
- No se ha ejecutado `flutter analyze`, pruebas ni una compilación APK en este entorno porque no hay Flutter/Android SDK disponibles.
- Antes de distribuir, compilar y probar en la tablet: navegación lateral, cada uno de los cuatro recortes, captura de clips, subida múltiple a Drive e importación de una carpeta que contenga manifiesto.
- Si YouTube todavía cerrara Release, obtener el registro con: `adb logcat -c` seguido de `adb logcat -v time -s AndroidRuntime:E ReplayCaptureYoutube:D`.
