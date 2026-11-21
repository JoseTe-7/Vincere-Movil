# Cambios 0.1.19+30 (sobre 0.1.19+29 con compatibilidad API 27–29)

Se mantienen todos los arreglos de compatibilidad Android 8.1–10 (ver `CAMBIOS_compatibilidad_API27-29.md`).

## 1. Google Drive con usuarios externos
`google_drive_service.dart`, `profile_page.dart`, `core/app_info.dart`, `AppDiagnostics.kt`, `MainActivity.kt`, scripts de compilación (`tool/`, `scripts/`), `.github/workflows/release.yml`, `app/dart_defines.example.json`, `GOOGLE_DRIVE_SETUP.md §7`.
Ver §7 de `GOOGLE_DRIVE_SETUP.md`.

## 2. Segundo plano
`ViewerKeepAliveService.kt` (servicio en primer plano `mediaPlayback`, WakeLock parcial, WifiLock), `MainActivity.kt`, `AndroidManifest.xml` (WAKE_LOCK, FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK, ACCESS_NETWORK_STATE), `CaptureService.kt` (locks también en la cámara), `core/keep_alive.dart`, `viewer/viewer_keep_alive.dart`, `settings/background_tile.dart`. Al volver a primer plano el enlace se reintenta al instante.

## 3. Conexión por internet
- Nuevo `relay/` (Node + `ws`, único añadido de dependencias; ninguna nueva en `pubspec.yaml`).
- `packages/replay_protocol/lib/src/tunnel.dart`: protocolo del túnel (peticiones, WebSocket, control de flujo).
- `app/lib/features/remote/*`: agente de la cámara, cliente del túnel, `RoutingHttpClient`, proveedores, UI (`remote_access_ui.dart`), ICE nativo.
- `server/*`: `ServerPlatform.startRelay`, estado/QR con sala y relay, ICE a nativo.
- `viewer/*`: conexión por QR (LAN primero, relay si no responde) y por código; ICE para WebRTC.
- Nativo: `LiveStreamer.kt` + canal `vincerehandball/live_ice` (STUN/TURN en la cámara).
- Guía: `RELAY_SETUP.md`.
