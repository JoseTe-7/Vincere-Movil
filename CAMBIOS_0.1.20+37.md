# VincereHandball 0.1.20+37 — Correcciones de bugs


- Corrige el ciclo de vida de los `TextEditingController` en los diálogos de nombre de archivo y creación de carpetas de Google Drive: el controlador ahora pertenece al widget de diálogo y solo se libera cuando la ruta se desmonta. Evita la excepción `used after being disposed` y las aserciones encadenadas del `Navigator`/`build scope`; añade prueba de regresión para abrir, cerrar y volver a abrir el diálogo.
- Añade persistencia de dibujos del análisis mediante sidecars JSON junto al vídeo, con recuperación de escrituras interrumpidas, commit atómico y limpieza de temporales/sidecars al eliminar clips. Evita duplicar una marca si se cierra la revisión mientras se guarda.
- Incorpora la opción de exportar los dibujos como fotogramas congelados de 1 a 5 segundos por marca, en exportación individual, lotes, ZIP, vídeo unificado y subida de clips separados a Google Drive (Android).
- El selector de vídeo terminado de YouTube reutiliza el selector de sesión nueva/reciente; al cambiar sesión limpia el ID local anterior para evitar guardar clips en la sesión equivocada.
- Retira el acceso redundante a Biblioteca del selector de sesión compartido y mantiene el flujo de creación/continuación de sesiones.
- Mantiene el selector de sesión compartido sin el acceso redundante a Biblioteca bajo «Empezar sesión». Hace desplazables los controles de captura en pantallas compactas y corrige el cálculo de altura de vista previa para no producir límites `clamp` inválidos ni desbordamientos verticales; añade prueba contra `RenderFlex overflow`.
- Aplica la eliminación transaccional también a los sidecars y sus archivos temporales/backup; añade pruebas de regresión para persistencia, limpieza y layout compacto.
- Actualiza la versión Flutter a `0.1.20+37`.

