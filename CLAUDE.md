# Reglas del Proyecto VincereHandball

## Estructura y Ahorro de Tokens (CRÍTICO)
- **Raíz (D:\VincereHandball-Movil):** Monorepo. La app Flutter está en pp/.
- **NO leer archivos históricos:** NUNCA leas los archivos CAMBIOS_*.md ni BASE_DATOS_*.md de la raíz salvo que el usuario lo pida explícitamente. Son históricos y consumen tokens innecesarios.
- **Uso de Graphify:** Antes de explorar múltiples archivos en pp/lib/, consulta el índice/grafo en .claude/graph (si existe) para localizar exactamente los archivos implicados y leer solo los fragmentos necesarios.

## Política de Modelos y Confirmación Obligatoria
- **Haiku:** Para preguntas rápidas, dudas de código o correcciones triviales de pocas líneas (sugiere /model haiku si aplica).
- **Sonnet (Modelo por defecto):** Para toda la programación habitual, nuevas pantallas, refactorizaciones y ajustes de UI.
- **Opus (Solo bugs críticos o arquitectura profunda):** Si detectas un bug complejo que requiera análisis profundo o cambios estructurales grandes, **DETENTE antes de editar nada**, explícame exactamente qué vas a hacer, qué archivos vas a tocar y pídemelo explícitamente para que yo apruebe el plan y active /model opus.

## Arquitectura y Diseño
- Mantener intacto: Media3 Transformer/Effects, reglas R8, SQLite (Drift), Riverpod 3 (ef.read genérico), Google Drive OAuth, Android API 27+ e iOS.
- Seguir los principios de diseño limpio y microinteracciones (pple-design / emil-design-eng) respetando pp/lib/app/theme.dart (Claro, Oscuro y Azul Vincere).
- Ejecutar siempre cd app && flutter analyze tras modificar código y garantizar **0 errores**.
