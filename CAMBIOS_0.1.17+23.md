# Cambios 0.1.17+23

## Menú y estilo
- Fondo degradado azul común como fondo base de la aplicación.
- Scaffold y AppBar usan fondo transparente para dejar visible el degradado.
- Menú global de navegación (tres puntos) accesible sobre las pantallas principales.
- Accesos directos al menú principal, cámara, repetición, YouTube, biblioteca, equipos y perfil.

## YouTube
- La sección y las pantallas de YouTube dejan visible el degradado azul del proyecto.
- La descarga de vídeos terminados usa un selector de formatos menos restrictivo, clientes alternativos de YouTube y soporte de emisiones archivadas para evitar el error de evento finalizado en casos compatibles.

## Biblioteca y exportación
- Se puede configurar un vídeo de intro por etiqueta/jugador desde las acciones de exportación.
- Los archivos elegidos se copian al almacenamiento privado persistente de la app.
- Las intros asignadas a las etiquetas del clip se concatenan antes del clip al exportar.
- Sin intro asignada, se mantiene la exportación anterior.
- Si una intro seleccionada no se puede procesar, se informa del fallo en vez de exportar silenciosamente el clip sin ella.

## Validación
- ZIP comprobado con `unzip -t`.
- No se pudo ejecutar `flutter analyze`, `flutter test` ni build Android en este entorno porque no hay Flutter/Dart SDK.
- La composición de vídeo con intros debe validarse en dispositivo Android antes de distribuir el APK.
