# VincereHandball - reglas R8 para la variante Release.
# youtubedl-android/yt-dlp accede a estas clases mediante carga/reflexion dinámica.
# Mantener nombres y miembros evita el fallo de resolución observado solo en Release.
-keep class com.yausername.** { *; }
-keep class org.apache.commons.compress.archivers.zip.** { *; }
