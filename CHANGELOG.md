## 0.1.20+44 (2026-12-07)

- Configuración: los ajustes de exportación se integran en la pestaña Exportación (sin submenú); nuevos selectores de guardado (línea de tiempo, duración digital, fichas rápidas, dial de imagen posterior) y nueva sección Permisos del sistema.
- Añadir Cámara: se elimina la barra «Grabación completa» y «Activar modo partido» pasa a un selector deslizante Entreno → Partido.
- Conectarse a Cámara: consola de etiquetado en una sola pantalla, con vistas Estándar / Compacta (PiP) / Solo etiquetado.
- Actualiza la versión Flutter a `0.1.20+44`.

## 0.1.20+43 (2026-11-28)

- Corrige un error de sintaxis en `clip_list.dart`: una secuencia `\n` literal había quedado insertada entre dos declaraciones y provocaba cuatro errores de análisis.
- Ajusta tres detalles de lint relacionados en `review_page.dart`.
- Añade una prueba unitaria para el filtro de clips originales/editados, incluidos clips todavía en descarga.
- Actualiza la versión Flutter a `0.1.20+43`.

## 0.1.20+42 (2026-11-23)

- Simplified the clip review screen to focus on playback, clip navigation, seeking and playback speed; removed drawing chips and drawing controls from the playback surface.
- Renamed the trim/annotate workspace to the unified clip editor and added previous/next frame stepping controls.
- Added a session clip-origin filter (Todos / Originales / Editados). Newly exported edited clips carry the SQLite `notes` marker `vincere:edited:v1`; original clips remain unmarked.

## 0.1.20+40

- Corrige los errores `argument_type_not_assignable` de Riverpod 3 en el guardado de etiquetas: `writeClipTag` recibe el lector genérico (`ref.read`) compatible tanto con `WidgetRef` como con `Ref`.
- Mantiene sin cambios la lógica de persistencia en SQLite y la resolución del clip por identificador de solicitud.
- Actualiza la versión Flutter a `0.1.20+40`.

## 0.1.20+39

- Evita una segunda transcodificación Media3 cuando se exporta un único clip con herramientas; copia el resultado ya renderizado y reserva la concatenación nativa para lotes de varios clips.
- Refuerza la variante Android Release con reglas R8 para Media3 Transformer/Effects, callbacks de canal de respuesta única en el hilo principal y liberación/reducción de bitmaps temporales de exportación.
- Confirma los cambios de nombre y notas volviendo a leer SQLite y mantiene las modificaciones también en la navegación entre clips; guarda etiquetas solo al pulsar Guardar.
- Muestra marcas de tiempo y chips de dibujos guardados en el visualizador; permite saltar al fotograma, editar la anotación o eliminarla desde su chip.
- Añade pruebas de regresión para el selector de etiquetas cancelable y la gestión visual de dibujos; actualiza la versión Flutter a `0.1.20+39`.

## 0.1.20+37

- Corrige el ciclo de vida de los `TextEditingController` en los diálogos de nombre de archivo y creación de carpetas de Google Drive: el controlador ahora pertenece al widget de diálogo y solo se libera cuando la ruta se desmonta. Evita la excepción `used after being disposed` y las aserciones encadenadas del `Navigator`/`build scope`; añade prueba de regresión para abrir, cerrar y volver a abrir el diálogo.
- Añade persistencia de dibujos del análisis mediante sidecars JSON junto al vídeo, con recuperación de escrituras interrumpidas, commit atómico y limpieza de temporales/sidecars al eliminar clips. Evita duplicar una marca si se cierra la revisión mientras se guarda.
- Incorpora la opción de exportar los dibujos como fotogramas congelados de 1 a 5 segundos por marca, en exportación individual, lotes, ZIP, vídeo unificado y subida de clips separados a Google Drive (Android).
- El selector de vídeo terminado de YouTube reutiliza el selector de sesión nueva/reciente; al cambiar sesión limpia el ID local anterior para evitar guardar clips en la sesión equivocada.
- Retira el acceso redundante a Biblioteca del selector de sesión compartido y mantiene el flujo de creación/continuación de sesiones.
- Mantiene el selector de sesión compartido sin el acceso redundante a Biblioteca bajo «Empezar sesión». Hace desplazables los controles de captura en pantallas compactas y corrige el cálculo de altura de vista previa para no producir límites `clamp` inválidos ni desbordamientos verticales; añade prueba contra `RenderFlex overflow`.
- Aplica la eliminación transaccional también a los sidecars y sus archivos temporales/backup; añade pruebas de regresión para persistencia, limpieza y layout compacto.
- Actualiza la versión Flutter a `0.1.20+37`.

