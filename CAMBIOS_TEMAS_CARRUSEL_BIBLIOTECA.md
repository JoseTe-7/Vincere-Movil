# Temas, carrusel de plantillas y guardado limpio en biblioteca

1. **Temas**: `lib/app/theme.dart` (Claro, Oscuro neutro, Azul Vincere + paleta `VincerePalette`), `appearance_picker.dart` en Ajustes (Sistema/Claro/Oscuro/Azul Vincere + color de acento), `AppearanceNotifier` (migra la clave antigua `app.theme`).
2. **Carrusel**: `clip_template_carousel.dart` (PageView 16:9, previsualización fiel con colores/logo/fondo del usuario). Nuevas plantillas nativas: `scoreboard_tv` (Marcador TV) y `custom_image`.
3. **Biblioteca vs exportación**: `trimAnnotate` recibe `includeWatermark: false`, título y etiquetas vacíos desde el editor y el corte de YouTube; Android omite el efecto GL si solo hay recorte.

Pendiente de verificar en máquina con Flutter: `flutter analyze`, `flutter test`, compilación Android/iOS.
