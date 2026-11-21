# VincereHandball 0.1.12+17

## Cambios incluidos

- Google Drive: si falta `GOOGLE_SERVER_CLIENT_ID`, Perfil muestra una explicación accionable en vez de iniciar Google Sign-In con un `serverClientId` nulo. En Android Studio, configura el ID de cliente OAuth web en Run > Edit Configurations > Additional run args.
- Biblioteca: al abrir un clip desde una lista o cuadrícula, se puede deslizar horizontalmente para cambiar al clip anterior o siguiente de la lista visible. Los botones de flecha también permiten cambiarlo.
- Recortar y anotar: nuevo editor con vista previa desplazable, selección del inicio y el final, dibujo libre con los colores habituales, deshacer y limpiar. La vista previa se detiene en el final seleccionado. Los dibujos quedan incrustados en todos los fotogramas del fragmento exportado.
- El resultado se guarda como un clip nuevo dentro de la misma sesión, con las mismas etiquetas. El original no se modifica ni se borra.

## Nota de configuración

La integración Android de Google Sign-In necesita el ID OAuth de tipo Aplicación web. Consulta `GOOGLE_DRIVE_SETUP.md`. No se incluye un ID de cliente de ejemplo porque debe pertenecer al proyecto Google Cloud del propietario de la app.

## Validación

El ZIP se ha comprobado estructuralmente. Este entorno no dispone de Flutter ni del Android SDK, por lo que no se ha ejecutado `flutter analyze`, las pruebas ni la compilación APK.
