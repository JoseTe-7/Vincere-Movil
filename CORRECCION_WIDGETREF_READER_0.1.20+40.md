# Corrección de flutter analyze — 0.1.20+40

## Incidencia

En `clip_list.dart`, las llamadas a `writeClipTag` pasaban un `WidgetRef` a una función declarada para recibir `Ref`. En Riverpod 3 ambos tipos no son asignables entre sí.

## Solución

- Se reutiliza el typedef `Reader = T Function<T>(ProviderListenable<T> provider)`, que ya está empleado por las operaciones de biblioteca.
- `writeClipTag` recibe ahora el lector (`ref.read`) en vez de acoplarse a `Ref`.
- Se han actualizado los cuatro puntos de llamada, tanto desde providers como desde widgets.
- Se incrementa la versión de la app a `0.1.20+40`.

No se cambian las operaciones de base de datos ni la lógica de selección/guardado de etiquetas.

## Validación

La corrección aborda directamente los dos diagnósticos `argument_type_not_assignable` comunicados para `clip_list.dart:291` y `clip_list.dart:314`. En este entorno no está instalado Flutter/Dart; por tanto `flutter analyze` debe volver a ejecutarse en el entorno del proyecto.
