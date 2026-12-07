# Conexión remota de VincereHandball (Relay)

## Para el entrenador: no hay que configurar servidores

- **Misma Wi-Fi o punto de acceso:** la conexión entre cámara y visor es automática mediante descubrimiento local/Bonjour y el QR o código de emparejamiento. No hace falta Relay, cuenta externa ni introducir direcciones.
- **Desde otra Wi-Fi o datos móviles:** solo estará disponible cuando el club o administrador haya desplegado y configurado el servidor Relay. En ese caso, en la pantalla de cámara se puede activar **Permitir conexión desde otras redes**. El QR/código guía al visor durante el emparejamiento.
- Si el interruptor no está disponible, el acceso remoto no está configurado para esa instalación. La conexión local sigue funcionando con normalidad. No hay que introducir URLs en Ajustes.

La pantalla Configuración muestra únicamente el estado y una explicación sencilla. La dirección técnica del servidor no se solicita al entrenador.

## Para el administrador: despliegue del Relay

Sin servidor Relay la aplicación funciona dentro de la misma red local. Para permitir conexiones desde otra Wi-Fi/datos móviles hace falta un servidor público. La cámara y el visor abren conexiones salientes hacia él; no es necesario abrir puertos en el router del pabellón y funciona con CG-NAT.

### Cómo funciona

1. La cámara, cuando el acceso remoto está habilitado, mantiene una conexión saliente con Relay y registra una sala y el hash del código de seis dígitos.
2. El visor escanea el QR (contiene la sala y los datos del relay) o introduce el código. Si la cámara está disponible en la red local, se usa la conexión local; de lo contrario se usa Relay.
3. API REST, descarga de clips y señalización se transportan por un túnel binario sobre WebSocket TLS. Relay copia el tráfico; el operador del servidor podría observar esos bytes, por lo que conviene que el club aloje el suyo.
4. El vídeo en directo utiliza WebRTC: conexión directa cuando la red lo permite o TURN cuando hay CG-NAT/firewall estricto.

### Opción A: VPS con Docker

1. Usa un VPS Linux con IP pública y un dominio, por ejemplo `relay.tudominio.com`.
2. Crea un registro DNS `A` que apunte al VPS.
3. Abre los puertos necesarios: `80/tcp`, `443/tcp`, `3478/tcp+udp` y `49160–49200/udp`.
4. Instala Docker y copia la carpeta `relay/` del repositorio.
5. Desde esa carpeta:

   ```bash
   cp .env.example .env
   # Configura DOMAIN y TURN_SECRET (por ejemplo: openssl rand -hex 24)
   docker compose up -d --build
   ```

6. Comprueba `https://relay.tudominio.com/health` y confirma que devuelve `{"ok":true,…}`.
7. En GitHub, abre **Settings → Secrets and variables → Actions → Variables** y añade `RELAY_URL` con `https://relay.tudominio.com`. Haz una nueva compilación Android/iOS para incorporar esa dirección.

### Opción B: TURN gestionado

Se puede usar un proveedor TURN compatible (por ejemplo Metered) y alojar el servicio Relay en Fly.io, Render o Railway. Configura `METERED_DOMAIN` y `METERED_API_KEY` en las variables/secretos del servidor Relay según el `.env.example`. Sin TURN, el vídeo directo solo funcionará cuando ambas redes permitan conectarse; el túnel de control y la descarga de clips pueden seguir funcionando.

## Uso

- **Cámara:** conecta normalmente en la misma red. Si el administrador ha preparado Relay, activa `Permitir conexión desde otras redes` cuando necesites que entren desde fuera del pabellón. El indicador debe pasar a disponible.
- **Entrenador:** escanea el QR o introduce el código de la cámara. La app selecciona el camino local o remoto según la información del emparejamiento.

## Variables del servidor Relay

`PORT`, `TRUST_PROXY=1`, `STUN_URLS`, `TURN_URLS`, `TURN_SECRET`, `TURN_TTL`, `TURN_USERNAME`/`TURN_CREDENTIAL`, `METERED_DOMAIN`/`METERED_API_KEY`, `ROOMS_FILE`, `MAX_SESSIONS_PER_ROOM`.

`RELAY_URL` es una variable de compilación de la aplicación, no una dirección que deba escribir cada entrenador. No la configures si todavía no has desplegado un servidor real.

## Seguridad y pruebas

- Sala aleatoria de 128 bits y secreto por cámara; el código de seis dígitos se guarda como hash y tiene límite de intentos.
- El túnel hacia Relay usa TLS. WebRTC cifra el vídeo mediante DTLS-SRTP.
- Con TURN, el vídeo atraviesa el servidor y consume ancho de banda (aprox. 2–4 Mbps por visor, según calidad).
- Para probar el servicio: `cd relay && npm ci && npm test`.
