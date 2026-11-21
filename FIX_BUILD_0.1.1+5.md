# Corrección de compilación 0.1.1+5 (Windows / Kotlin)

## Qué indica el registro

El error ya no es de Dart ni de las traducciones. Kotlin falla al cerrar sus cachés incrementales porque intenta convertir a una ruta relativa un archivo ubicado en `C:\Users\...\Pub\Cache` respecto al proyecto situado en `D:\...`. Windows no permite calcular esa ruta relativa entre raíces de unidad distintas.

Los módulos que fallaban (`device_info_plus`, `flutter_webrtc` y `bonsoir_android`) son plugins Android compilados por Kotlin; el mismo problema de rutas les afecta.

## Cambio aplicado

En `app/android/gradle.properties` se añadieron:

```properties
kotlin.incremental=false
kotlin.compiler.execution.strategy=in-process
```

Esto desactiva la escritura de cachés de compilación incremental Kotlin y evita usar un daemon Kotlin separado. La compilación puede tardar algo más, pero no cambia la lógica de la aplicación ni su `minSdk 27`.

## Cómo probar en Windows

1. Cierra Android Studio.
2. Descomprime esta versión en una carpeta nueva.
3. Abre `VincereHandball/app` en Android Studio.
4. Abre Terminal y ejecuta:

```powershell
flutter clean
flutter pub get
flutter gen-l10n
flutter run -t lib/main.dart
```

Si Android Studio conserva procesos Gradle antiguos, usa **File > Invalidate Caches / Restart > Invalidate and Restart** y repite los comandos.

## Alternativa adicional si el fallo persiste

Mueve el caché Pub a la misma unidad que el proyecto. En PowerShell:

```powershell
[Environment]::SetEnvironmentVariable('PUB_CACHE', 'D:\FlutterPubCache', 'User')
```

Después cierra y vuelve a abrir Android Studio para que herede la nueva variable, y ejecuta `flutter pub get` otra vez. Esto volverá a descargar las dependencias en D:. No es necesario hacerlo normalmente con la solución incluida, pero elimina también la diferencia de unidades.

## Advertencias que no causaban este fallo

- `53 packages have newer versions`: aviso informativo de Pub.
- `flutter_webrtc` sobre Kotlin Gradle Plugin: aviso de migración futura del plugin.
- `System::load`: aviso de Java/Gradle.
- `F/OIC_SRM_DOXM`: mensaje del dispositivo Samsung.

No se ha afirmado que el APK esté compilado aquí: la validación final debe realizarse en el equipo Windows con Flutter y Android SDK.
