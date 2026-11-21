# Política de actualizaciones y conservación de datos

VincereHandball debe actualizarse sobre la instalación existente; no se debe pedir al usuario que desinstale la versión anterior.

## Identidad Android estable

- `applicationId`: `com.vincerehandball.mobile` (no cambiar).
- `namespace`: `com.vincerehandball.mobile` (no cambiar salvo migración planificada).
- `minSdk`: 27 (no reducir ni elevar sin decisión explícita).
- `versionCode`: debe aumentar en cada APK de actualización.
- El APK de actualización debe firmarse con la misma clave que la instalación existente. Una firma distinta impide actualizar encima; no se debe resolver pidiendo desinstalar porque eso elimina los datos privados de la app.

## Datos locales

No borrar ni reinicializar `SharedPreferences`, Drift/SQLite, `filesDir`, `noBackupFilesDir` ni `getApplicationSupportDirectory()` durante una actualización. Las migraciones de base de datos deben ser incrementales, transaccionales y conservar registros y archivos. No reutilizar ni cambiar nombres de preferencias/rutas existentes sin migración explícita. No ejecutar `clear data`, `deleteDatabase` ni borrar directorios de sesiones durante el arranque o actualización.

## Verificación antes de distribuir

1. Instalar una versión anterior con sesiones, clips y perfil de prueba.
2. Instalar el APK nuevo encima, sin desinstalar.
3. Confirmar que el mismo `applicationId` y certificado de firma permiten la actualización.
4. Abrir Biblioteca y comprobar sesiones, clips, etiquetas, perfil, intros y conexión de Drive.
5. Solo publicar si las migraciones conservan los datos.

La conservación depende también de usar la misma clave de firma. Una build local firmada con debug no puede actualizar una instalación distribuida firmada con una clave release diferente.
