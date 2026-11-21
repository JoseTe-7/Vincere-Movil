# VincereHandball en iOS (compilar sin Mac con GitHub Actions)

## Qué funciona en iPhone/iPad
La app de iOS es el **rol Visor** (entrenador): conectar con la cámara por red local (Bonjour/QR/código) o por internet (relay), vídeo en directo (WebRTC), guardar clips, Biblioteca, reproducción, compartir, guardar en Fotos, unir clips en un vídeo, equipos y Google Drive.
**Sigue siendo solo Android:** el rol Cámara (Camera2/MediaCodec), la edición de clips con dibujo, las intros/rótulos grabados en el vídeo exportado (en iOS se exporta el clip original) y la sección YouTube. Esas opciones no aparecen en iOS.

## Segundo plano en iOS
iOS no permite servicios en primer plano como Android. Mientras hay una cámara conectada, la app mantiene una sesión de audio silenciosa (`UIBackgroundModes: audio`), que es lo que permite seguir activa con la pantalla bloqueada. Aparece el indicador de audio del sistema. No se declaran `voip`, `fetch` ni `processing`: `voip` exige PushKit y Apple rechaza apps que lo declaran sin ser VoIP, y `fetch/processing` son tareas puntuales que no mantienen un enlace en tiempo real.

## Pasos manuales en GitHub
1. Sube el contenido de la carpeta del ZIP a un repositorio (`git init`, `git add .`, `git commit`, `git push`). Flutter está en `app/`; la raíz es un workspace de Dart.
2. (Opcional) Settings → Secrets and variables → Actions → **Variables**: `GOOGLE_IOS_CLIENT_ID`, `GOOGLE_SERVER_CLIENT_ID`, `RELAY_URL`.
3. Actions → **iOS build (unsigned IPA)** → *Run workflow*. Al terminar, descarga el artifact `VincereHandball-iOS-unsigned` (contiene `VincereHandball-iOS-unsigned.ipa`).
4. El IPA no está firmado: no se instala tal cual en un iPhone. Opciones: firmarlo con tu cuenta de Apple Developer (Sideloadly/AltStore para pruebas personales, o activar la sección TestFlight comentada al final de `ios-build.yml`).

## Pasos manuales en Apple (solo para firmar/TestFlight)
Cuenta Apple Developer, App ID `com.vincerehandball.mobile`, certificado de distribución + perfil, clave de API de App Store Connect. Los secretos necesarios están listados en el propio workflow.

## Versión mínima: iOS 15.0
Fijada en `app/ios/Podfile` y en el proyecto de Xcode. Es la mínima que admiten a la vez WebRTC, Google Sign-In y el escáner QR de las versiones usadas.
