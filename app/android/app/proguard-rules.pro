# VincereHandball - reglas R8 para la variante Release.
# youtubedl-android/yt-dlp accede a estas clases mediante carga/reflexion dinámica.
# Mantener nombres y miembros evita el fallo de resolución observado solo en Release.
-keep class com.yausername.** { *; }
-keep class org.apache.commons.compress.archivers.zip.** { *; }

# Media3 Transformer/effects are loaded by the native export pipeline. Keep the API and
# implementation names stable in minified release builds (export is not exercised by debug-only flows).
-keep class androidx.media3.** { *; }
-keep interface androidx.media3.** { *; }
-keep enum androidx.media3.** { *; }
