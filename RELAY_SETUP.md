# Conexión por internet: puesta en marcha paso a paso

Sin esto la app sigue funcionando **solo en la misma red local** (modo anterior, sin servidores ni internet). Para que el entrenador se conecte desde **datos móviles u otra Wi-Fi** hace falta un pequeño servidor **relay** (la cámara y el visor salen a él; no se abre ningún puerto en el router, vale con CG-NAT).

## Cómo funciona
1. La cámara (con «Acceso por internet» activado) mantiene una conexión saliente con el relay y registra su sala y el **hash** del código de 6 dígitos (el código no se guarda).
2. El visor escanea el QR (lleva sala y relay) o teclea el código en **Conectar por internet con un código**. Si la cámara responde en su red local, usa la red local; si no, va por el relay.
3. API REST, descargas de clips (con reanudación) y señalización viajan por un túnel binario sobre WebSocket TLS. El relay solo copia bytes; **el operador del relay puede ver ese tráfico**, por eso conviene alojarlo tú.
4. El **vídeo en directo** es WebRTC: directo entre móviles si la red lo permite (STUN) o a través de un servidor **TURN** si hay CG-NAT/firewall estricto. El relay entrega a ambos lados los servidores STUN/TURN con credenciales temporales.

## Opción A (recomendada): un VPS pequeño con Docker (≈4–5 €/mes)
Sirve cualquier VPS Linux con IP pública (Hetzner, DigitalOcean, Oracle Free Tier…).
1. Compra o usa un dominio y crea un registro **A**: `relay.tudominio.com` → IP del VPS.
2. En el VPS abre los puertos: **80/tcp, 443/tcp, 3478/tcp+udp, 49160–49200/udp**.
3. Instala Docker, copia la carpeta `relay/` y ejecuta:
   ```bash
   cd relay
   cp .env.example .env      # pon DOMAIN y TURN_SECRET (openssl rand -hex 24)
   docker compose up -d --build
   ```
4. Comprueba `https://relay.tudominio.com/health` → `{"ok":true,…}`.
5. Compila la app con `--dart-define=RELAY_URL=https://relay.tudominio.com` (o define la variable `RELAY_URL` en GitHub Actions / `app/dart_defines.json`), **o** escribe esa dirección en **Ajustes → Acceso por internet** en ambos móviles.

## Opción B: sin servidor TURN propio (más sencillo, gratis hasta un límite)
Usa **Metered** (plan gratuito, ~20 GB/mes de TURN):
1. Crea cuenta en metered.ca → *TURN Server* → crea una app; anota el **dominio** (`miapp.metered.live`) y la **API key**.
2. En el relay define `METERED_DOMAIN` y `METERED_API_KEY` (no necesitas coturn ni `TURN_SECRET`).
3. El relay puede alojarse gratis en **Fly.io / Render / Railway** (ejecutando `node server.js`, `TRUST_PROXY=1`, volumen para `ROOMS_FILE` si quieres que las salas sobrevivan a reinicios). Su TLS ya viene incluido.
Sin TURN el vídeo en directo solo funcionará cuando ambos móviles puedan conectarse directamente; los clips, el guardado y el resto de la app funcionan siempre por el túnel.

## Uso
- **Cámara:** en la pantalla de la cámara activa el interruptor **Acceso por internet**; debe pasar a «Disponible por internet».
- **Entrenador:** escanea el QR, o **Conectar por internet con un código** (6 dígitos). Funciona igual con datos móviles.
- La app del entrenador mantiene la conexión con la pantalla apagada (servicio en primer plano; ver Ajustes → Segundo plano).

## Variables del relay
`PORT`, `TRUST_PROXY=1` (detrás de Caddy/proxy), `STUN_URLS`, `TURN_URLS`, `TURN_SECRET` (coturn `use-auth-secret`), `TURN_TTL`, `TURN_USERNAME`/`TURN_CREDENTIAL` (TURN estático), `METERED_DOMAIN`/`METERED_API_KEY`, `ROOMS_FILE`, `MAX_SESSIONS_PER_ROOM`.

## Seguridad
- Sala (128 bits) + secreto por cámara, ligado al primer uso. El código se guarda solo como hash, con límite de intentos; el emparejamiento real (token) lo valida la propia cámara, como en red local.
- Todo el tráfico va por TLS hasta el relay. WebRTC va cifrado de extremo a extremo (DTLS-SRTP).
- Con TURN, el vídeo pasa por tu servidor (consume ancho de banda: ~2–4 Mbps por visor).

## Pruebas del relay
`cd relay && npm ci && npm test`
