# Cambios — VincereHandball 0.1.16+22

## YouTube

- El menú principal incorpora un apartado **YouTube** en rojo.
- Dentro hay dos opciones independientes: **Directo de YouTube** (flujo existente) y **Vídeo terminado de YouTube**.
- En el directo, el runtime yt-dlp se precarga en segundo plano y se reducen los reintentos/tiempos de espera de extracción para intentar acelerar el inicio. La velocidad real sigue dependiendo de la red y de YouTube.
- En vídeo terminado, el usuario pega una URL; yt-dlp descarga temporalmente el vídeo en el almacenamiento privado de la app y el reproductor permite reproducir, pausar, avanzar/retroceder 10 segundos y seleccionar 0,25×, 0,5× o 1×.
- El usuario puede marcar inicio/fin, seleccionar etiquetas y exportar varios cortes. El primer corte crea una sesión nueva en la biblioteca con el título del vídeo; los siguientes cortes de ese vídeo se guardan en la misma sesión.
- El original descargado es temporal y se elimina al salir de la pantalla o cargar otro vídeo. Los cortes exportados permanecen en la biblioteca.
- Se guarda un historial local de hasta 10 URLs de vídeos terminados, con opción de borrarlo. La descarga se puede cancelar al salir de la pantalla.

## Navegación

- En **Conectarse a Cámara**, tanto en la pantalla de dirección como en la pantalla del código de emparejamiento, hay una flecha visible para volver al menú.

## Verificación

- Se añadió una prueba de navegación para comprobar que la flecha de Conectarse a Cámara regresa al menú y otra prueba de acceso al apartado YouTube.
- No se ha podido ejecutar `flutter analyze`, `flutter test` ni generar el APK en este entorno: no están instalados Flutter, Dart ni Gradle/Android SDK. El ZIP se valida a nivel de integridad, pero debe compilarse y probarse en el entorno Android del proyecto antes de distribuirlo.
