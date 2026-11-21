# Configuración de Google Drive para VincereHandball 0.1.14+20

La aplicación ya incorpora el flujo de autenticación, listado y selección de carpetas, creación de una carpeta para el entrenamiento y subida reanudable de ficheros. Para que Google acepte el inicio de sesión hay que registrar el identificador Android de esta app en un proyecto de Google Cloud.

## 1. Crear la configuración OAuth

1. En [Google Cloud Console](https://console.cloud.google.com/) crea o selecciona un proyecto.
2. Activa **Google Drive API**.
3. Configura la pantalla de consentimiento OAuth. Mientras pruebas, deja la app en modo de pruebas y añade la cuenta Google como usuario de prueba.
4. Crea un cliente OAuth de tipo **Android** con el nombre de paquete `com.vincerehandball.mobile` y la huella SHA-1 del certificado con el que compiles.
5. Crea también un cliente OAuth de tipo **Aplicación web**. Su ID se pasa a Flutter como `GOOGLE_SERVER_CLIENT_ID`.

Para obtener la huella de depuración en Windows, desde `app/android` ejecuta:

```powershell
.\gradlew signingReport
```

Usa la huella SHA-1 del bloque `debug` para las compilaciones de prueba. Para un APK firmado de distribución, registra también la huella SHA-1 de ese certificado. Recuerda pasar el mismo `--dart-define` al comando de compilación del APK; los argumentos de ejecución de Android Studio no se trasladan automáticamente a una compilación Flutter separada.

## 2. Configurar Android Studio y compilar pasando el ID web

El proyecto **no incluye `google-services.json` ni el plugin de Google Services**. Por tanto, es obligatorio pasar el ID del cliente OAuth de tipo **Aplicación web** como `GOOGLE_SERVER_CLIENT_ID`. Si no se proporciona, la app mostrará un mensaje explicando qué falta, en lugar del error genérico `serverClientId must be provided on Android`.

En Android Studio:

1. Abre **Run > Edit Configurations…**.
2. Selecciona la configuración Flutter que ejecuta `app/lib/main.dart`.
3. En **Additional run args**, añade (sustituyendo el texto de ejemplo por el ID real):

```text
--dart-define=GOOGLE_SERVER_CLIENT_ID=TU_ID_CLIENTE_WEB
```

4. Pulsa **Apply** y vuelve a ejecutar la app en la tablet.

Para compilar desde una terminal, desde la carpeta `app`:

```powershell
flutter pub get
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=TU_ID_CLIENTE_WEB
```

Para crear el APK:

```powershell
flutter build apk --release --dart-define=GOOGLE_SERVER_CLIENT_ID=TU_ID_CLIENTE_WEB
```

No es una contraseña ni una clave privada. No inventes el ID: cópialo de Google Cloud, en APIs y servicios > Credenciales > ID de cliente OAuth de tipo Aplicación web. El `applicationId` ya definido en el proyecto es `com.vincerehandball.mobile`.

## 3. Permiso Drive solicitado

El selector de carpetas incluido lista las carpetas existentes que el usuario puede ver y permite elegir una carpeta de destino. Para poder listar cualquier carpeta de Mi unidad, esta primera implementación solicita `https://www.googleapis.com/auth/drive` (acceso amplio y restringido por Google). Google indica que una aplicación pública que use este permiso debe pasar la verificación de permisos restringidos; durante desarrollo se puede probar con usuarios de prueba del consentimiento OAuth. Consulte [la guía oficial de permisos de Drive](https://developers.google.com/workspace/drive/api/guides/api-specific-auth).

Una alternativa más limitada es `drive.file`, pero para que el usuario pueda elegir carpetas arbitrarias con ese permiso hay que integrar Google Picker y conceder acceso explícito a los elementos elegidos. Esta entrega usa el selector de carpetas propio y por eso requiere el permiso amplio.

## 4. Qué sube cada opción

- **Entrenamiento completo:** crea una subcarpeta con el nombre de la sesión dentro de la carpeta elegida y sube todos los MP4 originales, uno por uno.
- **Vídeo unificado:** usa el mismo proceso de superposición y concatenación del exportador por lotes existente y sube el MP4 resultante directamente a la carpeta elegida.

Las subidas de vídeo usan el protocolo reanudable de Drive y transmiten el fichero desde disco, sin cargar el vídeo entero en memoria. Los originales guardados en la biblioteca no se borran al subir.


## 5. Mensaje «Acceso bloqueado: la app está en pruebas»

Este mensaje no es un error de Flutter ni de la APK. La pantalla OAuth del proyecto está configurada como **Externa / En pruebas (Testing)**. En ese estado, Google solo permite iniciar sesión a las direcciones añadidas explícitamente en la lista **Usuarios de prueba / Test users** del proyecto OAuth.

Para probar con una cuenta:

1. Abre [Google Auth Platform > Audience](https://console.cloud.google.com/auth/audience).
2. Comprueba que el tipo de usuario sea **External**.
3. En **Test users**, pulsa **Add users**.
4. Añade la dirección Gmail exacta con la que se conecta el usuario.
5. Guarda y vuelve a probar. No es necesario reconstruir la APK solo por añadir una dirección de prueba.

Para que cualquier usuario que descargue la APK pueda conectar su Drive, el proyecto OAuth debe pasar a **In production** y completar la verificación que Google exija. Añadir un usuario a Test users solo permite pruebas; no convierte la app en pública. Google limita el modo externo de pruebas a un máximo de 100 cuentas de prueba y aplica restricciones de vida de los tokens.

## 6. Permiso actual y verificación pública

El código actual solicita `https://www.googleapis.com/auth/drive` porque el selector propio consulta carpetas arbitrarias y permite importar entrenamientos existentes. Google clasifica ese permiso como **restringido**. Para distribuir la integración de Drive al público hay que solicitar verificación OAuth para ese permiso. Si una aplicación almacena o transmite datos de Drive restringidos a través de servidores, Google también exige una evaluación de seguridad; mantener las transferencias directamente entre el dispositivo y Drive evita introducir ese servidor de tránsito, pero no elimina la verificación del permiso restringido.

La alternativa de menor privilegio es `https://www.googleapis.com/auth/drive.file` junto con Google Picker. Es un permiso no sensible y permite que el usuario seleccione los archivos/carpetas concretos que VincereHandball podrá usar. Para adoptarlo habrá que sustituir el selector propio actual y revisar el flujo de importación, porque `drive.file` no da acceso general a todo el contenido del Drive. No cambies solo la constante de scope: rompería la exploración actual de carpetas.

Documentación oficial:
- [Elegir permisos de Drive](https://developers.google.com/workspace/drive/api/guides/api-specific-auth)
- [Verificación de permisos restringidos](https://developers.google.com/identity/protocols/oauth2/production-readiness/restricted-scope-verification)

## 7. Funciona con mi cuenta pero no con otras (usuarios de prueba que fallan)

Desde 0.1.19+30 la app muestra el motivo real del fallo (antes todo acababa en «error genérico») y, en **Perfil → Google Drive**, una tarjeta de diagnóstico con el paquete, el **SHA-1 y SHA-256 con los que está firmada la APK instalada** y si el ID de cliente web llegó a la compilación. Con eso, revisa en este orden:

1. **SHA-1 de la APK que usa el otro usuario ≠ SHA-1 registrado.** Android valida paquete + huella de firma contra el *cliente OAuth de tipo Android*. Si tu APK de pruebas se compila en tu PC (clave *debug* tuya) y la que reparte GitHub Actions se firma con otra clave, solo una de las dos funciona. Abre la tarjeta de diagnóstico en el móvil del usuario, copia su SHA-1 y añádelo en [Clients](https://console.cloud.google.com/auth/clients) → cliente **Android** (puedes crear un cliente Android por cada huella: debug, release/CI y, si publicas en Play, la clave de firma de Play). Paquete: `com.vincerehandball.mobile`.
2. **Falta el ID de cliente web en la compilación.** `GOOGLE_SERVER_CLIENT_ID` (cliente tipo *Web*) debe pasarse con `--dart-define`. Los scripts `tool/build_apk.*`, `scripts/build_debug_apk.*` y el workflow `release.yml` ya lo pasan: define el secreto/variable `GOOGLE_SERVER_CLIENT_ID` (o rellena `app/dart_defines.json` a partir de `app/dart_defines.example.json`).
3. **Usuarios de prueba.** [Audience](https://console.cloud.google.com/auth/audience) → *Test users*: la dirección exacta (Gmail o cuenta Workspace) con la que inicia sesión. En modo *Testing* los tokens de actualización caducan a los 7 días: el usuario tendrá que volver a conectar. Para evitarlo hay que pasar a *In production* (ver §6).
4. **El mismo proyecto.** Los clientes Android y Web deben estar en el mismo proyecto de Google Cloud que la pantalla de consentimiento donde añadiste a los usuarios, y la **Google Drive API** debe estar habilitada en él.
5. **Permiso concedido a medias.** Si el usuario desmarca el permiso de Drive en la pantalla de consentimiento, la app ahora lo detecta (comprueba el acceso real con una llamada a Drive) y lo explica en vez de fallar más tarde.

La app renueva el token una vez ante un 401. En esa renovación elimina explícitamente el token de acceso anterior de la caché de `google_sign_in` (`clearAuthorizationToken`) antes de volver a autorizar los scopes; también aplica el reintento a la comprobación inicial de Drive, las descargas y las subidas reanudables. Al cambiar de cuenta, usa primero **Desconectar Google Drive** en Perfil para cerrar la sesión anterior y después conecta el usuario de prueba. Si el inicio de sesión o la comprobación inicial falla, la app también limpia la sesión de Google para que el siguiente intento pueda elegir otra cuenta.

Si el reintento sigue devolviendo 401, el permiso de la cuenta puede haber caducado (en modo Testing, normalmente a los 7 días para estos scopes). En ese caso hay que desconectar y volver a conectar; el código no puede renovar un consentimiento que Google ya ha revocado.

## 8. Google Drive en iOS

1. En [Clients](https://console.cloud.google.com/auth/clients) crea un cliente OAuth de tipo **iOS** con el *Bundle ID* `com.vincerehandball.mobile`. Copia su **ID de cliente** (`123456-abcdef.apps.googleusercontent.com`).
2. No hace falta `GoogleService-Info.plist` (solo se usa con Firebase). El ID se lee del `Info.plist` mediante `app/ios/Flutter/Google.xcconfig`:
   - `GOOGLE_IOS_CLIENT_ID` = el ID de cliente iOS completo.
   - `GOOGLE_IOS_REVERSED_CLIENT_ID` = lo mismo invertido: `com.googleusercontent.apps.123456-abcdef`. Es el esquema URL (`CFBundleURLTypes`) con el que Google vuelve a la app.
   - `GOOGLE_SERVER_CLIENT_ID` = el mismo ID **Web** que usa Android.
3. En GitHub Actions basta con crear las variables de repositorio `GOOGLE_IOS_CLIENT_ID` y `GOOGLE_SERVER_CLIENT_ID` (Settings → Secrets and variables → Actions → *Variables*): el workflow `ios-build.yml` reescribe `Google.xcconfig` por ti e invierte el ID.
4. Si usas Firebase y tienes un `GoogleService-Info.plist`, colócalo en `app/ios/Runner/` y añádelo al target Runner en Xcode; los IDs de arriba siguen siendo los que usa la app.
5. Los usuarios de prueba (§5) valen igual en iOS.