## 0.1.20+36

- Corregido el contraste del tema claro/sistema mediante fondos adaptativos, colores semánticos y texto legible sobre etiquetas de color personalizado.
- Añadida búsqueda de sesiones por nombre combinable con filtros por equipo en la Biblioteca.
- Renombrada la opción «Exportar clip virgen» a «Exportar clip original».
- Añadidos a iOS los canales AVFoundation para exportación personalizada, diapositiva de notas, recorte/anotación y unión de vídeos con resoluciones diferentes; Android normaliza el render personalizado a H.264/AAC.
- Simplificada la interfaz de conexión: emparejamiento local automático y acceso remoto gestionado por el administrador; se conserva el transporte Relay necesario para conexiones entre redes.
- iOS habilita edición/recorte de clips tras incorporar su implementación nativa. Cámara y YouTube siguen limitadas por dependencias Android sin equivalentes iOS.

## 0.1.20+35

- Corrige los tres errores de compilación/análisis indicados por `flutter analyze` en la lectura de la preferencia de orden de clips y en el constructor de las tarjetas del selector de YouTube.
- Endurece la exportación múltiple: valida que los clips existan y que compartan el mismo formato de vídeo antes de usar `MediaMuxer`, evitando enviar muestras incompatibles al muxer nativo.
- Valida los argumentos de la llamada nativa de concatenación y garantiza la limpieza del estado de exportación ante excepciones inesperadas.
- Añade registros de diagnóstico en los caminos de exportación individual y por lotes para que los fallos de plugins/canales no queden ocultos.
- Actualiza la versión Flutter a `0.1.20+35`.

## 0.1.20+34

- Unifica el aspecto de Cámara, los controles de captura retrospectiva/manual y el selector de los dos modos de YouTube con el diseño visual del menú principal.
- Separa la navegación de la vista previa de Cámara para evitar que los controles superiores se solapen con la grabación completa.
- Añade Configuración global desde Inicio y desde el menú de navegación; centraliza preferencias persistentes de exportación y vista de Biblioteca junto a los ajustes existentes de grabación/conexión.
- Limpia las barras superiores de Biblioteca y deja la exportación como icono blanco; mueve la edición y eliminación de sesiones al listado general.
- Permite asignar equipos al crear sesiones de cámara y vídeos terminados de YouTube, cambiar el equipo al editar una sesión y filtrar la Biblioteca por equipo o por sesiones sin equipo.
- Actualiza la versión Flutter a `0.1.20+34`.

## 0.1.20+33

- Fix Android release compilation in `ClipOverlayExporter`: use `StaticLayout.height` as a property when vertically centering the notes slide.
- Remove an unused Google Drive service import reported by `flutter analyze`.
- Use the `State.mounted` guard after asynchronous gaps in the library export flow.

## 0.1.20+32

- Corrige errores de compilación detectados por `flutter analyze`: imports de Drift, `defaultTargetPlatform`, `showTagDialog` y `Uint8List`.
- Corrige el acceso a metadatos de clips usando directamente el modelo `ClipRow` y añade comprobaciones de `mounted` después de operaciones asíncronas.
- Elimina warnings de imports sin uso, aserciones no necesarias, comparaciones nulas imposibles y código muerto detectados en el análisis.
- No actualiza dependencias ni modifica el esquema de la base de datos.

## 0.1.20+31

- Limpieza de `flutter analyze` (errores de compilación y avisos), `path`/`meta` declarados como dependencias.
- Soporte iOS (rol Visor): carpeta `app/ios` completa, permisos, Bonjour, audio en segundo plano, Podfile (iOS 15), Google Sign-In.
- Workflow `ios-build.yml`: IPA sin firmar en un runner macOS de GitHub Actions.
- `.gitignore` completo y árbol listo para `git push`.

