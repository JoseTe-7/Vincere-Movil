# Cambios 0.1.20+33 (sobre 0.1.20+32)

## Correcciones

- **Error crítico Android/Kotlin:** `StaticLayout.height` es una propiedad `Int`, no una función. Se corrigió la llamada en `ClipOverlayExporter.kt`, que impedía compilar `:app:compileReleaseKotlin`.
- **Warning Dart:** eliminado el import no utilizado de `google_drive_service.dart` en `profile_page.dart`.
- **Contexto asíncrono:** el flujo de exportación de la biblioteca comprueba `State.mounted` antes de usar `State.context` tras los `await`.

## Versión

- Versión Flutter: `0.1.20+33` (`versionName`: `0.1.20`; `versionCode`: `33`).
- No se han actualizado dependencias ni modificado la configuración de Android/iOS, los workflows o el esquema de base de datos.

## Validación

- Corrección estática del error Kotlin confirmado por el log.
- No se ha podido ejecutar `flutter analyze` ni `flutter build apk --release` en este entorno porque no dispone del SDK de Flutter/Dart ni del toolchain Android. Ejecutar ambas comprobaciones en el entorno local antes de publicar.
