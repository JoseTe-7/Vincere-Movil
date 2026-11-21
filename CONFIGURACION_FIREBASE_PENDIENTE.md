# Siguiente paso para activar cuentas VincereHandball

La versión 0.1.15+21 deja preparado el trabajo funcional que no necesita backend. El login real no se activa todavía porque el ZIP no contiene la configuración de un proyecto Firebase propiedad de VincereHandball. Añadir un formulario de login sin un proyecto real produciría una pantalla que no puede autenticar ni sincronizar datos.

## Configuración que debe facilitar el propietario

1. Crear un proyecto en Firebase Console.
2. Añadir una aplicación Android con el identificador exacto `com.vincerehandball.mobile`.
3. Activar Authentication → Sign-in method → Email/Password. Google se puede activar en una segunda fase.
4. Registrar la aplicación Flutter con FlutterFire CLI desde la carpeta `app`:

   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

5. Facilitar los archivos generados `app/lib/firebase_options.dart` y `app/android/app/google-services.json` (este último es configuración pública de cliente; no enviar claves de cuenta de servicio ni credenciales administrativas).

Con esos archivos se puede integrar y probar Firebase Authentication en la app sin tocar el acceso actual a Google Drive. Después se incorporarán Firestore y la cola local-first para sincronizar metadatos. Los MP4 no se subirán automáticamente; la sincronización de vídeo se diseñará como una fase posterior con consentimiento y límites de almacenamiento.

## Separación de servicios

- Cuenta VincereHandball: identidad y sesión entre dispositivos.
- Google Drive: conexión independiente que ya usa el usuario para importar/exportar.
- Biblioteca local: seguirá disponible sin conexión y conservará los vídeos si el usuario cierra sesión.
