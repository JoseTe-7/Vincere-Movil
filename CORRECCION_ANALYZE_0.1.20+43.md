# Corrección del análisis — 0.1.20+43

## Error bloqueante corregido

En `app/lib/features/viewer/ui/clip_list.dart` se había escrito literalmente `\n` entre la lectura del filtro de etiquetas y la del filtro de origen. Dart interpretaba la barra invertida y la letra `n` como tokens sueltos, generando los cuatro errores de sintaxis comunicados. Se ha sustituido por un salto de línea real.

## Ajustes adicionales

- Se han corregido tres detalles de lint en `review_page.dart` (bloque `if`, parámetro comodín repetido y comprobación de `mounted` tras una operación asíncrona).
- Se añadió cobertura unitaria para los filtros Todos / Originales / Editados, verificando que los clips todavía pendientes se mantienen visibles.
- Se actualizó `app/pubspec.yaml` a `0.1.20+43`.

## Validación

Este entorno no tiene instalados Flutter ni Dart, por lo que no se ha podido ejecutar `flutter analyze` ni `flutter test`. La corrección elimina la secuencia concreta que provocaba los cuatro errores comunicados, pero la validación final debe ejecutarse en el entorno Flutter del proyecto. Los avisos de estilo y declaraciones no utilizadas que no forman parte de esta corrección pueden seguir apareciendo.
