# VincereHandball Android app

This folder is the Flutter application package. Open **this folder** in Android Studio (not `app/android`).

From this directory:

```bash
flutter doctor
flutter pub get
flutter run
```

To build a debug APK:

```bash
flutter build apk --debug
```

The APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

The Flutter package is called `vincere_handball`. Its native Android application ID is `com.vincerehandball.mobile`.


Google Drive: consulta [`../GOOGLE_DRIVE_SETUP.md`](../GOOGLE_DRIVE_SETUP.md) para registrar OAuth, compilar con `GOOGLE_SERVER_CLIENT_ID` y probar las subidas desde el detalle de una sesión.


Para habilitar Google Drive desde Android Studio, define el ID OAuth web en `Run > Edit Configurations > Additional run args` como se explica en `../GOOGLE_DRIVE_SETUP.md`.
