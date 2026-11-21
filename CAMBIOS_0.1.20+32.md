# Cambios 0.1.20+32 (sobre 0.1.20+31)

## Correcciones de análisis estático

- `templates_page.dart`: importa la implementación compartida de `showTagDialog`.
- `profile_page.dart`: importa `flutter/foundation.dart` para usar `defaultTargetPlatform` y estructura el estado de carga con un bloque explícito.
- `export_preferences.dart`: elimina `mainAxisSize` de `Wrap`, parámetro que no existe en ese widget.
- `clip_edit_page.dart` y `youtube_live_page.dart`: importan `library_database.dart`, donde Drift genera `ClipsCompanion`.
- `clip_list.dart`: trata el resultado de `database.clip()` como `ClipRow` y usa sus campos directamente (`requestId`, `id`, `requestedAt`).
- `review_page_test.dart`: importa `dart:typed_data` para `Uint8List`.

## Warnings corregidos

- Elimina imports sin uso, una constante de tema sin uso, una aserción no necesaria y una comparación de nulidad imposible.
- Elimina código muerto y protege el uso de `BuildContext` tras operaciones asíncronas.
- Corrige estructuras `if/else` sin llaves y una interpolación redundante.

## Versión y alcance

- Versión Flutter: `0.1.20+32` (versionName `0.1.20`, versionCode `32`).
- No se han actualizado dependencias, cambiado los workflows, modificado el esquema Drift ni eliminado funcionalidades.
- El proyecto debe validarse en un entorno con Flutter mediante `flutter pub get`, `flutter analyze` y `flutter test`; este entorno de edición no dispone de Flutter/Dart para ejecutar esos comandos.
