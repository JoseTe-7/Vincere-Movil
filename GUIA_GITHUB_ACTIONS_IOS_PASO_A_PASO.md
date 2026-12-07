# Guía para principiantes: subir VincereHandball a GitHub y obtener el archivo de iOS

Esta guía explica cómo pasar el proyecto del ZIP al repositorio, lanzar la compilación automática y descargar el resultado. No necesitas tener un Mac: GitHub Actions compila iOS en un ordenador macOS de GitHub.

> **Importante:** el workflow actual genera `VincereHandball-iOS-unsigned.ipa`, que es un IPA **sin firmar**. Confirma que el proyecto compila, pero iOS no permite instalarlo directamente ni subirlo a TestFlight. Para distribuirlo hay que configurar la firma de Apple; esa parte se explica al final.

## Parte 1. Preparar el proyecto en tu ordenador

1. Descarga el ZIP `VincereHandball-0.1.20+36.zip`.
2. En Windows, abre el Explorador de archivos, ve a Descargas y haz clic derecho sobre el ZIP.
3. Pulsa **Extraer todo…**. Deja que Windows cree una carpeta con el contenido.
4. Entra en esa carpeta. Debes ver directamente elementos como `.github`, `app`, `packages`, `.gitignore` y `pubspec.yaml`.
5. **No subas el ZIP como un único archivo y no metas la carpeta completa dentro de otra carpeta del repositorio.** El repositorio debe contener directamente `.github/`, `app/`, `packages/` y los archivos de la raíz.
6. Si Windows no muestra `.github`, activa **Ver → Mostrar → Elementos ocultos** en el Explorador. Es imprescindible: ahí está el workflow que compila iOS.

No copies carpetas generadas como `build`, `.dart_tool` o `Pods`. El ZIP ya está preparado para excluirlas y el `.gitignore` impide añadirlas por accidente.

## Parte 2. Crear un repositorio en GitHub

