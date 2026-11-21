# Propuesta: cuentas reales y biblioteca sincronizada entre dispositivos

## Estado actual

El perfil actual no es un sistema de cuentas: nombre, correo y fotografía se guardan en `SharedPreferences` en cada tablet. La conexión de Google Drive es una autorización independiente para acceder al Drive del usuario; no crea una cuenta VincereHandball ni sincroniza la base de datos local.

## Arquitectura recomendada: Firebase Authentication + Cloud Firestore + Cloud Storage

Esta es la ruta de menor fricción para el proyecto Flutter que ya existe:

- **Firebase Authentication**: identidad del usuario, correo/contraseña, recuperación de contraseña, verificación de correo y, opcionalmente, acceso con Google. Cada cuenta tendrá un `uid` estable que funciona en cualquier dispositivo.
- **Cloud Firestore**: sincronización de perfiles, clubes, equipos, jugadores, plantillas de etiquetas, sesiones y metadatos de clips. Es el catálogo remoto; Drift/SQLite sigue siendo la copia local para trabajar sin conexión.
- **Cloud Storage**: archivos MP4 y fotos cuando el usuario active copia/sincronización en la nube. No se suben vídeos automáticamente sin una opción visible y control de espacio.
- **Reglas de seguridad**: cada documento y archivo se protege por `uid` y membresía del club. Ningún usuario puede leer bibliotecas de otros clubes por conocer un identificador.

Flutter mantiene integraciones oficiales para Firebase Authentication, Cloud Firestore y Cloud Storage: https://docs.flutter.dev/data-and-backend/firebase.

## Cómo se comportaría

1. El usuario crea una cuenta VincereHandball con correo/contraseña o Google.
2. Inicia sesión en otra tablet con la misma cuenta y recupera perfil, equipos, jugadores, plantillas y sesiones.
3. La app descarga primero metadatos y miniaturas. Los vídeos se descargan bajo demanda o se marcan para mantenerlos offline.
4. Si crea un club, puede invitar a otros usuarios. Un club tendrá miembros con roles `owner`, `coach` y `viewer`; sus bibliotecas compartidas estarán separadas de la biblioteca privada.
5. Los cambios se guardan primero localmente y se sincronizan cuando vuelve Internet. Los conflictos se resuelven mediante `updatedAt`, versión del registro y reglas explícitas, no sobrescribiendo clips silenciosamente.
6. Cerrar sesión elimina del dispositivo solo credenciales y datos locales configurados como privados; nunca borra automáticamente las grabaciones locales. La app ofrecerá opción de conservar o limpiar los datos descargados.

## Estructura remota inicial

- `users/{uid}`: nombre, email verificado, foto/avatar, preferencias y fecha de creación.
- `clubs/{clubId}`: nombre, propietario y configuración.
- `clubs/{clubId}/members/{uid}`: rol y estado de invitación.
- `teams/{teamId}`, `players/{playerId}`, `tagTemplates/{templateId}`: entidades vinculadas a un club.
- `sessions/{sessionId}` y `clips/{clipId}`: nombres, fechas, etiquetas, orden, duración, ruta cloud y estado de sincronización.
- Cloud Storage: `users/{uid}/...` para contenido privado y `clubs/{clubId}/...` para contenido compartido.

La biblioteca local debe guardar `remoteId`, `ownerUid`, `clubId`, `syncState` (`localOnly`, `pendingUpload`, `synced`, `pendingDownload`) y `updatedAt` por entidad.

## Separar tres conexiones distintas

- **Cuenta VincereHandball**: inicia sesión y sincroniza perfil/biblioteca entre dispositivos.
- **Google Drive**: servicio opcional de exportación/importación personal. No debe usarse como sistema de login ni como backend de permisos de VincereHandball.
- **Sincronización cloud de VincereHandball**: guarda datos y, si el usuario lo habilita, vídeos en el almacenamiento del proyecto Firebase.

## Coste y control

Firebase Authentication y Firestore tienen cuotas sin coste con límites; el uso adicional puede facturarse según el plan. Importante para los vídeos: desde el 3 de febrero de 2026, Cloud Storage for Firebase requiere que el proyecto esté en el plan Blaze (pago por uso), aunque pueda haber cuotas gratuitas aplicables. Antes de activar la subida de MP4 para usuarios, habrá que configurar facturación, límites/alertas y estimar consumo por GB almacenado y descargado. Documentación: https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024.

## Fases de implementación

1. **Cuenta y perfil**: crear el proyecto Firebase, registrar `com.vincerehandball.mobile`, añadir `firebase_core` y `firebase_auth`, configurar email/contraseña y Google, y sustituir el perfil local por identidad de cuenta. La foto y el nombre se sincronizan.
2. **Sincronización de metadatos**: Firestore y cola offline sobre Drift. Sin transferir MP4 todavía.
3. **Clubes y bibliotecas compartidas**: invitaciones, roles y reglas de seguridad verificadas.
4. **Vídeos cloud opcionales**: Storage, control de cuotas, subida reanudable, descargas bajo demanda y botón de liberar copia local solo tras verificar el archivo remoto.

## Requisitos antes de programarlo

El propietario debe crear el proyecto Firebase y proporcionar la configuración pública generada por FlutterFire (`firebase_options.dart` / `google-services.json`, según flujo). No se deben incorporar claves de cuentas de servicio ni secretos administrativos en el APK. También hay que definir si la primera fase será solo para sincronizar entre dispositivos del mismo usuario o si desde el principio habilitará bibliotecas compartidas entre varias cuentas.


Guía operativa para el siguiente paso: `CONFIGURACION_FIREBASE_PENDIENTE.md`.
