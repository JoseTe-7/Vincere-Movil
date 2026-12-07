# VincereHandball 0.1.20+35 — corrección de exportación

## Correcciones

- Corregido el error de sintaxis de `settings_providers.dart` (`Expected to find ']'`).
- Corregidos los parámetros `accent` de las tarjetas en `youtube_section_page.dart` (`undefined_named_parameter` y `final_not_initialized_constructor`).
- El exportador por lotes valida existencia y compatibilidad de los formatos de entrada antes de crear el `MediaMuxer`. Si los clips mezclan códecs, perfiles, resoluciones, datos CSD o rotaciones incompatibles, devuelve un error controlado en vez de alimentar el muxer nativo con formatos distintos.
- Valida los argumentos del canal `instant_replay/export` antes de iniciar la tarea nativa.
- Añade manejo `try/catch/finally` en la interfaz para que una excepción inesperada no deje la pantalla bloqueada en estado de exportación.
- Añade `debugPrint` y registros nativos para conservar información diagnóstica de los fallos de exportación.

## Alcance

No se ha cambiado la configuración de grabación, la captura, el almacenamiento de clips, Google Drive, los overlays ni el contenido del archivo original. La concatenación compatible mantiene la ruta de copia de muestras sin recodificación.

## Validación

Los errores indicados por el log de `flutter analyze` se han corregido en el código fuente. Este entorno no dispone de Flutter ni Dart, por lo que no se ha podido ejecutar `flutter analyze`, `flutter test` ni compilar Android/iOS.
