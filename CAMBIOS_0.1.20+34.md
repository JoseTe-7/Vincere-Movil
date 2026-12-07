# Cambios 0.1.20+34 (sobre 0.1.20+33)

## Interfaz y navegación

- La pantalla de Cámara muestra el fondo global degradado y un control de modo partido con el estilo principal de VincereHandball. La navegación tiene su propia fila superior para evitar solapamientos con los controles de grabación completa.
- Los controles de guardar últimos segundos e iniciar/detener clip manual se rediseñan en un único componente compartido por la conexión a cámara y YouTube. Se conserva la lógica de captura y sus callbacks.
- El selector de Directo de YouTube / Vídeo terminado de YouTube adopta el diseño de tarjetas del menú principal.
- Se añade una entrada de Configuración al menú principal y al menú global de navegación. La ruta anterior `/viewer/settings` se conserva por compatibilidad.

## Configuración y Biblioteca

- Configuración reúne las preferencias de exportación persistentes (intros, rótulos/etiquetas y diapositiva de notas), tiempos de guardado/recorte ya existentes, vista predeterminada de clips, idioma, tema, conexión, segundo plano y almacenamiento.
- La preferencia de vista cuadrícula/lista se guarda en SharedPreferences y se aplica a la vista de clips de cada sesión.
- Se retiran acciones secundarias de la barra de clips. La subida a Drive se mantiene como acción directa y la configuración de exportación queda representada por un icono blanco sin texto.
- El listado general de sesiones incorpora edición directa (nombre, equipo y plantilla) y eliminación desde cada fila.
- La Biblioteca incorpora filtros Todos, cada equipo y Sin equipo.

## Asignación de equipos

- La creación de sesiones desde el selector de sesión permite asignar un equipo.
- La creación automática de la primera sesión al guardar un corte de un vídeo terminado de YouTube también permite seleccionar equipo.
- La edición de sesiones desde el listado permite cambiar o quitar el equipo asignado. La asignación usa el catálogo de equipos existente y se persiste en SharedPreferences sin modificar el esquema Drift.

## Conservación de arquitectura

- No se modifican los motores de grabación, streaming, búfer retrospectivo, comunicación remota/local, sincronización con Google Drive, exportadores nativos, overlays ni diapositivas.
- No se cambian dependencias, archivos de plataforma ni workflows de GitHub Actions.

Versión Flutter: `0.1.20+34` (`versionName`: `0.1.20`; `versionCode`: `34`).
