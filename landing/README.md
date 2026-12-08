# Landing de VincereHandball

Sitio estático (HTML + CSS + JS vanilla), sin build ni dependencias externas. Copy en `COPY.md`.
Colores y radios alineados con `app/lib/app/theme.dart` (Claro, Oscuro y Azul Vincere).

```
landing/
  index.html  css/styles.css  js/main.js
  favicon.svg  og-image.svg  robots.txt  sitemap.xml
```

## Previsualizar en local

```bash
cd landing
python -m http.server 8080      # o: npx serve .
# abrir http://localhost:8080
```

## Desplegar gratis

Todas las rutas son relativas. Publica la carpeta `landing/` tal cual.

- **GitHub Pages:** Settings > Pages > despliega desde rama/carpeta (si la carpeta no es raíz, usa una GitHub Action que suba `landing/`).
- **Netlify:** arrastra la carpeta `landing/` a app.netlify.com/drop, o conecta el repo con *Publish directory* = `landing` y sin comando de build.
- **Vercel:** `vercel --prod` dentro de `landing/` (Framework: Other, sin build, output = `.`).

## Activar el formulario de lista de espera

Todo se configura en un único sitio: los atributos del `<form id="waitlist">` en `index.html`.

| Opción | Cómo |
|---|---|
| **Formspree** | `data-endpoint="https://formspree.io/f/TU_ID"` |
| **Netlify Forms** | `data-endpoint="/"` (el formulario ya lleva `data-netlify` y `form-name`; el honeypot `website` lo descarta el JS). Despliega en Netlify y actívalo. |
| **Fallback mailto** | Deja `data-endpoint` vacío y rellena `data-mailto="correo@dominio.es"`: se abre el cliente de correo con los datos. |
| **Sin nada** | Modo demostración: valida y avisa de que no se ha enviado nada. Sin errores de consola. |

El honeypot (`website`) descarta bots sin avisarles. Revisa base legal RGPD y responsable del tratamiento antes de recoger datos reales.

## Antes de publicar

- Sustituir `https://vincerehandball.example/` por el dominio real en `index.html` (canonical, og:url, og:image, JSON-LD), `robots.txt` y `sitemap.xml`.
- `og-image.svg` es un marcador: las redes sociales no admiten SVG como imagen OG. Exportar a PNG 1200x630 y cambiar las rutas `og:image` / `twitter:image`.
- Las demos (botonera, pista, buffer, recopilaciones) son ilustrativas, no capturas de la app.

## Placeholders pendientes ([PENDIENTE] de COPY.md)

En la página aparecen subrayados con puntos (clase `.pending`, atributo `data-pending`); búscalos con `grep -n data-pending index.html`.

1. Dominio y canonical; imagen OG PNG; assets reales (hero, bento).
2. Enlaces de descarga/TestFlight y disponibilidad por plataforma.
3. Método de conexión de cámara (misma red Wi-Fi, etc.).
4. Nombres exactos de roles del cuerpo técnico (las demos usan "Rol de ejemplo").
5. Precio y condiciones post-beta; fecha de lanzamiento.
6. Versión mínima de iOS; funcionamiento offline y red local.
7. Compatibilidad de los XML; alcance de Google Drive.
8. Servicio de recogida del formulario y base legal RGPD; política de privacidad (URL y responsable).
9. Aviso legal, cookies, email de contacto, redes (Instagram, TikTok, YouTube), titular del copyright.
10. Confirmar que no se pedirá tarjeta; revisión legal del texto "¿Quién ve mis vídeos?".
