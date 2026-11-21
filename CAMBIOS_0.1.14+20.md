# VincereHandball 0.1.14+20

## YouTube Release
- Se incorporan reglas R8/ProGuard para conservar `com.yausername.**` y `org.apache.commons.compress.archivers.zip.**`, paquetes que el runtime de yt-dlp utiliza durante la inicialización y extracción.
- Se activa minificación en Release para aplicar estas reglas de forma reproducible y se propagan las reglas de consumidor desde el plugin Android local.
- No se modifica el flujo de conexión, extracción, recorte por cuadrantes, reproducción ni grabación.

La corrección sigue la recomendación publicada en el issue #284 del propio proyecto `youtubedl-android`, que describe el mismo patrón Debug funciona / Release no analiza YouTube y propone mantener esas clases. No es una prueba de que todos los casos estén resueltos: si vuelve a fallar, hay que revisar la excepción completa en Logcat.

## Google Drive
- No se cambia el scope ni el flujo ya funcional de Drive.
- Se amplía la guía con la explicación del bloqueo de OAuth en modo Testing, cómo añadir cuentas de prueba y qué exige la publicación pública.
- Se documenta la alternativa futura `drive.file` + Google Picker. No se cambia ahora porque el selector actual explora carpetas arbitrarias y necesita el permiso amplio.

## Perfil con cuenta multi-dispositivo
- Se añade `PLAN_CUENTAS_SINCRONIZACION.md` con la arquitectura propuesta Firebase Authentication + Firestore + Cloud Storage, modo local-first, clubes, miembros, seguridad y fases de implementación.
- No se activa un login Firebase incompleto: hace falta que el propietario cree el proyecto y facilite la configuración FlutterFire antes de integrarlo.

## Validación
- ZIP y estructura del proyecto verificados.
- No se ejecutó Flutter Analyze ni compilación APK en este entorno (no hay Flutter/Android SDK instalado).
- La prueba obligatoria de aceptación es compilar Release e iniciar el directo de YouTube en la tablet; confirmar también Drive desde una cuenta que esté autorizada en el estado OAuth correspondiente.