## 0.1.19+30

- Google Drive: diagnóstico de firma (SHA-1), ID de cliente web pasado en todas las compilaciones, renovación de token ante 401, comprobación real del permiso de Drive y mensajes de error claros.
- Segundo plano: servicio en primer plano + WakeLock/WifiLock para que el entrenador mantenga la conexión y el búfer con la pantalla apagada; ajuste de ahorro de batería.
- Conexión por internet: servidor relay (`relay/`), túnel cifrado por TLS entre visor y cámara, WebRTC con STUN/TURN, mismo QR/código de 6 dígitos.

## 0.1.19+29

- Ajusta los permisos de galería para Android 8.1–actual, incluidos permisos multimedia de Android 13+ y acceso parcial de Android 14+.
- Añade nombre personalizado a exportaciones individuales y por lotes.
- Permite crear y seleccionar directamente carpetas de Google Drive durante la subida.
- Permite editar nombre, fecha/hora, notas y etiquetas de un clip desde su pantalla de reproducción en Biblioteca.

## 0.1.18+28

- Ajuste de composición de intros en Media3 (secuencia de vídeo).
- Política de actualizaciones y conservación de datos locales documentada.
- Modelo de datos para usuarios, perfiles y futuros clubes documentado; backend remoto pendiente de configuración Firebase.

## VincereHandball Android 0.1.17+26

- Navegación: se elimina el botón global flotante de tres puntos y se integra un menú de tres líneas en la barra superior de las pantallas, junto al control de volver. La pantalla de cámara mantiene sus controles de captura; el menú aparece dentro de su zona de navegación.
- YouTube: se unifica el color azul de tarjetas y campos con la identidad visual de la aplicación y se permite elegir cualquier plantilla/preset de etiquetas antes de guardar cortes.
- YouTube terminado: se sustituye el cliente `android_vr` por el cliente estándar `android` de yt-dlp para evitar el camino que está provocando respuestas HTTP 403 en determinados vídeos. Los valores negativos de progreso y ETA se tratan como desconocidos y no se muestran.
- Biblioteca: las exportaciones individuales, los vídeos unificados y las subidas a Google Drive preguntan si se quieren incluir las intros configuradas. El ZIP de clips individuales mantiene la exclusión solicitada.

## VincereHandball Android 0.1.17+25

- Corrección de compilación del exportador de intros: se crea la secuencia de Media3 con `EditedMediaItemSequence.withAudioAndVideoFrom(...)` y se entrega a `Composition.Builder` como lista de secuencias. Se conserva la concatenación de intros antes del clip y el rótulo sobre el clip principal.

## VincereHandball Android 0.1.17+24

- Corrección de compilación en el diálogo de intros: se elimina `mainAxisSize`, parámetro no admitido por `Wrap`. Sin cambios en el comportamiento de exportación.

## VincereHandball Android 0.1.17+23

- Modernización del menú principal manteniendo la identidad y el degradado azul.
- Menú global de navegación con tres puntos disponible sobre todas las pantallas principales.
- Fondo degradado azul común como fondo base de las páginas; las pantallas de YouTube adoptan el mismo estilo visual.
- Descarga de vídeos terminados de YouTube: selección de formatos más tolerante, clientes alternativos y soporte de emisiones archivadas.
- Configuración de vídeos introductorios por etiqueta/jugador en la exportación de clips. Las intros elegidas se concatenan antes del clip; si no se asigna ninguna, la exportación conserva el comportamiento anterior.

## 0.1.16+22
- El apartado YouTube ahora separa «Directo de YouTube» y «Vídeo terminado de YouTube» con acceso rojo desde el menú.
- Se añade descarga temporal de vídeos terminados, reproducción a 0,25×/0,5×/1×, avance/retroceso, selección de fragmentos y guardado de cortes etiquetados en una sesión nueva de la biblioteca.
- Se añade precarga del runtime yt-dlp y se reducen los reintentos de resolución del directo para intentar acortar la espera inicial.
- Se incorpora una flecha de regreso explícita en los formularios de conexión a cámara (dirección y código).

