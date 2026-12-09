# Especificación: telestrator temporal (freeze y ventana dinámica)

Referencias: KlipDraw, Once Sport Analyser, Coach's Eye.

## 1. Principios
1. Ningún dibujo queda fijo todo el clip por defecto: todo elemento tiene modo `freeze` o `window`.
2. Tiempos persistidos en ms del vídeo **fuente**. Recorte, velocidad y freezes son transformaciones posteriores.
3. Vista previa y exportación (Dart, Android Media3, iOS AVFoundation) comparten la misma regla de visibilidad.
4. Modelo y planificador en Dart puro (sin `dart:ui`, Drift ni Riverpod).

## 2. Modelo `TelestratorElement`
Una capa = un snapshot de `drawings[]` del sidecar `<clip>.drawings.json`, con campos aditivos (se mantiene `version: 1`):

```json
{ "id": "uuid", "atMs": 12340, "endMs": 12373,
  "strokes": [ { "color": 0, "points": [[x,y]], "width": 5, "opacity": 1, "group": "g1", "anchor": [x,y], "track": [[t,x,y]] } ],
  "timing": { "mode": "freeze|window", "startMs": 12340, "freezeMs": 2000, "endMs": 14840 },
  "origin": "authored|migrated" }
```
- `endMs` de nivel superior conserva su semántica legada (fin del intervalo del fotograma en freeze). **Nunca** es el fin de una ventana; esa vive en `timing.endMs` (exclusivo).
- Freeze: `startMs` = fotograma mostrado; `freezeMs` 1000..5000 (defecto 2000; selector 2/3/4 s); sin `track` (se ignora, se usa `anchor`).
- Window: `startMs`–`endMs` (defecto 2500 ms, mínimo UI 500 ms). `track.t` relativo a `timing.startMs`; eje en tiempo fuente. Al grabar "Seguir": `endMs = max(endMs, startMs + track.durationMs)`.

## 3. Migración en lectura (sin migración masiva)
| Entrada legada | Resultado |
|---|---|
| sin `timing`, sin `track` | `freeze`, `startMs=atMs`, `freezeMs` ausente (usa ajuste global `drawingPauseSeconds`) |
| sin `timing`, con `track` | `window`, `endMs = atMs + max(track.durationMs, 2500)` |
| `atMs` inválido | 0; sin trazos: se descarta |
| `timing` inválido | modo desconocido→freeze; `freezeMs` clamp 1000–5000; ventana inválida→2500 ms |

Fusión en el almacén: solo se fusionan capas `freeze` del mismo fotograma; las ventanas nunca; `replaceAt`/`removeAt` por `id`.

## 4. Semántica de tiempos
- `S` tiempo fuente; `R = S - T0` relativo al recorte; un freeze en `R=f` inserta `h` ms en la salida y desplaza lo posterior.
- Freeze: se reproduce hasta el pts del fotograma F (exclusivo), se muestra F durante `h`, se reanuda desde F: el fotograma F se repite un fotograma tras el hold (decisión aceptada y consistente entre vista previa, Android e iOS; reanudar en F+1 arriesga A/V y el comportamiento histórico de `FreezePoint`, y los vectores `pieces` fijan `Play(F, …)` tras el `Freeze(F)`). Dart envía `atMs` alineado al pts (`FrameTimeline`). Cuantización: el editor alinea `atMs` de los freezes (al crear, mover y entrar en Pintar) a la malla de fotogramas con `FrameTimeline.alignMs`. Los clips guardados son MP4 no fragmentado, así que normalmente no hay timeline exacto (`moof`) y se usa una malla uniforme a 30 fps (el editor no conoce el fps real; `video_player` no lo expone). Error residual: menos de un fotograma (≤ ~33 ms a 30 fps; algo mayor en vídeos de 25/60 fps). Los exportadores nativos vuelven a alinear al fotograma más cercano (error máximo medio fotograma) y Android reintenta la extracción (±33 ms / sync).
- `freeze` visible solo durante el hold de su `FreezePoint`; `window` visible si `startMs <= S_out < endMs`, también durante un hold dentro de la ventana (track evaluado en `f - startMs`, inmóvil).
- Los `holdMs` no se escalan con la velocidad; las ventanas sí duran `(end-start)/rate` en salida.
- Duración salida = Σ(Play/rate) + Σ holds. Audio silenciado durante el freeze (ya así en ambas plataformas).
- `FreezePoint` manual (pausa limpia) y freezes de elementos se unifican en Dart en una lista `freezePoints[]`; en el mismo fotograma se fusionan con `holdMs = max`.
- Payload `trimAnnotate`: cada trazo admite `visibility` opcional en eje `R`: `{"kind":"window","startMs":..,"endMs":..}` o `{"kind":"freeze","atMs":..}`. Sin `visibility` = siempre visible (compat).

