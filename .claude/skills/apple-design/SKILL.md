---
name: apple-design
description: Reglas de diseño estilo Apple HIG aplicadas a la app Flutter de VincereHandball. Usar al crear o ajustar pantallas, widgets de UI o microinteracciones, respetando app/lib/app/theme.dart.
---

# Apple HIG aplicado a Flutter (VincereHandball)

Fuente de verdad de colores y tipografía: `app/lib/app/theme.dart` (tres apariencias: Claro, Oscuro y Azul Vincere). No hardcodear colores: leerlos de `Theme.of(context).colorScheme` o de `VincerePalette.of(context)`.

## Principios
- **Claridad:** jerarquía tipográfica clara, texto con contraste mínimo 4.5:1 (ya garantizado por `AppTheme._readable`).
- **Deferencia:** el contenido manda; la UI de apoyo (bordes, sombras, fondos) se mantiene sutil.
- **Profundidad:** usar capas de superficie (`surfaceContainer*`) en lugar de sombras pesadas.

## Reglas concretas
- **Área táctil mínima:** 44×44 pt en iOS, 48×48 dp en Android. El tema ya fija `MaterialTapTargetSize.padded`; no reducir tamaños de botones (`minimumSize` 64×56).
- **Radios:** tarjetas 19, botones/inputs 14, diálogos 24. Mantener coherencia con `theme.dart`.
- **Tipografía:** `Roboto` (tema). Usar los estilos de `textTheme`; no fijar tamaños sueltos salvo casos justificados. Respetar el escalado de texto del sistema (no bloquear `textScaler`).
- **Iconos:** tamaño mínimo 24 dp; etiqueta semántica (`tooltip` o `Semantics`) en botones solo-icono.
- **Navegación:** respetar gestos de retroceso del sistema; no ocultar la barra de estado sin motivo (usar `systemOverlayStyle` del tema).
- **Movimiento:** animaciones cortas (150–300 ms), curvas `easeOutCubic` o similares; sin rebotes exagerados. Respetar `MediaQuery.disableAnimations` cuando sea posible.
- **Feedback:** usar `HapticFeedback` ligero en acciones confirmadas (ya importado en `theme.dart`), no en cada scroll.
- **Modos:** toda pantalla nueva debe verse bien en Claro, Oscuro y Azul Vincere.

## Checklist antes de dar por terminada una pantalla
1. Colores desde el tema, no literales.
2. Áreas táctiles ≥ 48 dp.
3. Probada en las tres apariencias.
4. Texto legible con escalado de sistema grande.
5. `cd app && flutter analyze` con 0 errores.