1. Entra en [https://github.com](https://github.com) e inicia sesión o crea una cuenta.
2. Pulsa el botón **+** de la esquina superior derecha y elige **New repository**.
3. En **Repository name**, escribe por ejemplo `VincereHandball`.
4. Selecciona **Private** si no quieres que el código sea público. Es lo recomendado si el proyecto contiene información interna del club.
5. Deja desmarcadas las opciones para crear un README, `.gitignore` o licencia: el ZIP ya trae esos archivos.
6. Pulsa **Create repository**.

## Parte 3. Subir los archivos (forma sencilla con GitHub Desktop)

1. Descarga GitHub Desktop desde [https://desktop.github.com](https://desktop.github.com) e instálalo.
2. Abre GitHub Desktop e inicia sesión con la misma cuenta de GitHub.
3. Pulsa **File → Clone repository…**.
4. Selecciona el repositorio `VincereHandball` que acabas de crear y elige una carpeta local, por ejemplo `D:\GitHub\VincereHandball`.
5. Pulsa **Clone**. GitHub Desktop creará una carpeta vacía conectada al repositorio.
6. Abre esa carpeta desde **Repository → Show in Explorer**.
7. Copia dentro de ella **todo el contenido** de la carpeta extraída del ZIP. Cuando Windows pregunte si quieres combinar carpetas, acepta. Si pregunta por archivos iguales, conserva los del ZIP de esta versión.
8. Vuelve a GitHub Desktop. En la parte inferior izquierda, en **Summary**, escribe `Subir VincereHandball 0.1.20+36`.
9. Pulsa **Commit to main**.
10. Arriba aparecerá **Push origin**. Púlsalo para subir los archivos a GitHub.

Para comprobar que quedó bien, abre el repositorio en la web de GitHub. En la primera pantalla debes ver `.github`, `app`, `packages`, `.gitignore` y `pubspec.yaml`. Si ves una sola carpeta llamada `VincereHandball-0.1.20+36` y dentro está todo, los archivos se han colocado un nivel demasiado profundo: muévelos a la raíz del repositorio y vuelve a hacer commit/push.

## Parte 4. Ejecutar la compilación de iOS

El proyecto incluye `.github/workflows/ios-build.yml`. Ese archivo indica a GitHub cómo instalar Flutter, comprobar el código y compilar iOS en un runner macOS.

### Opción A: se inicia automáticamente

Al hacer `Push origin` a la rama `main`, el workflow se inicia solo. No tienes que pulsar nada más.

### Opción B: iniciarlo manualmente

1. Abre tu repositorio en la web de GitHub.
2. En el menú superior pulsa **Actions**.
3. Si GitHub muestra un aviso para habilitar los workflows, pulsa **I understand my workflows, go ahead and enable them** (o el texto equivalente).
4. En la columna izquierda, selecciona **iOS build (unsigned IPA)**.
5. Pulsa **Run workflow**.
6. Deja seleccionada la rama `main` y vuelve a pulsar el botón verde **Run workflow**.
7. Aparecerá una nueva ejecución en la lista. Pulsa sobre ella para ver el progreso.

En los pasos verás, entre otros, `Get dependencies`, `Google Sign-In configuration`, `Analyze`, `Install CocoaPods dependencies`, `Build iOS` y `Package unsigned IPA`.

- **Verde con una marca:** ese paso terminó correctamente.
- **Rojo con una X:** ese paso falló. Entra en el paso rojo y abre la última línea del registro para ver el mensaje de error.
- `Analyze` detiene la compilación cuando hay errores de análisis. Los avisos e informaciones no la detienen con la configuración actual del workflow.

## Parte 5. Descargar el archivo generado

1. Espera a que la ejecución tenga una marca verde y el estado **Success**.
2. En esa misma página, vuelve al resumen de la ejecución (no a la pestaña de código).
3. Baja hasta la sección **Artifacts**, normalmente al final de la página.
4. Pulsa **VincereHandball-iOS-unsigned**.
5. El navegador descargará un ZIP que contiene `VincereHandball-iOS-unsigned.ipa`.
6. Extrae ese ZIP descargado. Dentro estará el archivo `.ipa`.

No confundas el ZIP original del proyecto con el ZIP de **Artifacts**: el primero contiene el código fuente; el segundo contiene el resultado de compilación.

### ¿Puedo instalar ese IPA en mi iPhone?

No directamente. El artefacto se compila con `--no-codesign` y no lleva una firma ni un perfil de aprovisionamiento válidos. Es útil para verificar que el proyecto compila. Para instalarlo en un iPhone de uso real o distribuirlo mediante TestFlight hay que firmar la aplicación con una cuenta del Apple Developer Program.

## Parte 6. Añadir Google Drive en iOS (Google Cloud + GitHub)

La compilación puede funcionar sin Google Drive. Para activar el inicio de sesión y el acceso a Drive en iPhone necesitas dos identificadores OAuth. Son **IDs de cliente**, no contraseñas.

### A. Crear los clientes OAuth en Google Cloud

1. Entra en [Google Cloud Console](https://console.cloud.google.com/).
2. Selecciona el proyecto de Google Cloud que ya utiliza VincereHandball para Drive. Si no existe, crea uno.
3. En **APIs y servicios → Biblioteca**, busca **Google Drive API** y pulsa **Habilitar**.
4. Abre **Google Auth Platform → Clients** (o **APIs y servicios → Credenciales**, según la vista que muestre Google).
5. Crea un cliente OAuth de tipo **iOS**.
6. Cuando pida Bundle ID, escribe exactamente `com.vincerehandball.mobile`.
7. Guarda y copia el ID de cliente iOS completo. Tiene un aspecto similar a `123456-abc.apps.googleusercontent.com`.
8. Comprueba que en el mismo proyecto también existe un cliente OAuth de tipo **Web application**. Si no existe, créalo. Copia su ID completo.
9. En la pantalla de consentimiento OAuth, mientras estés probando, deja el tipo de usuario adecuado y añade tu cuenta Google a **Test users / Usuarios de prueba**.

Consulta `GOOGLE_DRIVE_SETUP.md`, especialmente su apartado 8, si Google muestra una pantalla distinta o solicita datos adicionales.

### B. Guardar los IDs como Variables en GitHub

1. Abre tu repositorio en GitHub.
2. Pulsa **Settings**.
3. En la columna izquierda, baja hasta **Secrets and variables → Actions**.
4. Abre la pestaña **Variables** (no la de Secrets).
5. Pulsa **New repository variable** y crea:
   - **Name:** `GOOGLE_IOS_CLIENT_ID` — **Value:** el ID completo del cliente OAuth iOS.
   - **Name:** `GOOGLE_SERVER_CLIENT_ID` — **Value:** el ID completo del cliente OAuth Web.
6. Guarda cada variable.
7. Vuelve a **Actions → iOS build (unsigned IPA) → Run workflow** para ejecutar una compilación nueva.

El workflow calcula automáticamente el identificador URL invertido de Google y escribe `app/ios/Flutter/Google.xcconfig`. No subas `GoogleService-Info.plist` por esta integración: el proyecto no lo necesita para Google Sign-In.

Si dejas las variables vacías, el build puede compilar, pero Google Drive no quedará configurado en iOS. Si la app muestra que la cuenta no está autorizada, revisa que el ID iOS tenga el Bundle ID correcto, que el ID Web sea de la misma nube y que tu cuenta esté añadida como usuario de prueba.

## Parte 7. Activar conexión por internet (Relay), solo si el club la necesita

La cámara y el visor se conectan directamente dentro de la misma Wi-Fi o punto de acceso. Para conectarse desde datos móviles u otra red, el club debe desplegar antes el servidor descrito en `RELAY_SETUP.md`.

Cuando el servidor real ya esté desplegado:

1. En GitHub entra en **Settings → Secrets and variables → Actions → Variables**.
2. Crea `RELAY_URL` con el valor HTTPS del servidor, por ejemplo `https://relay.tudominio.com`.
3. Lanza una nueva compilación Android/iOS para que la dirección quede incorporada.

No crees `RELAY_URL` con una URL inventada o de ejemplo. Si el club solo utiliza conexiones dentro del pabellón, no necesitas esa variable y la conexión local seguirá funcionando.

## Parte 8. Firma Apple para instalar o publicar (opcional; no necesaria para descargar el IPA de prueba)

La firma es un paso distinto de la compilación sin firma. Necesitas una cuenta Apple Developer, un App ID `com.vincerehandball.mobile`, un certificado **Apple Distribution** y un perfil de aprovisionamiento **App Store**. Para el método manual con Transporter que se describe aquí no necesitas crear una clave API de App Store Connect.

El workflow incluye al final un ejemplo de job `signed` comentado y desactivado. **Añadir los secretos no activa ese job por sí solo.** Para usarlo hay que configurar la firma, completar `app/ios/ExportOptions.plist` con el Team ID y el nombre del perfil, y habilitar el bloque comentado del workflow. Ese job genera un IPA firmado como artefacto; después podrás subirlo a App Store Connect con la aplicación Transporter de Apple.

Los secretos que requiere ese ejemplo son:

| Nombre del secreto en GitHub | Qué debes guardar |
|---|---|
| `IOS_CERT_P12_BASE64` | Certificado Apple Distribution exportado como `.p12` y convertido a Base64 |
| `IOS_CERT_PASSWORD` | Contraseña que pusiste al exportar el `.p12` |
| `IOS_PROVISIONING_PROFILE_BASE64` | Perfil `.mobileprovision` convertido a Base64 |

El archivo `app/ios/ExportOptions.plist` ya viene como plantilla. Antes de habilitar el job firmado, reemplaza `YOUR_APPLE_TEAM_ID` por el Team ID de tu cuenta Apple y `YOUR_APP_STORE_PROFILE_NAME` por el nombre exacto del perfil App Store que creaste. Esos dos datos son identificadores, no contraseñas. No pongas valores secretos en ese plist ni añadas los archivos `.p12` o `.mobileprovision` al repositorio.

### Convertir un archivo a Base64 en Windows

Abre PowerShell en la carpeta donde tengas el archivo y usa el comando correspondiente. El siguiente ejemplo copia el texto Base64 del certificado al portapapeles:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes(".\distribution.p12")) | Set-Clipboard
```

Para el perfil cambia el nombre por el `.mobileprovision`. Pega el resultado como valor del secreto correspondiente en GitHub. No pegues nunca el contenido de un certificado o perfil en un chat ni en un archivo del repositorio.

Para crear cada secreto: **Settings → Secrets and variables → Actions → Secrets → New repository secret**. Escribe el nombre exacto de la tabla y pega su valor.

El bloque `signed` incluido es una plantilla que requiere configurar las opciones de firma de tu cuenta y probarla con Apple. Primero edita `app/ios/ExportOptions.plist`, después añade los tres secretos anteriores y habilita el job `signed` del workflow. Tras descargar el artefacto `VincereHandball-iOS-signed`, abre Transporter en un Mac, inicia sesión con la cuenta del equipo, arrastra el IPA y pulsa **Deliver**. La compilación normal **iOS build (unsigned IPA)** no necesita ninguno de esos secretos. El job no sube automáticamente a TestFlight.

## Parte 9. Cómo actualizar el proyecto en el futuro

1. Descarga el nuevo ZIP de VincereHandball.
2. Extráelo en una carpeta nueva.
3. Copia el contenido actualizado dentro de la carpeta local que clonaste con GitHub Desktop, sustituyendo los archivos anteriores.
4. No borres ni cambies `.github/workflows/`, `.gitignore` ni las variables/secretos de GitHub.
5. Abre GitHub Desktop, revisa los archivos modificados, escribe un resumen como `Actualizar VincereHandball a 0.1.20+37`, pulsa **Commit to main** y después **Push origin**.
6. El `push` a `main` iniciará otra compilación de iOS automáticamente.

Si cambian los nombres de las variables o secretos, actualízalos en **Settings → Secrets and variables → Actions** y vuelve a ejecutar el workflow.
