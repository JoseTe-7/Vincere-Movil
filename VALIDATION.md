## 0.1.8+13 — correcciones de clips y empaquetado Android

- Eliminada la declaración explícita `android:extractNativeLibs` del manifiesto principal; el empaquetado nativo se configura mediante `packaging.jniLibs.useLegacyPackaging` en `app/android/app/build.gradle.kts`.
- `libpython.zip.so` queda excluido del proceso de NDK strip con `keepDebugSymbols`, ya que es un contenedor ZIP de Python y no código ELF.
- La generación de miniaturas valida el JPEG en caché, prueba varios tiempos del MP4 y dispone de un segundo camino de decodificación con `MediaExtractor`/`MediaCodec` para MP4 fragmentados.
- Las miniaturas se solicitan desde el proveedor usado por la lista de clips y desde las tarjetas de la biblioteca.
- El nombre del clip se muestra arriba a la derecha y la etiqueta asignada arriba a la izquierda, tanto en la lista de clips como en las vistas de biblioteca en cuadrícula y lista.
- **Pendiente de validación en Windows/SM-T580:** este entorno no dispone de Flutter/Dart ni de Android SDK/Gradle; no se ha ejecutado `flutter analyze`, `flutter test` ni `assembleDebug`.

## 0.1.6+10 — menú, biblioteca y ciclo de vida de formularios

- Corregido el enrutamiento inicial para que `/` permanezca en el menú independientemente del rol guardado; la selección sigue abriendo explícitamente `/camera` o `/viewer`.
- Añadida la ruta `/library` y el botón localizado «Biblioteca de clips» en el menú Android; el botón y la ruta quedan desactivados donde no existe biblioteca persistente (por ejemplo, web).
- Reducido el asset de marca mostrado en el menú a 58 × 58 px; el menú usa el fondo transparente del `Scaffold` para que el `Container` con degradado sea el fondo visible.
- Los cuadros de alta/edición de nombres y formularios ya no mantienen `TextEditingController` en el estado del método asíncrono ni lo liberan al resolverse inmediatamente el `Future` de `showDialog`. El estado del texto usa `initialValue` y `onChanged` y queda bajo el ciclo de vida de los campos del diálogo.
- Pruebas de widget actualizadas para el comportamiento de menú persistente y alta de categorías/ejercicios.
- **Pendiente de ejecución:** este entorno no contiene Flutter/Dart ni Android SDK. Se debe ejecutar `flutter gen-l10n`, `flutter analyze`, `flutter test` y `flutter build apk --debug` desde `app/` en el equipo de desarrollo; después comprobar arranque, gradiente, acceso a biblioteca y altas en Samsung SM-T580 / Android 8.1.

# Validation status — VincereHandball Android 0.1.1+2

## Android API 27 compatibility changes in this release

- Set the app and `replay_capture_android` library `minSdk` to 27.
- API 27: Camera2 uses the deprecated-but-supported `createCaptureSession(List<Surface>, ...)` overload.
- API 28: uses `SessionConfiguration`, without calling the API 29 support-query method.
- API 29+: keeps `isSessionConfigurationSupported`, MediaStore pending items and thermal status monitoring.
- API 27/28: saves session recordings to the public `Movies/VincereHandball` directory and indexes completed files with MediaScanner; `READ_EXTERNAL_STORAGE` and `WRITE_EXTERNAL_STORAGE` are requested at runtime and capped at API 28 in the manifest.
- API 27/28: thermal-status monitoring is disabled because the public thermal status API begins at API 29.
- Omit `MediaFormat.KEY_MAX_B_FRAMES` on API 27/28; it was added in API 29.
- New installs default to Spanish; choosing System is stored separately so it follows the device locale after restart.
- Localized the capture state and the Android Studio debug lab.

## Completed in this workspace

- Checked the Android application ID (`com.vincerehandball.mobile`) against the Kotlin `MainActivity` package and directory.
- Checked the Flutter package name (`vincere_handball`) and updated Dart package imports.
- Checked that the Camera advertiser and Viewer discoverer use the same `_vincerehandball._tcp` local service type.
- Checked Spanish and English ARB files are valid JSON.
- Checked Android manifest and resource XML files are well-formed.
- Checked that the brand asset files exist and that launcher, adaptive icon, splash and web icon resources have been replaced.
- Updated test expectations for the app title, notifications, clip filenames, templates and local service type.
- Preserved the existing Android/Kotlin capture implementation and Flutter↔native MethodChannel identifiers.

## Not run here

Flutter, Dart and the Android SDK are not installed in this build environment. Therefore `flutter pub get`, `flutter analyze`, `flutter test`, Gradle compilation and installation on a physical Android device have **not** been run here. Do not treat the APK as built or device-tested.

## Recommended checks on a development computer

From `app/` run:

```bash
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Then install `app/build/app/outputs/flutter-apk/app-debug.apk` on an Android 8.1 (API 27)+ device and test Camera ↔ Viewer on the same Wi-Fi network.

On API 27, explicitly test both runtime permission prompts (camera and storage), capture start, a 10-second replay, full-session recording, finishing a recording, and confirming that the MP4 appears in the `Movies/VincereHandball` gallery folder.


## 0.1.5+9 — fase 1 de biblioteca avanzada

- Añadidas cuadrícula/lista, búsqueda y ordenación para los clips de cada sesión.
- Añadida generación de miniaturas Android con `MediaMetadataRetriever` (API 27+), guardadas como `<video>.thumb.jpg`.
- El borrado confirmado incluye miniaturas y conserva el registro de la biblioteca si no se pueden apartar los archivos.
- No se modifica el esquema Drift: los clips existentes conservan sus IDs y rutas.
- Validación de compilación Flutter/Gradle pendiente de ejecutarse en un entorno con Flutter/Dart instalado; validar también en Samsung SM-T580 (Android 8.1).
