# VincereHandball Android 0.1.4+8 — categorías y catálogo de ejercicios

## Gestión deportiva local

- Categorías de jugadores independientes para cada equipo: crear, renombrar y eliminar.
- Los jugadores se pueden asignar a una categoría desde el formulario de edición.
- Dorsales de 0 a 99; se mantiene la comprobación de dorsales duplicados por equipo.
- Categorías de ejercicios independientes para cada equipo.
- Catálogo de ejercicios: crear, editar, eliminar y asignar a una categoría.
- El catálogo inicial de cada equipo nuevo coincide con el de la grabadora de escritorio: «Lanzamiento en apoyo», «Lanzamiento en suspensión», «Finta y lanzamiento», «Contraataque» y «Siete metros».
- Los datos continúan guardándose en la tablet mediante SharedPreferences; no dependen de Internet.

## Compatibilidad de datos existentes

Al abrir esta versión, los equipos creados con la estructura anterior se migran automáticamente. Se conserva el nombre del equipo, cada jugador y su dorsal. Los jugadores anteriores quedan inicialmente dentro de «Jugadores» y se incorpora el catálogo inicial de ejercicios si el equipo no tenía catálogo guardado.

Eliminar una categoría no elimina jugadores ni ejercicios: los elementos asociados pasan a «Sin categoría».

## Reproductor

- Contador de fotograma actual y total de fotogramas del clip.
- Botones para retroceder y avanzar 1, 5 o 10 fotogramas.
- La navegación usa los tiempos reales de fotograma del MP4 cuando se pueden leer; en los clips sin esa información se mantiene la cuadrícula de respaldo de 30 FPS.

## Cámara y validación

Los archivos de captura de cámara, búfer retrospectivo, servidor, señalización y almacenamiento de clips no se han modificado en esta versión. Se conserva `minSdk 27`.

Este entorno de trabajo no dispone de Flutter/Dart, por lo que no se ha podido ejecutar `flutter analyze`, los tests Flutter ni compilar el APK. Antes de instalar en la tablet, ejecutar desde `VincereHandball/app`:

```powershell
D:\Flutter\flutter\bin\flutter.bat pub get
D:\Flutter\flutter\bin\flutter.bat test
D:\Flutter\flutter\bin\flutter.bat build apk
```

El APK de salida estará en `app/build/app/outputs/flutter-apk/app-release.apk` o `app-debug.apk`, según el comando utilizado.
