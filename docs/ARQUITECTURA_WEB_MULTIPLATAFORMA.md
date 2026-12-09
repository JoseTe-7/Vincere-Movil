# Arquitectura Web / Escritorio multiplataforma: informe de viabilidad

Estado: informe sobre el código actual. Esfuerzos orientativos; lo no verificado en el repo va marcado «verificar».

## 1. Resumen
- **Viable con trabajo acotado.** La app ya compila a web (`flutter build web` en `tool/build_apk.sh`); la cámara Android sirve ese bundle como «Viewer web» reducido (SPEC §6, D2, D15).
- Existe un patrón sólido de **fachadas con importación condicional** (~16).
- **No existe:** carpetas `windows/`, `macos/`, `linux/`; renderizado de vídeo distinto de Media3/AVFoundation; biblioteca persistente en web; layout de escritorio.
- **Recomendación:** web y escritorio como rol analista/Viewer, no como cámara.

## 2. Estado verificado
- `Capabilities.web`: sin captura, galería, compartir, biblioteca persistente, NSD ni YouTube; `canEditClips: true` contradice SPEC D15 (el editor usa `dart:io` y `MethodChannel('instant_replay/export')`). Verificar la puerta de UI.
- Escritorio cae en la configuración web (`Capabilities.current`).
- Drift en web: `library_connection_web.dart` lanza `UnsupportedError`.
- `router.dart`: rutas planas sin `ShellRoute`. Un único umbral ancho (`settings_page.dart`, 840).
- Atajos: solo `quick_tag_pad.dart` usa `HardwareKeyboard`.

## 3. Importación condicional
Estilo A (`x_io.dart if (dart.library.js_interop) x_web.dart`) y estilo B (`x_stub.dart if (dart.library.io) x_io.dart`). En escritorio ambos eligen la implementación io, que asume Android (MethodChannels) → `MissingPluginException`. **Recomendación:** la compilación condicional solo decide web/no-web; Android/iOS/escritorio se decide en ejecución con interfaces inyectadas (Riverpod). Pantallas que importan `dart:io` sin fachada: library_page, presentation_page, clip_edit_page, clip_export_actions, export_*, dossier_export, google_drive_service, camera_server, youtube_*.

## 4. Dependencias nativas
| Dependencia | Web | Escritorio | Acción |
|---|---|---|---|
| Media3 / AVFoundation (exportación) | No | No / macOS parcial | `ClipRenderer` por plataforma |
| MethodChannels (`instant_replay/export`, clip_thumbnail, youtube_live, live_ice, keepalive, app_info, web_bundle, device) | Fallan | Fallan | Tras interfaz, nunca desde pantallas |
| `replay_capture_android` (Camera2) | No | No | Solo rol Cámara |
| `dart:io` | Compila, falla al usar | Sí | Interfaces de almacenamiento |
| Drift | No hoy | Sí | `drift_flutter` WASM en web (verificar) |
| `video_player` | Sí | Windows/Linux no oficial (verificar) | `PlayerPlatform` ya existe |
| `flutter_webrtc`, `bonsoir`, `mobile_scanner` | Parcial | Verificar | `DiscoveryService`, pegar código/QR |
| `permission_handler`, `gal` | No | Parcial | Descarga/carpeta |
| Google Drive OAuth (`google_sign_in ^7`) | Flujo web propio (verificar) | Loopback/PKCE | `AuthProvider` |
| `shelf*` | n/a | Innecesario | Solo rol Cámara |

## 5. Platform Abstractions
Interfaces Dart puras, inyectadas con Riverpod, con implementación fake para tests: `ClipRenderer` (trim/trimAnnotate/overlay/concat/thumbnail), `ClipStorage`, `SidecarStore` (IndexedDB en web), `LibraryDatabaseFactory`, `PlayerPlatform`, `DiscoveryService`, `QrScanner`, `MediaExportSink`, `AuthProvider`/`CloudStorage`, `KeepAwake`/`AppInfo`, `ShortcutRegistry`. `Capabilities` pasa a indicadores por funcionalidad (`canRenderClips`, `hasKeyboard`, `hasFileSystem`).

`ClipRenderer`: Android Media3 (existente); iOS/macOS AVFoundation; Windows/Linux FFmpeg externo (licencia/empaquetado); Web WebCodecs o servicio (ffmpeg.wasm requiere COOP/COEP y contexto seguro; `http://<ip>` de la cámara no lo es).

## 6. Puntos de ruptura responsivos
| Ancho | Clase | Comportamiento |
|---|---|---|
| < 600 | Compacto | Móvil actual |
| 600–899 | Medio | Tabletas sin barra lateral |
| **≥ 900** | Expandido | Barra lateral permanente; reproductor + botonera lado a lado |
| ≥ 1280 | Amplio | Navegación + reproductor/capas + botonera/lista |

Constante única `Breakpoints` (migrar el 840 de ajustes). Atajos globales (`Shortcuts`/`Actions`): Espacio play/pausa, ←/→ fotograma, Shift+←/→ ±1 s, Ctrl/Cmd+Z deshacer, `[`/`]` ventana, Supr borrar capa, Esc salir de Pintar. Sin conflicto con `QuickTagPad` (teclas de carácter) y con guardas de campo de texto/modal.

## 7. Hoja de ruta
- **Fase 0 (1–2 PS):** CI `build web` + `analyze`; unificar condicionales; sacar MethodChannels de pantallas; corregir `canEditClips` en web.
- **Fase 1 (2–3 PS):** `Breakpoints`, shell responsive ≥ 900 px, lado a lado, `ShortcutRegistry` (beneficia a tabletas).
- **Fase 2 (4–6 PS):** analista web: Drift WASM, sidecars IndexedDB, importar vídeo, telestrator temporal; exportación web es el mayor riesgo.
- **Fase 3 (4–8 PS):** escritorio Windows/macOS (reproductor, FFmpeg, OAuth loopback, mDNS).
- **Fase 4 (2–4 PS):** extraer módulos Dart puros para la app mayor.

## 8. Riesgos
Exportación en web (alto); contradicción SPEC D15 vs `canEditClips` (medio); paridad iOS (`overlay` ignora dibujos); paquetes de terceros en escritorio (spike 2–3 días); regresiones de layout móvil; conflictos de atajos.

## 9. Criterios de aceptación
`build web` y `analyze` en CI; pantallas sin `dart:io`/MethodChannel directos; ≥ 900 px barra lateral y panel lado a lado, < 900 px idéntico al actual; atajos sin interferir con `QuickTagPad`; fakes por interfaz; modelos sin Flutter/Riverpod/Drift.