## 0.1.15+21
- Biblioteca: la edición de sesión permite cambiar nombre, equipo y carpeta/plantilla de etiquetas; se puede reasignar una plantilla también a entrenamientos importados desde Google Drive sin alterar las etiquetas históricas de los clips.
- Navegación: se añade un botón visible para volver al menú desde Añadir cámara y desde la pantalla inicial de Conectarse a cámara.
- YouTube: se guarda localmente un historial de hasta 10 enlaces conectados correctamente; permite reutilizarlos, copiarlos o borrar el historial. No se envían enlaces a ningún servidor.
- Cuentas: se mantiene la arquitectura Firebase documentada, pendiente de la configuración del proyecto Firebase del propietario. No se presenta un login ficticio ni se altera el perfil/Drive que ya funciona.

## 0.1.14+20
- YouTube Release: R8 conserva las clases del wrapper yt-dlp y Apache Commons Compress usadas dinámicamente; las reglas también se propagan desde el plugin Android local.
- Google Drive: documentación ampliada para resolver el bloqueo de cuentas que no están en la lista de testers y para solicitar verificación OAuth en producción.
- Perfil: se añade una propuesta de arquitectura de cuenta real y sincronización multi-dispositivo con Firebase Authentication, Firestore y Cloud Storage. No se activa aún hasta que exista el proyecto Firebase del propietario.

## 0.1.13+18
- Biblioteca: importación de sesiones desde Google Drive y subida a Drive de clips seleccionados en formato unificado o separado, con manifiesto de etiquetas para nuevas subidas.
- Revisión: botones laterales para navegar entre clips, manteniendo gesto de deslizamiento y navegación superior.
- YouTube: selección del recorte de imagen completa, cuadrante superior izquierdo/derecho o panorama inferior; manejo y diagnóstico mejorados de errores de carga nativa en Release.

## 0.1.12+17 — navegación, recorte y anotaciones

- La revisión de clips permite deslizar horizontalmente para pasar al clip anterior/siguiente de la lista visible, sin salir del reproductor. Se mantienen también controles de flecha.
- Nuevo editor «Recortar y anotar»: selección de inicio y final, vista previa, dibujo libre con colores, deshacer y limpiar.
- El exportador nativo Media3 genera un MP4 recortado con los dibujos incrustados en todos los fotogramas. El resultado se guarda como un clip nuevo en la misma sesión, copia también las etiquetas y no altera el original.
- Google Sign-In muestra un mensaje de configuración claro cuando falta `GOOGLE_SERVER_CLIENT_ID`; se documentan los argumentos de ejecución para Android Studio y Flutter.

## 0.1.9+14

- Biblioteca: ahora se pueden cambiar el nombre de cada sesión y asignarle un equipo del catálogo local; la asociación se guarda por ID de equipo y sesión.
- Biblioteca: edición del nombre de cada clip y selección de varias etiquetas simultáneas, conservadas en la base de datos.
- Las exportaciones individuales, los MP4 unidos y los ZIP aplican las etiquetas arriba a la izquierda y el nombre del clip arriba a la derecha directamente sobre los fotogramas del MP4.
- La exportación de rótulos se procesa de forma asíncrona en el hilo de aplicación de Android, conforme al modelo de ejecución de Media3 Transformer.
- Cámara y YouTube comparten los mismos controles de captura retrospectiva y grabación manual INICIAR/DETENER; la barra de etiquetas admite varias etiquetas por acción.
- YouTube adopta el mismo panel de directo, controles y lista de clips que la conexión a cámara; se impide desconectar o salir mientras hay un clip manual activo o guardándose.
- La barra de etiquetado posterior al guardado permanece visible 12 segundos para facilitar la selección múltiple.
- Se amplían las pruebas de persistencia y selección múltiple de etiquetas.

## 0.1.8+13

- Corregido el empaquetado Android con AGP 9: `extractNativeLibs` deja de declararse en el manifiesto y `jniLibs.useLegacyPackaging` se configura desde Gradle.
- Excluido `libpython.zip.so` del proceso NDK strip, ya que contiene el archivo ZIP de la biblioteca estándar de Python y no es una biblioteca ELF convencional.
- Las miniaturas prueban varios fotogramas y tiempos del MP4 fragmentado, usan extracción escalada compatible con API 27 y regeneran archivos JPEG existentes si están dañados.
- La cuadrícula y la lista muestran el título del clip arriba a la derecha de la miniatura y sus etiquetas arriba a la izquierda.

