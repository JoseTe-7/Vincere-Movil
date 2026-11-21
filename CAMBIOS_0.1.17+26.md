# VincereHandball Android 0.1.17+26

## Navegación

- Se elimina el menú flotante global, que interfería con la interfaz y utilizaba un contexto de navegación no fiable.
- Se integra el menú de tres líneas en la barra superior de las pantallas con navegación, junto al botón de volver.
- En la pantalla de configuración y en el modo operativo de cámara el control se integra en la propia interfaz de cámara; el botón de volver del modo operativo regresa a la configuración sin detener la grabación.

## YouTube

- Tarjetas y campos de entrada adoptan el azul de la aplicación mediante el tema común; se mantiene la tipografía Roboto y la escala de texto de la aplicación.
- «Vídeo terminado» permite escoger una plantilla/preset disponible en Biblioteca y carga sus etiquetas antes de crear cortes.
- El descargador deja de solicitar el cliente `android_vr`, asociado a errores HTTP 403 en determinadas respuestas CDN, y usa `youtube:player_client=android`.
- Los valores de progreso/ETA negativos del callback nativo se convierten en valores desconocidos; no se muestran porcentajes ni segundos negativos.

## Biblioteca e intros

- Al exportar un clip individual a galería o compartirlo, se pregunta si se quiere incluir la intro configurada para sus etiquetas.
- En Biblioteca se pregunta antes de exportar un vídeo unificado o subir clips a Drive, tanto unificados como separados.
- La exportación ZIP de clips individuales no incorpora intros, según lo solicitado.
- Si se elige incluir una intro y falla el renderizado, la exportación informa del fallo en vez de omitirla silenciosamente.

## Validación

- ZIP verificado con `unzip -t`.
- No se ha podido ejecutar `flutter analyze` ni `flutter build apk` en este entorno porque no hay SDK Flutter/Dart instalado.
- Debe validarse en dispositivo la descarga de varios tipos de URL YouTube, el selector de presets, las rutas de navegación y los tres modos de exportación con y sin intro.
