# Correcciones posteriores a 0.1.20+38-watermark-export

## Correcciones del análisis estático reportado

- Sustituidos los dos usos de `Icons.movie_off_outlined` por `Icons.videocam_off_outlined` en la gestión de intros de equipos y jugadores.
- Eliminados los imports no utilizados de `library_page.dart` y `review_page.dart`.
- Eliminadas aserciones de no-null innecesarias en la limpieza de exportaciones.
- Reordenada la lectura de `AppLocalizations` para no utilizar `BuildContext` después de una espera asíncrona.
- Simplificado el parámetro sin uso del constructor de listas de categorías.

## Corrección de dibujos y exportación

- Cada dibujo guarda el inicio y el final exclusivo del fotograma seleccionado.
- Se agrupan los trazos guardados sobre un mismo intervalo de fotograma, también cuando las marcas de tiempo tienen pequeñas diferencias.
- El exportador sustituye el intervalo del fotograma seleccionado por la pausa anotada, en lugar de insertar la pausa antes y reproducir después el fotograma original.
- Las etiquetas repetidas se normalizan por nombre antes de pintarse.
- El nombre del clip no se vuelve a pintar si ya lo añade la marca de agua en la imagen congelada.
- Añadidas pruebas de regresión para el primer dibujo, copias profundas, agrupación por fotograma, normalización de sidecars antiguos y límites del fotograma.

## Personalización de plantillas

- Añadidas previsualizaciones visuales de Pizarra táctica, Minimalista oscuro y Tarjeta deportiva.
- Los campos HEX de las diapositivas de notas y de las intros permiten abrir un selector HSV con muestra, controles y paleta rápida.
- Los campos siguen admitiendo edición manual del código HEX.

## Validación

El entorno donde se preparó este paquete no dispone de Flutter ni Dart. Por ello no se declara `flutter analyze` ni `flutter test` como ejecutados. Deben ejecutarse desde `app/` con el SDK del proyecto. La revisión estática y las comprobaciones nativas parciales se documentan en la entrega.