## 5. Casos límite
Freeze en último ms → se clampa al último fotograma, hold tras el último Play. Freeze en R=0 → primera pieza. Fuera del recorte → no se exporta (se conserva en sidecar). Misma fotograma → un hold `max`. Ventana parcialmente fuera → se recorta a `[T0,T1)`; si <1 fotograma, no se exporta. Clip corto → `endMs = T1`. Seek atrás/bucle → visibilidad pura de la posición; se rearman los disparos. `holdMs` fuera de rango → clamp.

## 6. Vista previa
Al disparar un freeze: pausa, `seekTo(startMs)`, muestra lienzo, tras `holdMs` reanuda con lienzo limpio. Ventanas evaluadas con el reloj estimado. La mini línea de tiempo aparece también en modo Pintar. Seleccionar una capa hace seek+pausa.

## 7. UX (Apple HIG, `theme.dart` / `ui_kit.dart`)
- Barra Pintar: segmented «Congelar | Ventana». Congelar → 2 s | 3 s | 4 s. Ventana → stepper `− 2,5 s +` (pasos de 0,5 s). Háptico `selectionClick`, respeta `disableAnimations`, objetivos 44 pt.
- Mini línea de tiempo de capas (56 pt) bajo el vídeo: píldoras `window` con asas arrastrables; marcadores `freeze` con duración; seleccionar / mover / borrar; carriles apilados; capas fuera del recorte atenuadas.

## 8. Criterios de aceptación (resumen)
Migración (sin timing→freeze; con track→window; `endMs` legado nunca fin de ventana); fusión solo de freezes del mismo fotograma; planificador: salida `L+h`, hold no escalado por velocidad, freeze en R=0 y R=L sin piezas vacías, merge `max`; visibilidad `[start,end)`; freeze solo en su hold; ventana activa durante hold; vectores compartidos Dart/Kotlin/Swift; nativo: audio ≈0 en el hold, ruta solo-recorte intacta; UI: selector fija `freezeMs`, asas cambian `endMs` (mín 500 ms); `flutter analyze` 0 errores.

## 9. Puntos abiertos
`durationMs` del clip guardado (¿duración real de salida?); reapertura de un clip ya renderizado sin reaplicar speed/freezes; `freezeMs` legado ausente usa ajuste global; límite de capas (30) y aviso si Σholds > 20 s.

### Limitaciones conocidas (auditoría QA)
- **Ruta `overlay` (compartir/galería/exportar desde la biblioteca)**: Android (`ClipOverlayExporter` + `TelestratorPayload`) e iOS (`ClipMedia.drawingPayload` + `renderOverlayVideo`) aplican la misma regla que el editor: las capas `freeze` pausan en su fotograma durante su `freezeMs` (o la pausa global si el sidecar es legado) y solo se ven en ese hold; las `window` no pausan, se ven en `[startMs, endMs)` con su `track`, también durante un hold que caiga dentro. En Android las ventanas son un `OverlayEffect` (`EditOverlay`) por segmento y las activas durante un hold se pintan en el fotograma fijo sin movimiento; en iOS el payload se convierte a trazos con `visibility` y `Analysis` y reutiliza la ruta de `trimAnnotate` sobre el clip completo. La ruta iOS nunca se ha compilado ni ejecutado en este entorno.
- **Solape de velocidades**: el último segmento que cubre un instante gana, igual en vista previa y exportación nativa.
- **Freeze en R=L**: se dispara en la vista previa antes de detener la reproducción en el fin del recorte.
- **Sidecar**: las escrituras de `replaceAt`/`removeAt`/`append` se serializan por clip.
- **Vectores compartidos**: `app/test/vectors/telestrator_vectors.json` (`visible`, `exportVisibility`, `planFreezePoints`, `pieces`). Dart: `test/viewer/telestrator_vectors_test.dart`. Kotlin: `app/android/app/src/test/.../TelestratorVectorsTest.kt` (`visible` y `pieces`; `./gradlew :app:testDebugUnitTest`). Swift: `app/ios/RunnerTests/RunnerTests.swift` (mismas secciones; pendiente de ejecutar en un Mac, no ejecutable aquí).
