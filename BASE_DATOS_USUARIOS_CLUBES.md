# Base de datos: usuarios, perfiles y futuros clubes

## Estado de esta versión

Esta versión deja documentado el contrato de datos y las reglas de propiedad/sincronización. No activa autenticación ni sincronización remota: faltan el proyecto Firebase del propietario, `firebase_options.dart`, `google-services.json`, proveedores habilitados y reglas de seguridad revisadas. El perfil actual y Google Drive siguen siendo independientes y locales/Drive respectivamente.

## Modelo lógico propuesto

### UserProfile
- `uid`: identificador estable del proveedor de autenticación (no email).
- `displayName`, `email`, `photoUrl`, `createdAt`, `updatedAt`.
- `preferences`: idioma, tema y preferencias no sensibles.
- `schemaVersion`: versión del documento.

### Club
- `id`, `name`, `ownerUid`, `createdAt`, `updatedAt`.
- `members/{uid}`: `role` (`owner`, `coach`, `viewer`), `status` (`invited`, `active`, `suspended`), `joinedAt`.

### Entidades compartibles
- Equipos, jugadores y plantillas de etiquetas con `ownerUid` y `clubId` opcional.
- Sesiones y clips con `ownerUid`, `clubId` opcional, `remoteId`, `syncState`, `updatedAt` y `schemaVersion`.
- Archivos de vídeo separados de metadatos; subida solo bajo acción visible del usuario.

## Reglas obligatorias

1. Local-first: guardar primero en SQLite/Drift y sincronizar después.
2. No usar el correo como clave primaria; usar `uid`.
3. Una sesión privada no se comparte por defecto. Compartir exige selección explícita de club/destinatarios.
4. Comprobar membresía y rol en backend; ocultar botones en Flutter no es seguridad.
5. No borrar archivos locales al cerrar sesión ni al actualizar. La limpieza requiere una acción separada y confirmada.
6. Conflictos mediante versión/`updatedAt` y política explícita; nunca sobrescribir clips silenciosamente.
7. Google Drive no es el sistema de identidad ni la base de datos de VincereHandball.

## Colecciones remotas previstas

- `users/{uid}`
- `clubs/{clubId}` y `clubs/{clubId}/members/{uid}`
- `teams/{teamId}`, `players/{playerId}`, `tagTemplates/{templateId}`
- `sessions/{sessionId}`, `clips/{clipId}`

Antes de activar producción: definir retención, borrado/exportación de cuenta, invitaciones, permisos por rol, límites de almacenamiento, auditoría y reglas Firestore/Storage. No subir secretos de servicio al APK.