## 0.1.7+12

- Añadido el modo «Directo de YouTube»: el enlace se resuelve en el propio dispositivo mediante yt-dlp, sin cámara IP, salida RTMP adicional ni ordenador intermedio.
- La reproducción HLS/HTTP del directo se decodifica con Media3 y alimenta el motor H.264/fMP4 que ya utiliza la captura Android.
- Búfer circular de 75 segundos; accesos rápidos para guardar los últimos 10, 20 o 30 segundos y grabación manual INICIAR/DETENER (máximo 60 segundos).
- Los clips se guardan en la sesión activa de la biblioteca y liberan la copia temporal nativa solo después de confirmar el almacenamiento.
- Servicio en primer plano usa el tipo `mediaPlayback` para el origen YouTube; el origen de cámara conserva el tipo `camera`.
- Compatibilidad Android mínima conservada en API 27. La extracción depende de los cambios de YouTube y debe validarse con un directo real en SM-T580.

## 0.1.6+10

- El menú principal vuelve a mostrarse al iniciar la aplicación, aunque hubiera un rol guardado; el fondo degradado queda visible como fondo habitual.
- Reducido el logotipo V del menú de 84 a 58 px para que encaje mejor en la cabecera.
- Añadido acceso directo a «Biblioteca de clips» desde el menú Android, con texto localizado en español e inglés y ruta protegida en plataformas que no tienen biblioteca persistente.
- Eliminada la liberación prematura de `TextEditingController` en los diálogos de equipos, categorías, jugadores y ejercicios. Los campos conservan el estado mediante `initialValue`/`onChanged` y se destruyen con el subárbol del diálogo, evitando que sigan conectados durante la animación de cierre.
- Añadidas pruebas de regresión para el menú con rol guardado y para alta de categorías/ejercicios.

## 0.1.5+9

- Biblioteca de clips con vistas de cuadrícula y lista intercambiables.
- Miniaturas JPEG generadas bajo demanda en Android mediante MediaMetadataRetriever y almacenadas junto a cada vídeo para reutilizarlas sin regenerarlas.
- Búsqueda dentro de la sesión por título, notas y etiqueta; filtros por etiqueta y ordenación por fecha o título.
- La cuadrícula y la lista muestran miniaturas reales cuando están disponibles y un marcador si el vídeo no permite extraer un fotograma.
- Borrado de clips y sesiones con confirmación, incluyendo la miniatura asociada; los archivos se apartan de su ruta activa antes de eliminar los registros.
- Se mantienen los identificadores, las rutas y el esquema actual de la biblioteca; no requiere migración de base de datos.

## 0.1.4+8

- Añadida gestión de categorías de jugadores por equipo, con alta, renombrado y eliminación.
- Los jugadores se pueden asignar a una categoría; al eliminar una categoría se conservan los jugadores como «Sin categoría».
- Añadido un catálogo de ejercicios por equipo, con alta, edición y eliminación.
- Añadidas categorías de ejercicios configurables y asignación de ejercicios a categorías.
- Los equipos nuevos incluyen el catálogo inicial de cinco ejercicios de la grabadora de escritorio.
- Migración automática de los equipos y jugadores ya guardados en la versión anterior, sin perder dorsales.
- El reproductor muestra el número de fotograma y permite saltar ±1, ±5 y ±10 fotogramas.
- Añadidas traducciones en español e inglés para los nuevos controles del reproductor.

## 0.1.3+7

- Menú principal con degradado azul oscuro y logotipo ligeramente más pequeño.
- Etiquetas del menú más explícitas: «Añadir cámara» y «Conectarse a cámara».
- Acción de cámara renombrada a «Activar modo partido».

# Changelog

## VincereHandball Android 0.1.1+5

- Solucionado un fallo de compilación Kotlin en Windows cuando el proyecto está en una unidad (por ejemplo D:) y el caché de Pub en otra (por ejemplo C:).
- Desactivada la compilación incremental Kotlin para evitar el error `this and base files have different roots` en los plugins Android.
- Ejecutada la compilación Kotlin dentro del proceso Gradle para evitar estados obsoletos del daemon durante esta compilación.
- Se mantiene `minSdk 27` y las correcciones de localización de la versión anterior.



