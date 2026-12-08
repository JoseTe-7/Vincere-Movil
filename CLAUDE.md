# Reglas del Proyecto VincereHandball

## Estructura y Ahorro de Tokens (CRÍTICO)
- **Raíz (D:\VincereHandball-Movil):** Monorepo. La app Flutter está en app/.
- **NO leer archivos históricos:** NUNCA leas los archivos CAMBIOS_*.md ni BASE_DATOS_*.md de la raíz salvo que el usuario lo pida explícitamente. Son históricos y consumen tokens innecesarios.
- **Uso de Graphify:** Antes de explorar múltiples archivos en app/lib/, consulta el índice/grafo en .claude/graph (si existe) para localizar exactamente los archivos implicados y leer solo los fragmentos necesarios.

## Política de Modelos y Confirmación Obligatoria
- **Haiku:** Para preguntas rápidas, dudas de código o correcciones triviales de pocas líneas (sugiere /model haiku si aplica).
- **Sonnet (Modelo por defecto):** Para toda la programación habitual, nuevas pantallas, refactorizaciones y ajustes de UI.
- **Opus (Solo bugs críticos o arquitectura profunda):** Si detectas un bug complejo que requiera análisis profundo o cambios estructurales grandes, **DETENTE antes de editar nada**, explícame exactamente qué vas a hacer, qué archivos vas a tocar y pídemelo explícitamente para que yo apruebe el plan y active /model opus.

## Arquitectura y Diseño
- Mantener intacto: Media3 Transformer/Effects, reglas R8, SQLite (Drift), Riverpod 3 (ref.read genérico), Google Drive OAuth, Android API 27+ e iOS.
- **Arquitectura modular:** este proyecto se fusionará en el futuro con una app mayor. Mantener el código y los modelos de datos desacoplados (sin dependencias cruzadas innecesarias entre features) para facilitar esa integración.
- Seguir los principios de diseño limpio y microinteracciones (apple-design / emil-design-eng) respetando app/lib/app/theme.dart (Claro, Oscuro y Azul Vincere).
- Ejecutar siempre cd app && flutter analyze tras modificar código y garantizar **0 errores**.

## Flujo de Equipo (Subagentes)
- **Nuevas features o mejoras:** `handball-product` (alcance, flujos y contratos de datos) -> `fullstack-dev` (implementación completa) -> `qa-reviewer` (auditoría + `flutter analyze`).
- **Tareas independientes en paralelo:** lanzar múltiples instancias de `fullstack-dev`, una por tarea.
- **Promoción, redes sociales o lanzamiento:** delegar en `growth-marketer`.
