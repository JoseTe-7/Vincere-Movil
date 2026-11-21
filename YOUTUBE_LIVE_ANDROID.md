# YouTube en Android — VincereHandball 0.1.16+22

## Uso

1. Abre **YouTube** desde el menú principal y elige **Directo de YouTube**.
2. Pega la URL pública del directo que está emitiendo AutomaticTV.
3. Pulsa **Conectar al directo**. La tablet resuelve el enlace con yt-dlp y reproduce el flujo en la propia pantalla.
4. Usa **10 s**, **20 s** o **30 s** para guardar retrospectivamente; o pulsa **INICIAR CLIP MANUAL** y después **DETENER**.
5. Los clips se incorporan a la sesión activa de la biblioteca. El botón de desconexión detiene el reproductor y libera el capturador.

## Vídeo terminado de YouTube

1. Desde **YouTube**, abre **Vídeo terminado de YouTube** e introduce la URL de un vídeo finalizado.
2. La aplicación descarga una copia temporal en el almacenamiento privado de la app y la abre en el reproductor de la biblioteca.
3. Reproduce a 0,25×, 0,5× o 1×; avanza/retrocede 10 segundos o mueve la línea de tiempo.
4. Marca el inicio y el final del fragmento, selecciona etiquetas y guarda el corte. La primera exportación crea una sesión nueva en la biblioteca; los siguientes cortes del mismo vídeo se añaden a esa sesión.
5. El original temporal se elimina al salir de la pantalla o cargar otro vídeo. Los cortes exportados permanecen en la biblioteca.

## Arquitectura

- `youtubedl-android` ejecuta yt-dlp localmente dentro de la aplicación. El runtime se precarga en segundo plano al iniciar el plugin para reducir la espera del primer intento.
- El selector de formato replica el criterio de escritorio: HLS preferente, H.264 preferente, máximo 720p y 30 fps, con los clientes `android,web,mweb`.
- AndroidX Media3/ExoPlayer decodifica el enlace obtenido y entrega los fotogramas a una `Surface` externa del `CaptureEngine`.
- `CaptureEngine.startExternal()` reutiliza EGL, `HqEncoder`, `Segmenter`, `RingBuffer` y `ClipAssembler`; no abre Camera2 en este modo.
- El búfer se configura a 75 segundos. Los clips rápidos guardan los últimos 10/20/30 s. El control manual almacena hasta 60 s de los fotogramas capturados desde el instante de inicio.
- Los MP4 generados por el motor de captura actual contienen vídeo; no se incorpora una pista de audio al clip.

## Requisitos y límites

- `minSdk 27` (Android 8.1); se mantiene la compatibilidad objetivo con la Samsung SM-T580.
- Se necesita conexión a Internet estable. La precarga del runtime y la reducción de reintentos intentan acortar la espera de conexión al directo; no garantizan un tiempo fijo, porque la extracción de YouTube y la latencia HLS dependen de la red y de YouTube.
- yt-dlp obtiene enlaces temporales; YouTube puede cambiar sus mecanismos de extracción, exigir desafíos adicionales o restringir directos privados, de miembros, con edad o geobloqueados. En ese caso puede ser necesario actualizar la versión embebida de yt-dlp o ajustar sus opciones.
- No se ha validado el comportamiento en el dispositivo físico ni se ha compilado un APK en este entorno (no están instalados Flutter, Dart ni Android SDK/Gradle). Esta entrega es el proyecto fuente actualizado.

## Dependencia de terceros / licencia

La integración usa `io.github.junkfood02.youtubedl-android:library:0.18.1`, que declara licencia GPL-3.0, además de AndroidX Media3. Antes de redistribuir binarios de esta aplicación, debe revisarse la compatibilidad de esa dependencia con la licencia y la forma de distribución del producto. La dependencia no debe tratarse como si fuera Apache-2.0.

Referencias técnicas: [youtubedl-android](https://github.com/yausername/youtubedl-android), [Media3](https://developer.android.com/jetpack/androidx/releases/media3).


## Correcciones de la versión 0.1.8+13

- El archivo JPEG de la miniatura se obtiene mediante el canal nativo de Android y puede leerse desde la lista de clips y la biblioteca.
- Para MP4 fragmentados se prueban varios fotogramas con `MediaMetadataRetriever`; si falla, se intenta decodificar mediante `MediaExtractor`/`MediaCodec` hacia un `ImageReader`.
- Las tarjetas de clips superponen el título a la derecha y la etiqueta a la izquierda. La información es visual de interfaz; no se incrusta sobre los fotogramas del MP4 exportado.
- Se corrige el empaquetado de `libpython.zip.so` en builds con AGP 9.
