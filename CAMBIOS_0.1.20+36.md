# Cambios de VincereHandball 0.1.20+36

## Tema y Biblioteca
- Adapta el degradado principal, superficies, textos e iconos al tema claro/oscuro/sistema; oscurece el color terciario en claro para mejorar la lectura de estados pequeños.
- Ajusta el color del texto de las etiquetas según el fondo elegido por el usuario, tanto en miniaturas como en los overlays exportados.
- Corrige un texto de ayuda de Cámara que conservaba un gris oscuro sobre el panel oscuro.
- Añade búsqueda en tiempo real por nombre de sesión y chips por equipo combinables, incluyendo «Todos» y «Sin equipo».
- Mantiene la asignación/cambio de equipo desde la gestión de sesiones.
- Renombra el botón «Exportar clip virgen» a «Exportar clip original» sin transformar el archivo original.

## Exportación
- Aísla el trabajo temporal de cada exportación individual, ZIP y vídeo unificado con carpetas únicas, evitando borrados cruzados entre operaciones concurrentes.
- Normaliza también la exportación personalizada Android a H.264/AAC y fuerza la transcodificación cuando combina intros, diapositivas o clips con perfiles/resoluciones diferentes; el texto se dibuja con fuentes sans-serif del sistema, sin depender de una fuente externa o de filtros FFmpeg.
- Valida los archivos de entrada, nombres de salida, elementos ZIP y resultado final.
- Sustituye el concatenador Android basado en `MediaMuxer` por Media3 Transformer, que transcodifica a un formato MP4 común y conserva las pistas de audio presentes. La reserva de destinos se hace de forma atómica para que una exportación duplicada no borre el archivo de otra que ya está en curso.
- Implementa en iOS con AVFoundation `overlay`, `trimAnnotate` y `concat`: intros, etiquetas, título, diapositiva de notas de cinco segundos, recorte, trazos, unión de clips con distintas resoluciones y validación del MP4 de salida. La resolución común se elige por la mayor fuente disponible para que una intro pequeña no degrade el vídeo principal.
- Conserva sin cambios el camino de exportación original cuando el usuario selecciona «Exportar clip original».

## Conexión e iOS
- Simplifica la UI de conexión: el emparejamiento local sigue siendo automático; el acceso remoto se presenta como una opción para otras redes preparada por el administrador.
- Conserva el motor Relay porque es necesario para conexiones por Internet/datos móviles; se retira de la interfaz de configuración normal la edición manual de URL técnica.
- Habilita en iOS la edición y exportación personalizada de clips que ya tiene implementación AVFoundation.
- No habilita falsamente el rol Cámara ni YouTube en iOS: las implementaciones existentes dependen de Camera2/MediaCodec/Media3 y herramientas nativas Android. Requieren una implementación iOS separada para alcanzar paridad completa.
- Actualiza `.github/workflows/ios-build.yml` para analizar desde `app/`, escribir siempre la configuración OAuth iOS (sin dejar placeholders cuando no hay IDs) y generar un IPA sin firma. Incluye plantilla de `ExportOptions.plist` para una futura compilación firmada.
- Añade `GUIA_GITHUB_ACTIONS_IOS_PASO_A_PASO.md` y actualiza `IOS_SETUP.md` y `RELAY_SETUP.md`. La guía explica cómo subir el código, ejecutar Actions, descargar el artefacto, configurar Google OAuth y preparar la firma Apple.

## Validación de esta entrega
- YAML de workflow y `pubspec.yaml`: parseados correctamente.
- Proyecto Xcode (`project.pbxproj`) y `Info.plist`: validación plist correcta.
- Swift: análisis sintáctico (`swiftc -frontend -parse`) correcto.
- No se ha podido ejecutar `flutter analyze`, tests Flutter ni una compilación iOS real porque este entorno no incluye Flutter/Dart ni un runner macOS/Xcode. No se certifica cero errores del analizador ni paridad total de iOS sin esa compilación y pruebas en dispositivos.
