# Corrección de compilación 0.1.1+4

## Causa

La pantalla de laboratorio (`app/lib/features/lab/spike_page.dart`) usa diez getters de `AppLocalizations`, pero esas diez claves no estaban presentes en los archivos fuente ARB. Los archivos Dart generados conservaban los getters, pero al ejecutar `flutter pub get` Flutter volvió a generar las localizaciones usando los ARB incompletos y dejó fuera dichos getters. Por eso el compilador informaba de `labEncodedFrames`, `labFrameGaps`, `labPlugged`, `labUnplugged` y las seis etiquetas de acciones térmicas como inexistentes.

## Solución

Se añadieron las diez claves a ambos archivos fuente:

- `app/l10n/app_es.arb`
- `app/l10n/app_en.arb`

Las clases Dart generadas ya contienen estas traducciones y ahora están sincronizadas con los ARB. Se incrementó `version` a `0.1.1+4`.

## Compilar en Windows

En Android Studio, abre la terminal dentro de `VincereHandball/app` y ejecuta:

```powershell
flutter clean
flutter pub get
flutter gen-l10n
flutter run -t lib/main.dart
```

Para generar un APK de depuración:

```powershell
flutter build apk --debug
```

El archivo se generará en `build/app/outputs/flutter-apk/app-debug.apk`.

## Mensajes del log que no son el error

- Los avisos sobre métodos restringidos de Java/Gradle son advertencias del entorno de compilación, no el motivo de este fallo.
- El aviso de `flutter_webrtc` sobre Kotlin Gradle Plugin es una advertencia de compatibilidad futura, no este error de compilación.
- `F/OIC_SRM_DOXM: UpdatePersistentStorage failed!` procede del firmware/dispositivo Samsung y no es el error Dart que detuvo la compilación.

## Validación disponible

- JSON de ambos ARB válido.
- 294 claves por idioma.
- Todas las claves de la clase `AppLocalizations` están presentes en ambos ARB.
- Los archivos Dart generados incluyen los diez getters.
- `minSdk` permanece en 27.

No se pudo ejecutar `flutter run` ni compilar un APK en el entorno de preparación, porque no dispone de Flutter ni Android SDK. La compilación final debe verificarse en el ordenador Windows del proyecto.
