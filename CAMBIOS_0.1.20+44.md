# Cambios 0.1.20+44 — usabilidad y diferenciación visual

## 1. Configuración
- **Exportación integrada**: se elimina el botón «Configurar exportaciones» (y la acción de la barra flotante). Rótulos en esquinas, intros (general y por etiqueta), diapositiva de notas (plantilla y colores), marca/logo y dibujos del análisis se editan dentro de la pestaña *Exportación* y se guardan al instante (`export_settings_section.dart`). El diálogo `showClipExportSettingsDialog` se conserva solo para la biblioteca.
- **Guardado rediseñado** (`save_presets_controls.dart`): línea de tiempo del clip (antes / pulsación / después), selector de duración con lectura digital, fichas numeradas para los botones rápidos (máx. 3) y dial segmentado OFF/+1…+5 s para la imagen posterior.
- **Permisos del sistema**: nueva sección *Permisos* (`permissions_panel.dart`) con Cámara, Micrófono, Almacenamiento/Galería, Notificaciones/Segundo plano y Red local. Estado Concedido / Parcial / Denegado / Permanente; al pulsar se vuelve a pedir si es posible o se abre una guía de 3 pasos y `openAppSettings()`. Se refresca al volver de Ajustes.

## 2. Añadir Cámara
- Eliminada la barra negra «Grabación completa»: en reposo solo queda el botón Grabar sobre el visor; al grabar aparece una píldora translúcida con el reloj.
- «Activar modo partido» sustituido por un selector **ENTRENO → PARTIDO** que se desliza (evita oscurecer la pantalla con un toque accidental).

## 3. Conectarse a Cámara (consola sin scroll)
- Nueva `LiveConsole` (`live_console.dart`): cabecera con selector de vista **Estándar / Compacta (PiP) / Solo etiquetado** (se recuerda) y acceso a *Clips*.
- Guardar, 10/30/60 s, clip manual y botonera de etiquetado rápido (cuadrícula que se ajusta al alto) visibles a la vez. La lista de clips se abre desde la cabecera.
- `ClipCaptureControls(strip: true)` y `QuickTagPad(grid: true)` son opcionales; YouTube Live sigue con su layout.

## Validación
Este entorno no dispone de Flutter/Dart: **no se ha podido ejecutar `flutter analyze` ni `flutter test`**. Ejecutar ambos en el entorno del proyecto antes de publicar.