## VincereHandball Android 0.1.1+4

- Fixed the localization source files: added the 10 missing laboratory diagnostic translations to both Spanish and English ARB files.
- Ensured `flutter gen-l10n` generates the `AppLocalizations` getters used by `spike_page.dart`, avoiding the `labEncodedFrames` and related compile-time errors.
- Bumped the Android build number to 4.

## VincereHandball Android 0.1.1+2

- Lowered Android minSdk from API 29 to API 27 (Android 8.1).
- Added the legacy Camera2 capture-session path for API 27 and API 28.
- Guarded the API 29 camera-session capability query, thermal monitoring and encoder B-frame option.
- Added API 27/28 video saving to `Movies/VincereHandball` using legacy read/write storage permissions and MediaScanner.
- Set Spanish as the first-install language; an explicit System choice now persists independently from the default.
- Localized the camera streaming state and diagnostic Lab screen in Spanish and English.
- Updated setup and validation documentation for Android 8.1+.

## VincereHandball Android 0.1.0+1

- Rebranded the InstantReplay-based Android Camera and Viewer app as VincereHandball.
- Added the Vincere visual identity to launcher icons, splash screen, web/PWA icons and role-selection screen.
- Switched the interface colour scheme to midnight navy with cyan and magenta accents.
- Renamed the Android app ID to `com.vincerehandball.mobile` and Flutter package to `vincere_handball`.
- Updated visible device name, QR/compatibility messages, recording notifications, clip names and video gallery folder.
- Changed local network discovery service to `_vincerehandball._tcp` for branded builds.
- Preserved core camera capture, H.264 replay buffer, WebRTC live view, viewer, clip library, tags and slow-motion review.
- Kept the original Apache-2.0 license and added source attribution in `NOTICE`.


## 0.1.11+16 — plantillas, perfil y Google Drive

- La gestión de plantillas de etiquetas deja de ofrecer importación desde JSON: ahora se crean desde la app y se pueden editar, reordenar, añadir y retirar etiquetas. Las etiquetas retiradas se archivan para conservar su referencia en clips existentes.
- Nuevo apartado Usuario / Perfil con nombre, correo, foto local y conexión de Google Drive.
- Nuevas subidas a Drive: entrenamiento completo como clips MP4 dentro de una subcarpeta, o sesión unificada en un único MP4 con rótulos.
- No se cambia la captura, el acceso a la biblioteca ni los flujos de exportación locales existentes.


## VincereHandball Android 0.1.17+27

- Added an explicit “Configurar intros por etiqueta” action in each session’s Library toolbar, so intro videos can be assigned without having to discover the small control in the clip review toolbar.
- Added export-time setup prompts in both the Library and single-clip review flows when no intro mapping exists, and a clear prompt when selected clips have no matching intro assignments.
- Kept the include-intros confirmation for exports that have matching configured intros; ZIP exports remain intentionally excluded.
- Redesigned the landing screen as a responsive, two-column sports-team dashboard inspired by the modular navigation patterns of iSquad Staff, while retaining VincereHandball branding, logo, navy/blue gradient and accent colours.
- Refined shared card and button corner radii/typography for a more consistent interface.
- No changes to camera capture, replay engine, YouTube download implementation or Google Drive authentication.


## 0.1.20+38

- Fix: telestrator stroke points are immutable snapshots and extending a stroke creates a new growable copy, preventing `Cannot add to an unmodifiable list`.
- Fix: clip editor serializes a deep, growable drawing snapshot before invoking the native trim/annotate channel.
- Library: remove the per-session overflow menu; session deletion is now offered in the session editor with the existing confirmation dialog.
- Library: keep the select-all action visible in the session clips AppBar.
- Player: add 1.5x and 2.0x playback speeds; horizontal dragging on the video now scrubs only and never switches clips.


## VincereHandball 0.1.20+41

- Fix Android Release Kotlin compilation: `ClipConcat` reports the generated output path through its success callback; `MainActivity` now accepts and returns that path instead of using a zero-argument callback.
- Keep the `instant_replay/export` MethodChannel response consistent with the `ClipConcat.concat` callback contract.
