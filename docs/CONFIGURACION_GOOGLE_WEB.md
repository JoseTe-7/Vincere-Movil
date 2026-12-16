# Acceso con Google en la Web App

Cuatro pasos para que la Web App inicie sesión y use Google Drive. El bundle offline que sirve la
Cámara (flavor `lan`) no lleva nada de esto.

## 1. Proyecto de Google Cloud

1. Abre <https://console.cloud.google.com> y selecciona **el mismo proyecto que usa la app
   Android**. Con otro proyecto, los archivos creados con `drive.file` en el móvil no se verían en
   la web.
2. **APIs y servicios > Biblioteca > Google Drive API > Activar**.

## 2. Pantalla de consentimiento

En **Google Auth Platform** (o "Pantalla de consentimiento de OAuth"):

1. Permisos (acceso a datos):
   - `openid`, `email`, `profile`
   - `https://www.googleapis.com/auth/drive.file` (se pide al conectar)
   - `https://www.googleapis.com/auth/drive` (solo al explorar carpetas: club e importación)
2. **Público > Usuarios de prueba**: añade la dirección exacta de cada persona que vaya a probar.

Límites del permiso `drive` (restringido):

- En modo **Pruebas** solo entran los usuarios de prueba (máximo 100), se muestra el aviso de app no
  verificada y las autorizaciones pueden caducar a los 7 días.
- Para publicar **en producción** con `drive`, Google exige verificación y una evaluación de
  seguridad (CASA), que puede tardar semanas y tener coste. `drive.file` no la requiere.

## 3. Cliente OAuth "Aplicación web"

**Credenciales > Crear credenciales > ID de cliente de OAuth > Aplicación web** (si ya existe el que
usa Android como `GOOGLE_SERVER_CLIENT_ID`, edítalo y úsalo también aquí).

**Orígenes de JavaScript autorizados**:

- `http://localhost:7357`
- `http://localhost`
- `https://<tu-dominio>`

No añadas URI de redirección ni direcciones IP de la red local: Google no las admite como origen y
la app no las necesita. Los cambios pueden tardar unos minutos en aplicarse.

## 4. Compilar y ejecutar

El ID del cliente se pasa al compilar. No se usa la etiqueta `google-signin-client_id` en
`web/index.html`, y en web no se envía `serverClientId`.

Desarrollo (desde `app/`):

```bash
flutter run -d chrome --web-port 7357 --dart-define=GOOGLE_WEB_CLIENT_ID=XXXX.apps.googleusercontent.com
```

Producción:

```bash
flutter build web --release \
  --dart-define=GOOGLE_WEB_CLIENT_ID=XXXX.apps.googleusercontent.com \
  --dart-define=RELAY_URL=https://tu-relay.ejemplo.com
```

También puedes usar `--dart-define-from-file=dart_defines.json` (copia de
`dart_defines.example.json`).

Sirve el resultado por HTTPS. No actives las cabeceras COOP/COEP; si tu servidor ya envía
`Cross-Origin-Opener-Policy`, usa `same-origin-allow-popups` o la ventana de Google no podrá
devolver la respuesta.

## Cómo se comporta la sesión en la web

- El inicio de sesión usa el botón oficial de Google; después, **Permitir Drive** pide el permiso.
- El token de Drive dura alrededor de una hora, vive solo en memoria y no se renueva solo. Al
  caducar o recargar la página aparece **Reanudar sincronización**: nunca se abre una ventana sin
  que la pulses.
- En el dispositivo se guardan solo id, correo, nombre, foto y el nivel de permiso concedido.

## Solución de problemas

| Síntoma | Causa y arreglo |
| --- | --- |
| "Esta compilación no incluye el acceso con Google" | Falta `--dart-define=GOOGLE_WEB_CLIENT_ID`. |
| `origin_mismatch` o "origin is not allowed" | La dirección de la barra (esquema, host y puerto) no está en los orígenes autorizados. Usa `--web-port 7357`. |
| `access_denied` o "Acceso bloqueado" | La cuenta no está en usuarios de prueba, o un administrador de Workspace bloquea la app. |
| La ventana de Google no se abre | El navegador bloqueó la ventana emergente: permítela para la página y vuelve a pulsar. |
| La ventana se abre y se queda en blanco o no responde | Cabecera COOP `same-origin`: cámbiala a `same-origin-allow-popups`. |
| No aparece el botón de Google | Sin conexión, o una extensión bloquea `accounts.google.com`. |
| "Has elegido otra cuenta" | El permiso se dio con una cuenta distinta a la de la sesión. Cierra sesión para cambiar. |
| Error 403 `accessNotConfigured` | La API de Google Drive no está activada (paso 1). |
| Error 403 `insufficientPermissions` | Se desmarcó la casilla de Drive en el consentimiento; vuelve a permitirlo. |

Navegadores admitidos: Chrome y Edge. Para la configuración de Android (huellas SHA-1) consulta la
guía de Google Drive del móvil.
