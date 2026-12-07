# VincereHandball en iOS (compilación con GitHub Actions)

## Estado funcional de iOS

iOS tiene una implementación nativa AVFoundation para las operaciones de vídeo del rol **Visor**. No se debe ocultar esta distinción: la app comparte Biblioteca, reproducción, conexión con una cámara Android, Google Drive y exportación de clips, pero no todas las capacidades del rol Cámara de Android están disponibles en iPhone.

### Funciones disponibles en iPhone/iPad

- Conectar como **Visor** a una cámara compatible en la misma red (Bonjour, QR o código) o mediante Relay cuando el club haya desplegado el servicio.
- Ver el directo, descargar los clips y gestionar la Biblioteca y los equipos.
- Recortar un clip y añadir anotaciones/dibujos.
- Exportar con opciones personalizadas: vídeos de introducción, título, etiquetas y diapositiva de notas de cinco segundos antes o después del clip.
- Unir varios clips, generar un ZIP, compartirlos y guardarlos en Fotos.
- Usar Google Drive cuando se configuren los clientes OAuth de iOS y web.

La exportación personalizada, el recorte/anotación y la unión se ejecutan mediante `AVFoundation` en `app/ios/Runner/ClipMedia.swift`; no dependen de los exportadores Android/Media3.

### Funciones que siguen siendo específicas de Android

- El rol **Cámara** que captura y graba una sesión: depende del servicio de captura Android y de Camera2/MediaCodec.
- Herramientas de descarga/extracción de vídeos de YouTube y YouTube Live: dependen de los componentes nativos Android incluidos en la aplicación.
- Cambiar los ajustes nativos de la cámara remota desde el visor iOS.

Estas opciones permanecen deshabilitadas en iOS para evitar botones que terminarían en una operación no implementada. Para tener paridad real hay que desarrollar y probar los equivalentes iOS (captura AVFoundation, grabación persistente y cliente de YouTube compatible), no basta con cambiar los indicadores de capacidades.

## Segundo plano en iOS

iOS no dispone del servicio Android `foregroundService` ni permite garantizar que cualquier proceso siga ejecutándose indefinidamente. El visor utiliza una sesión de audio silenciosa y `UIBackgroundModes: audio` para intentar mantener la conexión mientras la pantalla está bloqueada. iOS puede suspender o limitar la app y Apple puede revisar el uso de este modo; por tanto, no se debe considerar una garantía de grabación/captura en segundo plano.

## Compilar con GitHub Actions

El workflow es `.github/workflows/ios-build.yml`. Se ejecuta al hacer `push` a `main` o manualmente desde **Actions → iOS build (unsigned IPA) → Run workflow**. Primero obtiene dependencias y analiza el workspace; después compila en un runner macOS y publica el artefacto `VincereHandball-iOS-unsigned`.

El resultado es un **IPA sin firma**. Sirve para comprobar que el proyecto compila y descargar el paquete, pero no se puede instalar directamente en un iPhone ni subir directamente a TestFlight. Para distribuirlo hay que añadir la firma de Apple (ver `GUIA_GITHUB_ACTIONS_IOS_PASO_A_PASO.md`).

## Google Drive en iOS

1. En [Google Cloud → Clients](https://console.cloud.google.com/auth/clients) crea un cliente OAuth de tipo **iOS** con el Bundle ID `com.vincerehandball.mobile`.
2. Copia el ID completo del cliente iOS (`…apps.googleusercontent.com`). No hace falta `GoogleService-Info.plist` para esta integración.
3. En GitHub, entra en **Settings → Secrets and variables → Actions → Variables** y crea:
   - `GOOGLE_IOS_CLIENT_ID`: ID del cliente OAuth iOS.
   - `GOOGLE_SERVER_CLIENT_ID`: ID del cliente OAuth de tipo **Web** que ya utiliza la app para Drive.
4. Ambos clientes deben pertenecer al mismo proyecto de Google Cloud. Activa Google Drive API y añade las cuentas que probarán la app como usuarios de prueba de la pantalla de consentimiento OAuth.
5. El workflow genera `app/ios/Flutter/Google.xcconfig` en cada compilación. Sin variables, la compilación sigue pudiendo completarse, pero Google Sign-In/Drive no quedará configurado.

No subas `GoogleService-Info.plist`, certificados ni claves privadas al repositorio público. Los IDs OAuth usados por el workflow son variables de configuración, no contraseñas; los materiales de firma Apple sí deben almacenarse como secretos.

## Requisitos

- Deployment target de iOS: **15.0**, fijado en `app/ios/Podfile` y el proyecto Xcode.
- Bundle ID: `com.vincerehandball.mobile`.
- El repositorio debe conservar la carpeta `.github/workflows/` al subirlo a GitHub.
