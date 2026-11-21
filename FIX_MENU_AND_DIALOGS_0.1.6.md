# VincereHandball Android — correcciones de menú y formularios (0.1.6+10)

## Cambios realizados

1. **Menú habitual y degradado:** el enrutador ya no redirige automáticamente a la cámara o al visor cuando encuentra un rol guardado. La ruta raíz (`/`) muestra siempre el menú y conserva el rol guardado hasta que el usuario elige explícitamente cámara o visor. El `Scaffold` del menú es transparente para que el degradado azul ocupe el fondo disponible.
2. **Logotipo:** el símbolo V pasa de 84 × 84 px a 58 × 58 px en la cabecera.
3. **Biblioteca desde el menú:** se añade la entrada localizada «Biblioteca de clips» y la ruta `/library`, que abre la `LibraryPage` existente. No se crea un almacenamiento nuevo ni se duplican registros.
4. **Aserción `_dependents.isEmpty`:** los métodos asíncronos que abrían diálogos creaban `TextEditingController` y los liberaban justo después de que el `Future` de `showDialog` devolviese el resultado. Ese Future puede resolverse al iniciar el cierre de la ruta, antes de que termine la animación y se desmonte el `TextField`. Se eliminó ese ciclo de vida externo: los campos usan `initialValue` y `onChanged`, y su estado se destruye con el propio subárbol del diálogo. Esto afecta al nombre de equipos/categorías, nombre y dorsal de jugadores, y nombre de ejercicios.

## Pruebas añadidas o actualizadas

- El menú sigue siendo la pantalla de inicio aunque exista un rol guardado.
- En plataformas sin captura se mantiene el menú y solo se muestra la opción de visor.
- Se comprueba el alta de una categoría de jugadores y de un ejercicio tras cerrar sus diálogos.

## Validación pendiente

No se ha podido ejecutar Flutter en este entorno porque no están instalados Flutter ni Dart ni Android SDK. El ZIP contiene los cambios y pruebas fuente, pero no un APK compilado. En el equipo de desarrollo ejecutar desde `app/`:

```powershell
flutter gen-l10n
flutter analyze
flutter test test/app_shell_test.dart test/teams_page_test.dart
flutter build apk --debug
```

Después instalar el APK en la Samsung SM-T580 (Android 8.1) y comprobar el menú, el degradado, el tamaño de la V, el acceso a biblioteca y las altas de equipos/jugadores/ejercicios/categorías.
