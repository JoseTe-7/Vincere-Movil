# VincereHandball 0.1.18+28

- Ajuste de la secuencia de intros en Media3 para tratar los elementos como secuencia de vídeo. Los clips grabados por la app son vídeo; se evita exigir una pista de audio común que puede faltar en el clip principal. El audio de los vídeos de intro no se incorpora en este modo.
- Se mantiene el tema global de VincereHandball (gradiente, paleta azul, Roboto y componentes Material 3); no se cambian las superficies negras de cámara, revisión ni escáner que cumplen una función de visualización/captura.
- Documentada la política de actualización sobre instalación existente y conservación de datos locales.
- Documentado el modelo de usuarios/perfiles/clubes y las condiciones pendientes para activar Firebase de forma segura.
- `applicationId`, `namespace`, rutas de almacenamiento y preferencias existentes se mantienen.

## Validación

ZIP verificado. No se ejecutó `flutter analyze` ni `flutter build apk` en este entorno por ausencia del SDK Flutter/Android. La exportación con intros requiere validación en dispositivo con vídeos de prueba.
