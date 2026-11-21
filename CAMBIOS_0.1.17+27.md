# Cambios — VincereHandball Android 0.1.17+27

## Biblioteca e intros
- Nuevo acceso visible en la barra superior de cada sesión: icono de película, “Configurar intros por etiqueta”. También se ofrece configurar la intro desde el propio flujo de exportación de un clip individual cuando aún no hay ninguna asignada.
- Permite seleccionar un vídeo de la galería para cada etiqueta, ver el archivo asignado, quitarlo y guardar la configuración en almacenamiento local persistente.
- Al exportar, si no existe configuración, pregunta si se quieren configurar las intros. Si existen asignaciones pero no corresponden a las etiquetas de los clips seleccionados, informa y ofrece revisar la configuración.
- Si hay intros asociadas a los clips, pregunta si se quieren incluir antes de exportar, tanto desde la Biblioteca como desde la pantalla de revisión del clip.
- Se mantiene la exclusión de intros en el ZIP de clips individuales.

## Interfaz
- Pantalla inicial reorganizada como panel modular de accesos, con tarjetas de navegación, iconografía y diseño adaptable a móvil/tablet.
- Se conserva el logotipo, degradado azul marino y acentos de VincereHandball.
- Ajustados radios y peso tipográfico de tarjetas y botones del tema compartido.

## Validación
- No se ha podido ejecutar `flutter analyze`, tests ni build APK en este entorno por no disponer de Flutter/Dart SDK.
- Debe probarse en Android la selección/guardado de una intro, la confirmación de inclusión y la exportación de un clip y de un vídeo unificado.
