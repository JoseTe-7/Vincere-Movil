# VincereHandball

**Repetición instantánea para partidos y entrenamientos de balonmano.**

La aplicación conserva el flujo Android de cámara y visor y añade un rol Visor para iOS con exportación nativa de clips: captura continua, búfer retrospectivo, guardado rápido de jugadas, transmisión local, emparejamiento por QR, revisión a cámara lenta, etiquetas y biblioteca. La aplicación se presenta ahora con la identidad visual y el nombre de **VincereHandball**.

## Modos de uso

- **Cámara:** este móvil o tablet graba el partido y mantiene el búfer de repetición. Puede mostrar un QR o una dirección para que otros dispositivos se conecten.
- **Visor:** este dispositivo se conecta a una cámara VincereHandball de la misma red Wi-Fi para ver el directo, pedir clips, revisarlos, etiquetarlos y guardarlos.

No necesita Internet durante el uso local. Ambos dispositivos deben estar en la misma red Wi-Fi o conectados mediante un punto de acceso.

## Abrir en Android Studio

1. Instala Flutter estable y Android Studio con el SDK de Android.
2. Abre en Android Studio la carpeta `VincereHandball/app` (es la carpeta que contiene el `pubspec.yaml` de Flutter).
3. En la terminal de Android Studio ejecuta `flutter doctor` y resuelve los avisos de Android.
4. En la terminal, sitúate dentro de `app` y ejecuta `flutter pub get`.
5. Abre la carpeta `app` como proyecto Flutter o configura `app/lib/main.dart` como punto de ejecución.
6. Conecta un dispositivo Android con depuración USB o crea un emulador. Para una tablet Android 8.1 (API 27), acepta los permisos de cámara y almacenamiento cuando Android los solicite.
7. Ejecuta la configuración `main.dart`.

Para generar un APK de depuración, desde `app` ejecuta. Para probar Google Drive, añade también el argumento `--dart-define=GOOGLE_SERVER_CLIENT_ID=TU_ID_CLIENTE_WEB`, como se explica en `GOOGLE_DRIVE_SETUP.md`:

```bash
flutter build apk --debug
```

El APK se crea en `app/build/app/outputs/flutter-apk/app-debug.apk`.

## Identidad y paquete

- Nombre visible: `VincereHandball`.
- Identificador Android: `com.vincerehandball.mobile`.
- Versión de esta entrega: `0.1.20+36`.
- Android mínimo: `minSdk 27` (Android 8.1).
- Servicio local de descubrimiento: `_vincerehandball._tcp`.
- Los canales MethodChannel existentes se conservan; las nuevas operaciones nativas se añaden sin sustituir las anteriores.

## Alcance de esta edición

Esta entrega combina la aplicación Android original reidentificada con la primera gestión deportiva local: equipos, jugadores y dorsales guardados en la tablet. No incorpora el motor Python de escritorio ni sincronización PC/Android; esos módulos se integrarán por fases posteriores.

## Procedencia y licencia

La base técnica procede de **InstantReplay**, creado por Guille Franco. Se conserva el código y los avisos de licencia Apache-2.0 del proyecto original. Consulta `LICENSE` y `NOTICE` antes de redistribuir o publicar. Las modificaciones de marca de esta edición se documentan en `REBRANDING.md`.

## Compatibilidad Android 8.1 (API 27)

La app declara `minSdk 27`. En Android 8.1 y Android 9 se utilizan rutas compatibles con versiones anteriores:

- Camera2 usa `createCaptureSession(...)` en lugar de la API `SessionConfiguration` no disponible en API 27.
- La monitorización térmica avanzada no está disponible; la app conserva las estadísticas de batería y no aplica degradación automática por temperatura.
- Los vídeos se escriben en `Movies/VincereHandball` y se publican en la galería al terminar. Para esta ruta Android solicita también el permisos de lectura y escritura del almacenamiento.
- Desde Android 10 (API 29) se mantiene el almacenamiento MediaStore con permisos de almacenamiento no necesarios para los vídeos creados por la app.

El proyecto está preparado para API 27, pero esta entrega todavía necesita compilarse e instalarse en una tablet API 27 para validar el comportamiento real de la cámara y del codificador de ese dispositivo.


## iOS y GitHub Actions

La compilación para iOS se ejecuta en GitHub Actions desde `.github/workflows/ios-build.yml`. La app iOS funciona como Visor y permite recortar/anotar clips y exportar intros, etiquetas, títulos, notas, ZIP y vídeos unificados mediante AVFoundation. El rol Cámara y las herramientas YouTube siguen siendo específicos de Android porque requieren implementaciones nativas iOS equivalentes.

Consulta [IOS_SETUP.md](IOS_SETUP.md) para el alcance y las limitaciones de iOS y [GUIA_GITHUB_ACTIONS_IOS_PASO_A_PASO.md](GUIA_GITHUB_ACTIONS_IOS_PASO_A_PASO.md) para subir el proyecto a GitHub, compilar y descargar el IPA sin firma.

## Compilar tras actualizar traducciones

Abre la terminal de Android Studio en la carpeta `app` (la que contiene `pubspec.yaml`, `lib` y `l10n`) y ejecuta:

```powershell
flutter clean
flutter pub get
flutter gen-l10n
flutter run -t lib/main.dart
```

Las traducciones fuente están en `app/l10n/app_es.arb` y `app/l10n/app_en.arb`. No edites manualmente los archivos generados de `app/lib/l10n/`: se regeneran con `flutter gen-l10n`.

## Compilación en Windows

Esta entrega desactiva la compilación incremental Kotlin para evitar errores de rutas entre unidades (proyecto en D: y caché Pub en C:). Consulta `FIX_BUILD_0.1.1+5.md` si la compilación sigue fallando.


### Directos de YouTube en Android

La versión 0.1.8+13 incorpora una pantalla para conectar el enlace público de un directo y guardar clips retrospectivos o manuales en la biblioteca. También corrige el empaquetado Android de Python, mejora la extracción de miniaturas MP4 y muestra título y etiquetas superpuestos en las vistas de clips. Consulta [YOUTUBE_LIVE_ANDROID.md](YOUTUBE_LIVE_ANDROID.md) para los pasos de uso, requisitos y limitaciones de extracción/licencia.


## 0.1.12+17

Incluye navegación horizontal entre clips de la lista visible y un editor no destructivo para recortar y dibujar anotaciones sobre una copia nueva. Para Google Drive, configura el `GOOGLE_SERVER_CLIENT_ID` tal como se describe en `GOOGLE_DRIVE_SETUP.md`.
