# VincereHandball 0.1.20+38

## Correcciones
- Se corrige la mutación de listas inmutables en Telestrator: los puntos de cada trazo son snapshots inmutables y `extend` reemplaza el trazo con una copia nueva.
- `clip_edit_page.dart` genera una copia profunda y growable del JSON de trazos antes de enviarlo al canal nativo `trimAnnotate`.
- La Biblioteca elimina el PopupMenu de cada sesión y ofrece «Eliminar sesión» dentro del diálogo de edición, manteniendo el diálogo de confirmación existente.
- «Seleccionar todos» permanece visible en la barra de la sesión de clips.
- El reproductor añade 1.5x y 2.0x; el gesto horizontal sobre el vídeo solo realiza scrubbing. El cambio de clip queda reservado a las flechas en pantalla.

## Validación
No se ha ejecutado `flutter analyze` ni `flutter test` en este entorno porque no hay SDK Flutter/Dart disponible. Se añade una prueba de regresión para extender trazos a partir de listas inmutables.
