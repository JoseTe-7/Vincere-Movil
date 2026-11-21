# VincereHandball 0.1.10+15 — recuperación de exportaciones y compilación

## Cambios
- Corrige el error Dart en `tag_widgets.dart`: la lista nullable de etiquetas ahora se itera con una lista vacía como fallback.
- La exportación individual ya no falla si Media3 Transformer no puede incrustar nombre/etiquetas. En ese caso exporta el MP4 original sin modificar, para no bloquear el acceso a una grabación válida.
- En exportaciones ZIP y por lotes, cada clip conserva su archivo original si falla la superposición opcional.
- Incrementa la versión a `0.1.10+15`.

## Limitación importante detectada en el código fuente 0.1.9+14
La pantalla Flutter de YouTube invoca el canal `vincerehandball/youtube_live` (`connect`/`disconnect`), pero en el código Android incluido no existe ningún `MethodChannel` que registre ese canal, ni clases Android de extracción/reproducción yt-dlp. La dependencia tampoco aparece en `pubspec.yaml` ni en las dependencias Gradle. Por tanto, el modo YouTube de este ZIP fuente no puede funcionar en una APK tal como está. No se ha simulado una corrección: hace falta implementar y empaquetar el puente Android de yt-dlp + reproductor Media3 y probarlo en la SM-T580.

## Validación
No se ha ejecutado Flutter analyze/test ni Gradle en este entorno. La corrección de compilación es estática; compilar y probar en el equipo Android sigue pendiente.
