# Cambios 0.1.20+31 (sobre 0.1.19+30; Android intacto)

## 1. flutter analyze
- Errores: `library_page.dart` (`Wrap(mainAxisSize)` → `Row`), conflicto `KeepAlive` con Flutter → clase renombrada a `AppKeepAlive` (`core/keep_alive.dart`, `background_tile.dart`, `viewer_keep_alive.dart`).
- `depend_on_referenced_packages`: `path` añadido a `app/pubspec.yaml`, `meta` a `replay_capture_android`.
- Imports sin usar/redundantes eliminados (`viewer_api`, `live_signaling`, `clip_store_io`, `review_page_test`, `background_tile`, `templates_page`, `clip_edit_page`, `youtube_live_page`, `viewer_providers`).
- `nsd_io.dart`: `return stop()` en `try` → `await stop(); return;`.
- `withOpacity` → `withValues(alpha:)`; `DropdownButtonFormField(value:)` → `initialValue:` (teams, YouTube).
- `use_build_context_synchronously`: comprobación `mounted` antes de abrir el selector de Drive en `library_page.dart`.
- Paréntesis innecesarios y variable `http` que ocultaba el prefijo del import (`server_controller`, `viewer_providers`).
No se pudo ejecutar `flutter analyze` en el entorno de trabajo (sin SDK de Flutter): ver nota en el chat.

## 2. iOS
- `app/ios/` generado desde la plantilla oficial de Flutter 3.44.1 (misma revisión que `.metadata`), con iconos de la marca, bundle `com.vincerehandball.mobile`, iOS 15.0.
- `Info.plist`: cámara, micrófono, fotos (leer y añadir), red local, `NSBonjourServices`, `UIBackgroundModes=audio`, Google (`GIDClientID`, `GIDServerClientID`, `CFBundleURLTypes`), cifrado exento.
- `Podfile`: `platform :ios, '15.0'`, macros de `permission_handler` (cámara, micrófono, fotos).
- `AppDelegate.swift`: miniaturas, unir clips, audio en segundo plano.
- Dart: `Capabilities.nativeIos`, `canUseYoutube`, menús/rutas ocultan Cámara y YouTube donde no existen, QR en iOS, `AppKeepAlive` iOS.

## 3. GitHub
- `.github/workflows/ios-build.yml`, `.gitignore` completo, `IOS_SETUP.md`, `GOOGLE_DRIVE_SETUP.md §8`.
