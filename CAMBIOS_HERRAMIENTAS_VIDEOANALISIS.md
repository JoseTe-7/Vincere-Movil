# Cambios: identidad de interfaz y herramientas de videoanálisis

**Estado de verificación:** en el entorno de trabajo no hay SDK de Flutter/Dart (storage.googleapis.com y pub.dev bloqueados), así que **no se ha podido ejecutar `flutter analyze`, `flutter test` ni compilar Android/iOS**. Todo se ha revisado estáticamente. Ejecuta `flutter analyze && flutter test` antes de publicar.

## Bloque 1 · Etiquetas contextuales en Biblioteca
- `lib/features/library/presentation/library_page.dart`: el editor de etiquetas de un clip solo ofrece las de la carpeta de la sesión; «Ver todas» solo aparece si la sesión no tiene carpeta.

## Bloque 2 · Rediseño estructural
- **Configuración** (`settings_page.dart`): secciones modulares (Apariencia, Exportación, Grabación, Equipos), raíl lateral en pantallas anchas / pestañas en estrechas y barra flotante unificada de estado.
- **Añadir Cámara** (`camera/camera_page.dart`, nuevo `camera/invite_sheet.dart`): «Studio HUD». Visor a pantalla completa; barra superior con estado (LISTA / EN EMISIÓN), código, visores, FPS y batería; alertas flotantes; dock inferior con el modo operativo separado de los controles de grabación; QR + código de 6 dígitos en una tarjeta de invitación propia; panel técnico (perfil, estadísticas) en hoja deslizante.
- **Conectarse a Cámara** (`viewer/ui/connect_view.dart`): consola de banquillo. Monitor superior (cámaras cercanas), tarjetas grandes «Escanear QR» y «Código de 6 dígitos», y consola inferior con la dirección manual. En la pantalla en directo, la botonera rápida queda bajo el botón Guardar, al alcance del pulgar.

## Bloque 3 · Videoanálisis
- **B. Botonera de etiquetado rápido** (`lib/features/quicktag/`): botones configurables (nombre, color, duración 3–60 s, etiqueta asociada, tecla), plantillas integradas y propias por categoría (Ataque, Defensa, Contraataque, Portería), atajos de teclado físico (1–9, letras, Espacio = Guardar normal; configurables y desactivables). Integrada en Conectarse a Cámara y YouTube Live.
- **A. Dossiers** (`lib/features/playlists/`): pestaña «Dossiers» en Biblioteca; clips de cualquier sesión con filtros combinables (equipo, jugador, etiquetas, rival/sesión); reordenado por arrastre o flechas; nota táctica por clip; exportación como un único vídeo con portada del dossier, diapositiva por sesión/rival y nota de 5 s. Se guarda en SharedPreferences (esquema SQLite sin cambios; solo se añadió la consulta `allClipEntries`).
- **C. Telestrator avanzado** (`viewer/ui/telestrator_shapes.dart`, `telestrator.dart`): flechas rectas, curvas y discontinuas, zonas sombreadas, área de 6 m, línea de 9 m, foco, pista/cuadrícula superpuesta y medición de distancia/ángulo (calibrable). Cada forma se convierte en polilíneas, por lo que los exportadores nativos existentes (Android e iOS) las queman sin cambios.

## Tests nuevos / modificados
`test/quicktag/quick_tag_test.dart`, `test/playlists/dossier_test.dart`, `test/telestrator/telestrator_shapes_test.dart`; adaptados `test/camera/camera_page_test.dart` y `test/settings/settings_page_test.dart`.
