# VincereHandball branding

This folder contains the rebranded launcher, adaptive icon, splash and web assets. The mark uses the Vincere cyan-to-magenta symbol on a midnight-navy background.

## Source assets

- `../assets/branding/vincere_mark.png`: transparent mark used inside the Flutter UI.
- `png/icon_legacy.png`: Android legacy launcher icon and web favicon source.
- `png/icon_foreground.png`: transparent Android adaptive-icon foreground.
- `png/icon_monochrome.png`: white Android themed-icon foreground.
- `png/icon_maskable.png`: full-bleed web maskable icon.
- `png/splash_legacy.png` and `png/splash_android12.png`: splash artwork.

The generated native Android density resources are also checked into `android/app/src/main/res`. The visible app theme is defined in `lib/app/theme.dart`.

The files named `*_vincere.png` are the explicit sources selected by the current splash configuration. The other PNG names are retained for tooling compatibility.


## Icono actualizado (0.1.6+11)

El icono usa el degradado del menú (#061426 → #0A2342 → #12365C) y el símbolo V centrado con margen de seguridad para evitar recortes. Los PNG de launcher y web se han regenerado con esta composición. El foreground adaptativo permanece transparente y reducido. El fondo adaptativo Android usa `drawable/ic_launcher_gradient.xml`.
