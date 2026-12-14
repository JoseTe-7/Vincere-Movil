// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'VincereHandball';

  @override
  String get brandTagline => 'REPETICIÓN INSTANTÁNEA PARA BALONMANO';

  @override
  String get roleGateTitle => '¿Cómo quieres utilizarlo?';

  @override
  String get roleGateSubtitle =>
      'Elige si este dispositivo va a grabar el partido o revisar las jugadas.';

  @override
  String get roleCamera => 'Añadir cámara';

  @override
  String get roleCameraDescription =>
      'Graba el partido y mantiene el búfer de repetición.';

  @override
  String get roleViewer => 'Conectarse a cámara';

  @override
  String get roleViewerDescription =>
      'Conecta con una cámara para ver el directo y guardar jugadas.';

  @override
  String get roleLibrary => 'Biblioteca de clips';

  @override
  String get labEntry => 'Laboratorio (banco de pruebas Fase 0)';

  @override
  String get labUnavailable =>
      'El laboratorio solo está disponible en Android.';

  @override
  String get switchRole => 'Cambiar de rol';

  @override
  String get cameraStarting => 'Iniciando la cámara…';

  @override
  String get cameraPermissionDenied =>
      'VincereHandball necesita los permisos de cámara y almacenamiento para grabar. En Android 8.1 y 9, permite también el acceso al almacenamiento.';

  @override
  String get cameraNoProfiles =>
      'Este dispositivo no tiene ninguna calidad de grabación compatible.';

  @override
  String cameraStartFailed(String error) {
    return 'No se pudo iniciar la cámara: $error';
  }

  @override
  String get cameraRetry => 'Reintentar';

  @override
  String get cameraProfile => 'Calidad';

  @override
  String get cameraStartOperating => 'Activar modo ahorro de energía';

  @override
  String get cameraOperatingHint =>
      'Modo ahorro de energía: toca la pantalla para volver a iluminarla';

  @override
  String cameraOperatingStatus(int seconds, int clips, String temperature) {
    return 'REC · búfer $seconds s · bandeja $clips · $temperature';
  }

  @override
  String get cameraWaitingForStats => 'Esperando estadísticas…';

  @override
  String get cameraStatCamera => 'Cámara';

  @override
  String get cameraStateStreaming => 'En directo';

  @override
  String get cameraStatFps => 'Fotogramas';

  @override
  String cameraFpsValue(String fps) {
    return '$fps fps';
  }

  @override
  String get cameraStatGaps => 'Saltos de fotogramas';

  @override
  String cameraGapsValue(int total, int camera, int gl) {
    return '$total (cámara $camera, GL $gl)';
  }

  @override
  String get cameraStatBuffer => 'Búfer';

  @override
  String cameraBufferValue(int seconds, String megabytes) {
    return '$seconds s · $megabytes MB';
  }

  @override
  String get cameraStatOutbox => 'Bandeja de salida';

  @override
  String cameraOutboxValue(int clips, String megabytes) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips clips',
      one: '1 clip',
    );
    return '$_temp0 · $megabytes MB';
  }

  @override
  String get cameraStatThermal => 'Estado térmico';

  @override
  String get cameraStatBattery => 'Batería';

  @override
  String cameraBatteryValue(String temperature, String percent, String power) {
    return '$temperature · $percent · $power';
  }

  @override
  String get cameraCharging => 'cargando';

  @override
  String get cameraNotCharging => 'sin cargar';

  @override
  String get cameraNotChargingWarning =>
      'No está cargando. Conecta la corriente para sesiones largas.';

  @override
  String get cameraNotificationsDenied =>
      'Las notificaciones están desactivadas, así que Android no mostrará el aviso de grabación. La grabación funciona igual.';

  @override
  String get cameraErrorsTitle => 'Errores de cámara';

  @override
  String get cameraDismissErrors => 'Descartar';

  @override
  String get cameraSaveTestClip => 'Guardar clip de prueba (últimos 20 s)';

  @override
  String cameraTestClipSaved(String seconds, String megabytes) {
    return 'Clip de prueba guardado: $seconds s, $megabytes MB';
  }

  @override
  String cameraTestClipFailed(String error) {
    return 'Falló el clip de prueba: $error';
  }

  @override
  String get thermalNone => 'Normal';

  @override
  String get thermalLight => 'Leve';

  @override
  String get thermalModerate => 'Moderado';

  @override
  String get thermalSevere => 'Grave';

  @override
  String get thermalCritical => 'Crítico';

  @override
  String get thermalEmergency => 'Emergencia';

  @override
  String get thermalShutdown => 'Apagado';

  @override
  String get viewerConnectTitle => 'Conectar con la cámara';

  @override
  String get viewerAddressLabel => 'Dirección de la cámara';

  @override
  String get viewerAddressInvalid =>
      'Escribe una dirección como http://192.168.1.20:8080';

  @override
  String get viewerAddressSubmit => 'Continuar';

  @override
  String get viewerScanQr => 'Escanear QR';

  @override
  String get viewerScanHint => 'Apunta al QR que muestra la cámara';

  @override
  String get viewerScanNotCamera =>
      'Este QR no es de una cámara de VincereHandball. Apunta al QR de la cámara.';

  @override
  String get viewerScanPermissionDenied =>
      'Sin permiso de cámara. Escribe la dirección o permite la cámara en Ajustes.';

  @override
  String get viewerCodeTitle => 'Escribe el código que muestra la cámara';

  @override
  String viewerCameraAt(String address) {
    return 'Cámara en $address';
  }

  @override
  String get viewerCodeLabel => 'Código de 6 dígitos';

  @override
  String get viewerCodeSubmit => 'Conectar';

  @override
  String get viewerCodeWrong =>
      'Código incorrecto. Revisa la pantalla de la cámara e inténtalo de nuevo.';

  @override
  String get viewerCodeTooManyAttempts =>
      'Demasiados intentos. Espera un minuto e inténtalo de nuevo.';

  @override
  String get viewerCameraUnreachable =>
      'No se puede conectar con la cámara. Comprueba que ambos dispositivos están en la misma Wi-Fi, o usa la opción de conexión por internet con código.';

  @override
  String get viewerSessionExpired =>
      'La cámara inició una sesión nueva. Escribe su nuevo código.';

  @override
  String get viewerChangeCamera => 'Cambiar de cámara';

  @override
  String get viewerLinkConnecting => 'Conectando…';

  @override
  String get viewerLinkReconnecting => 'Reconectando…';

  @override
  String get viewerLinkIncompatible =>
      'Esta cámara usa otra versión de VincereHandball. Actualiza ambos dispositivos.';

  @override
  String get viewerLiveStarting => 'Iniciando el directo…';

  @override
  String get viewerLiveInterrupted => 'Directo interrumpido. Reiniciando…';

  @override
  String get viewerLiveRestart => 'Reiniciar el directo';

  @override
  String get viewerStatusRec => 'REC';

  @override
  String get viewerStatusIdle => 'Sin grabar';

  @override
  String viewerStatusFps(int fps) {
    return '$fps fps';
  }

  @override
  String viewerStatusTemperature(String celsius) {
    return '$celsius °C';
  }

  @override
  String viewerSave(int seconds) {
    return 'GUARDAR $seconds s';
  }

  @override
  String viewerSaveQuick(int seconds) {
    return '$seconds s';
  }

  @override
  String viewerSaveHint(int seconds) {
    return 'Guarda los últimos segundos más $seconds s tras pulsar.';
  }

  @override
  String get viewerSessionOnlyNotice =>
      'Los clips solo se guardan en esta pestaña. Descarga los que quieras conservar.';

  @override
  String get viewerClipsEmpty => 'Los clips guardados aparecen aquí.';

  @override
  String get viewerClipRequesting => 'Solicitando…';

  @override
  String get viewerClipRecording => 'Grabando…';

  @override
  String get viewerClipDownloadingStarted => 'Descargando…';

  @override
  String viewerClipDownloading(int percent) {
    return 'Descargando… $percent%';
  }

  @override
  String get viewerClipReady => 'Listo';

  @override
  String get viewerClipFailedRequest => 'La cámara no respondió';

  @override
  String get viewerClipFailedDownload => 'Falló la descarga';

  @override
  String get viewerClipFailedChecksum => 'La descarga llegó dañada';

  @override
  String get viewerClipExpired => 'Caducó en la cámara';

  @override
  String get viewerClipRetry => 'Reintentar';

  @override
  String get viewerClipDownload => 'Descargar';

  @override
  String get viewerReviewPrevFrame => 'Fotograma anterior';

  @override
  String get viewerReviewNextFrame => 'Fotograma siguiente';

  @override
  String viewerReviewBackFrames(int count) {
    return 'Retroceder $count fotogramas';
  }

  @override
  String viewerReviewForwardFrames(int count) {
    return 'Avanzar $count fotogramas';
  }

  @override
  String viewerReviewFrameCounter(int current, int total) {
    return 'Fotograma $current de $total';
  }

  @override
  String get viewerDraw => 'Dibujar';

  @override
  String get viewerDrawColor => 'Color';

  @override
  String get viewerDrawUndo => 'Deshacer';

  @override
  String get viewerDrawClear => 'Borrar dibujo';

  @override
  String get viewerDrawDone => 'Hecho';

  @override
  String get viewerDrawRedo => 'Rehacer';

  @override
  String get viewerDrawFold => 'Plegar herramientas';

  @override
  String get viewerDrawExpand => 'Mostrar herramientas';

  @override
  String get viewerDrawCustomColor => 'Color personalizado';

  @override
  String get viewerDrawHex => 'Hex';

  @override
  String get viewerDrawApply => 'Aplicar';

  @override
  String get viewerDrawWidth => 'Grosor';

  @override
  String get viewerDrawToolEraser => 'Borrador';

  @override
  String get viewerDrawHintEraser =>
      'Toca o desliza sobre un trazo, zona, foco o flecha para borrarlo.';

  @override
  String viewerDrawOpacityValue(int percent) {
    return 'Opacidad $percent%';
  }

  @override
  String get viewerDrawFollow => 'Seguir en movimiento (0.5x)';

  @override
  String get viewerDrawFollowHint =>
      'Selecciona un foco o una flecha, pulsa Play y arrastra con el dedo mientras el vídeo corre.';

  @override
  String get viewerDrawRecording => 'Grabando';

  @override
  String get viewerDrawFollowPlay => 'Reproducir a 0.5x';

  @override
  String get viewerDrawFollowPause => 'Pausar';

  @override
  String get viewerDrawFollowRestart => 'Volver al inicio del dibujo';

  @override
  String get viewerDrawOpacity => 'Opacidad';

  @override
  String get viewerDrawArrowStraight => 'Recta';

  @override
  String get viewerDrawArrowCurved => 'Curva';

  @override
  String get viewerDrawArrowDashed => 'Discontinua';

  @override
  String get viewerDrawCurveFlip => 'Curvar al otro lado';

  @override
  String get viewerDrawToolPen => 'Lápiz';

  @override
  String get viewerDrawToolArrow => 'Flecha';

  @override
  String get viewerDrawToolZone => 'Zona sombreada';

  @override
  String get viewerDrawToolSpotlight => 'Foco';

  @override
  String get viewerDrawToolCourt => 'Pista';

  @override
  String get viewerDrawHintPen => 'Dibuja a mano alzada.';

  @override
  String get viewerDrawHintArrow => 'Arrastra del origen al destino.';

  @override
  String get viewerDrawHintZone =>
      'Arrastra para crear la zona. Toca un lado para añadir un vértice; mantén pulsado un vértice para borrarlo.';

  @override
  String get viewerDrawHintSpotlight =>
      'Toca para colocar un foco; arrástralo para moverlo.';

  @override
  String get viewerDrawHintCourt =>
      'Arrastra de una esquina a otra de la pista visible.';

  @override
  String get clipEditModeTrim => 'Recortar';

  @override
  String get clipEditModePaint => 'Pintar';

  @override
  String get clipEditModeSpeed => 'Velocidad';

  @override
  String get clipEditTrimHint =>
      'Selecciona el fragmento que quieres conservar';

  @override
  String get clipEditDrawingsNote =>
      'Los dibujos se incorporan a todas las imágenes del clip guardado.';

  @override
  String get clipEditSpeedAdd => 'Nuevo tramo';

  @override
  String get clipEditFreezeAdd => 'Congelar aquí';

  @override
  String get clipEditSpeedEmpty =>
      'Añade un tramo para cambiar la velocidad o congela la imagen en el instante actual.';

  @override
  String get clipEditSpeedPreviewNote =>
      'Velocidad y congelados se previsualizan aquí; se aplicarán al vídeo exportado en una próxima versión.';

  @override
  String get viewerReviewPlay => 'Reproducir';

  @override
  String get viewerReviewPause => 'Pausa';

  @override
  String viewerReviewSpeed(double speed) {
    final intl.NumberFormat speedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String speedString = speedNumberFormat.format(speed);

    return '$speedString×';
  }

  @override
  String get viewerReviewError => 'Este clip no se puede reproducir aquí.';

  @override
  String get cameraPairingTitle => 'Conectar un visor';

  @override
  String get cameraPairingCode => 'Código de emparejamiento';

  @override
  String get cameraPairingScanHint =>
      'Escanea el código QR o abre esta dirección en un navegador en la misma Wi-Fi:';

  @override
  String get cameraPairingNoNetwork =>
      'No hay Wi-Fi ni punto de acceso. Activa el punto de acceso o conéctate a una red Wi-Fi.';

  @override
  String cameraViewersConnected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visores conectados',
      one: '1 visor conectado',
      zero: 'Ningún visor conectado',
    );
    return '$_temp0';
  }

  @override
  String cameraOperatingViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visores',
      one: '1 visor',
    );
    return '$_temp0';
  }

  @override
  String get serverStarting => 'Iniciando el servidor para visores…';

  @override
  String serverStartFailed(String error) {
    return 'No se pudo iniciar el servidor para visores: $error';
  }

  @override
  String get viewerStatusTitle => 'Estado de la cámara';

  @override
  String get viewerStatusRecording => 'Grabación';

  @override
  String get viewerStatusFpsLabel => 'Fotogramas por segundo';

  @override
  String get viewerStatusBufferLabel => 'Búfer de repetición';

  @override
  String viewerStatusSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get viewerStatusPendingLabel => 'Clips pendientes en la cámara';

  @override
  String get viewerStatusTemperatureLabel => 'Temperatura';

  @override
  String get viewerStatusBatteryLabel => 'Batería';

  @override
  String viewerStatusBatteryPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerStatusCharging => 'cargando';

  @override
  String get viewerStatusNotCharging => 'sin cargar';

  @override
  String get viewerProblemDisconnected => 'Desconectada';

  @override
  String get viewerProblemHot => 'Sobrecalentada';

  @override
  String viewerProblemBatteryLow(int percent) {
    return 'Batería $percent%';
  }

  @override
  String viewerClipName(String tag, String time) {
    return '$tag · $time';
  }

  @override
  String viewerClipUntagged(String time) {
    return 'Clip · $time';
  }

  @override
  String viewerClipDuration(int seconds) {
    return '$seconds s';
  }

  @override
  String get viewerClipChangeTag => 'Etiqueta';

  @override
  String get viewerClipNoTag => 'Sin etiqueta';

  @override
  String get viewerFilterAll => 'Todos';

  @override
  String get viewerTagDefaultGood => 'Bien';

  @override
  String get viewerTagDefaultBad => 'Mal';

  @override
  String get viewerTagDefaultOther => 'Otros';

  @override
  String get viewerTagsEdit => 'Editar etiquetas';

  @override
  String get viewerTagsTitle => 'Etiquetas';

  @override
  String get viewerTagsAdd => 'Añadir etiqueta';

  @override
  String get viewerTagsEmpty =>
      'No hay etiquetas. Añade una para marcar tus clips.';

  @override
  String get viewerTagEdit => 'Editar etiqueta';

  @override
  String get viewerTagName => 'Nombre';

  @override
  String get viewerTagColor => 'Color';

  @override
  String get viewerTagDelete => 'Borrar etiqueta';

  @override
  String get viewerTagCancel => 'Cancelar';

  @override
  String get viewerTagOk => 'Guardar';

  @override
  String get cameraAdvanced => 'Avanzado';

  @override
  String cameraHotWarning(String level) {
    return 'El teléfono está caliente ($level). Ponlo a la sombra o baja la calidad.';
  }

  @override
  String viewerTagDeleted(String name) {
    return '\"$name\" borrada';
  }

  @override
  String get viewerTagUndo => 'Deshacer';

  @override
  String get recTitle => 'Grabación completa';

  @override
  String get recRecord => 'Grabar';

  @override
  String get recResume => 'Reanudar';

  @override
  String get recPause => 'Pausar';

  @override
  String get recFinish => 'Terminar';

  @override
  String get recOptions => 'Opciones de grabación';

  @override
  String get recFromNow => 'Grabar desde ahora';

  @override
  String get recResumeFromNow => 'Reanudar desde ahora';

  @override
  String recIncludeLast(int seconds) {
    return 'Grabar incluyendo los últimos $seconds s';
  }

  @override
  String recResumeIncludeLast(int seconds) {
    return 'Reanudar incluyendo los últimos $seconds s';
  }

  @override
  String get recIdle => 'Sin grabar';

  @override
  String recPaused(String elapsed) {
    return 'En pausa · $elapsed';
  }

  @override
  String recPart(int part) {
    return 'parte $part';
  }

  @override
  String recRemaining(String time) {
    return 'quedan $time';
  }

  @override
  String recLowSpace(String time) {
    return 'Poco espacio: quedan $time';
  }

  @override
  String get recLowSpaceUnknown => 'Poco espacio en la cámara';

  @override
  String recFree(String gigabytes) {
    return '$gigabytes GB libres';
  }

  @override
  String get recFinishTitle => '¿Terminar la grabación?';

  @override
  String recFinishBody(String elapsed) {
    return 'Lo grabado ($elapsed) se guardará en la galería de la cámara (Movies/VincereHandball).';
  }

  @override
  String get recFinishKeep => 'Seguir grabando';

  @override
  String recSaved(int parts, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      parts,
      locale: localeName,
      other:
          'Grabación guardada en la galería de la cámara ($duration, $parts partes)',
      one: 'Grabación guardada en la galería de la cámara ($duration)',
    );
    return '$_temp0';
  }

  @override
  String recSavedLowSpace(String duration) {
    return 'La cámara se quedó sin espacio: la grabación se detuvo y se guardó ($duration)';
  }

  @override
  String recSavedError(String duration) {
    return 'La grabación se detuvo por un error; se ha guardado lo grabado ($duration)';
  }

  @override
  String recRecovered(String duration) {
    return 'Se ha recuperado una grabación de $duration';
  }

  @override
  String get recRecoveredHint =>
      'Quedó abierta al cerrarse la app. Está en la galería (Movies/VincereHandball).';

  @override
  String get recNoSpace =>
      'No hay espacio suficiente en la cámara para grabar (hace falta 1 GB libre)';

  @override
  String recFailed(String message) {
    return 'No se pudo grabar: $message';
  }

  @override
  String get viewerClipSaveToGallery => 'Guardar en la galería';

  @override
  String get viewerClipShare => 'Compartir';

  @override
  String get viewerClipSavedToGallery => 'Guardado en la galería';

  @override
  String get viewerClipGalleryDenied =>
      'Sin permiso para guardar en la galería';

  @override
  String get viewerClipExportNoSpace => 'No queda espacio en el teléfono';

  @override
  String get viewerClipExportFailed => 'No se pudo exportar el clip';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryChangeSession => 'Cambiar sesión';

  @override
  String get librarySessionLatest => 'Última sesión';

  @override
  String get librarySessionContinue => 'Continuar';

  @override
  String get librarySessionNew => 'Nueva sesión';

  @override
  String get librarySessionName => 'Nombre';

  @override
  String librarySessionDefaultName(String type, String date) {
    return '$type $date';
  }

  @override
  String get librarySessionTemplate => 'Plantilla de etiquetas';

  @override
  String get librarySessionStart => 'Empezar sesión';

  @override
  String get librarySessionTypeMatch => 'Partido';

  @override
  String get librarySessionTypeTraining => 'Entrenamiento';

  @override
  String get librarySessionTypeOther => 'Otro';

  @override
  String librarySessionClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
      zero: 'sin clips',
    );
    return '$_temp0';
  }

  @override
  String get librarySessionClipsEmpty => 'No hay clips en esta sesión.';

  @override
  String get libraryEmpty => 'Aún no hay sesiones.';

  @override
  String librarySelected(int count) {
    return '$count seleccionados';
  }

  @override
  String get librarySelectAll => 'Seleccionar todo';

  @override
  String get libraryExport => 'Exportar';

  @override
  String get libraryExportJoinedGallery => 'Un solo vídeo → galería';

  @override
  String get libraryExportJoinedShare => 'Un solo vídeo → compartir';

  @override
  String get libraryExportZip => 'ZIP con los vídeos por separado';

  @override
  String get libraryExporting => 'Exportando…';

  @override
  String get libraryDelete => 'Borrar';

  @override
  String libraryDeleteClipsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Borrar $count clips? No se puede deshacer.',
      one: '¿Borrar 1 clip? No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get libraryDeleteSession => 'Borrar sesión';

  @override
  String libraryDeleteSessionConfirm(String name) {
    return '¿Borrar «$name» y todos sus clips? No se puede deshacer.';
  }

  @override
  String get libraryTemplatesTitle => 'Plantillas de etiquetas';

  @override
  String get libraryTemplateBuiltIn => 'Incluida';

  @override
  String get libraryTemplateExport => 'Copiar como JSON';

  @override
  String get libraryTemplateExported => 'Plantilla copiada al portapapeles';

  @override
  String get libraryTemplateImport => 'Importar JSON';

  @override
  String get libraryTemplateImportHint =>
      'Pega una plantilla exportada desde VincereHandball';

  @override
  String libraryTemplateImported(String name) {
    return '«$name» importada';
  }

  @override
  String libraryTemplateImportError(String reason) {
    return 'No es una plantilla válida: $reason';
  }

  @override
  String get libraryTemplateDelete => 'Borrar plantilla';

  @override
  String get libraryTemplateFootball => 'Fútbol';

  @override
  String get libraryTemplateBasketball => 'Baloncesto';

  @override
  String get libraryTemplateHandball => 'Balonmano';

  @override
  String get libraryTemplateHockey => 'Hockey';

  @override
  String get libraryTemplateGeneric => 'Genérica';

  @override
  String get libraryTemplateMigrated => 'Mis etiquetas';

  @override
  String get libraryTagAttack => 'Ataque';

  @override
  String get libraryTagDefense => 'Defensa';

  @override
  String get libraryTagTransition => 'Transición';

  @override
  String get libraryTagSetPiece => 'Balón parado';

  @override
  String get libraryTagGoal => 'Gol';

  @override
  String get libraryTagShot => 'Tiro';

  @override
  String get libraryTagFoul => 'Falta';

  @override
  String get libraryTagCorner => 'Córner';

  @override
  String get libraryTagFreeKick => 'Tiro libre';

  @override
  String get libraryTagTurnover => 'Pérdida';

  @override
  String get libraryTagBasket => 'Canasta';

  @override
  String get libraryTagThreePointer => 'Triple';

  @override
  String get libraryTagRebound => 'Rebote';

  @override
  String get libraryTagSteal => 'Robo';

  @override
  String get libraryTagSave => 'Parada';

  @override
  String get libraryTagSevenMeters => '7 metros';

  @override
  String get libraryTagPenalty => 'Penalti';

  @override
  String get viewerNearbyTitle => 'Cámaras en esta red';

  @override
  String get viewerNearbySearching => 'Buscando cámaras…';

  @override
  String get viewerNearbyIncompatible => 'Otra versión de VincereHandball';

  @override
  String get viewerNearbyOther => 'O conecta de otra forma';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsSaveSection => 'Botón Guardar';

  @override
  String get settingsDefaultDuration => 'Duración por defecto';

  @override
  String get settingsQuickPresets => 'Botones rápidos';

  @override
  String settingsQuickPresetsHint(int max) {
    return 'Elige hasta $max. Cada uno guarda al instante con su duración.';
  }

  @override
  String settingsPostRoll(int seconds) {
    return 'Margen posterior: $seconds s';
  }

  @override
  String get settingsPostRollHint =>
      'Segundos que se siguen grabando tras pulsar Guardar.';

  @override
  String get settingsDisplaySection => 'Pantalla';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsSystem => 'Sistema';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsStorageSection => 'Almacenamiento';

  @override
  String get settingsStorageClips => 'Clips guardados';

  @override
  String settingsStorageUsage(String size, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$size en $_temp0';
  }

  @override
  String get settingsStorageUnavailable => 'No se pudo leer el espacio usado.';

  @override
  String viewerClipDeleted(String name) {
    return '$name borrado';
  }

  @override
  String get viewerClipUndo => 'Deshacer';

  @override
  String get viewerTagPanelTitle => 'Etiqueta la jugada';

  @override
  String get viewerTagPanelClose => 'Cerrar';

  @override
  String get labCameraPermissionDenied =>
      'Permiso de cámara o almacenamiento denegado.';

  @override
  String labLogError(Object message) {
    return 'ERROR: $message';
  }

  @override
  String labLogCamera(Object state) {
    return 'Cámara: $state';
  }

  @override
  String labLogThermal(Object action, Object status) {
    return 'Temperatura: estado $status · acción $action';
  }

  @override
  String labLogStarted(
    Object encoder,
    Object high,
    Object orientation,
    Object profile,
  ) {
    return 'Iniciado con $profile · codificador $encoder · perfil alto $high · orientación $orientation°';
  }

  @override
  String labLogStartFailed(Object error) {
    return 'No se pudo iniciar: $error';
  }

  @override
  String labLogSaved(
    Object assembly,
    Object duration,
    Object id,
    Object megabytes,
    Object total,
  ) {
    return 'Clip guardado $id: $duration s, $megabytes MB · montaje $assembly ms · total $total ms';
  }

  @override
  String labLogSaveFailed(Object error) {
    return 'No se pudo guardar el clip: $error';
  }

  @override
  String labServerLabel(Object url) {
    return 'Servidor: $url';
  }

  @override
  String get labStart => 'Iniciar';

  @override
  String get labStop => 'Detener';

  @override
  String labSaveSeconds(Object seconds) {
    return 'Guardar $seconds s';
  }

  @override
  String get labProfileLabel => 'Calidad';

  @override
  String get labFpsLabel => 'Fotogramas por segundo';

  @override
  String get labEncodedFrames => 'Fotogramas codificados';

  @override
  String get labFrameGaps => 'Saltos de fotogramas';

  @override
  String get labPlugged => 'conectado a corriente';

  @override
  String get labUnplugged => 'sin conectar a corriente';

  @override
  String get labThermalActionNone => 'sin cambios';

  @override
  String get labThermalActionPreviewOff => 'desactivar la vista previa';

  @override
  String get labThermalActionReduceLiveBitrate =>
      'reducir la tasa de bits del directo';

  @override
  String get labThermalActionReduceFps => 'reducir la frecuencia de fotogramas';

  @override
  String get labThermalActionReduceResolution => 'reducir la resolución';

  @override
  String get labThermalActionStopLive => 'detener la transmisión en directo';

  @override
  String get labThermalLabel => 'Temperatura';

  @override
  String get labHeadroomLabel => 'margen térmico';

  @override
  String get libraryLoadError => 'No se pudo cargar la biblioteca.';

  @override
  String get labYes => 'sí';

  @override
  String get labNo => 'no';

  @override
  String get librarySearch => 'Buscar clips';

  @override
  String get librarySearchHint => 'Título, notas o etiqueta';

  @override
  String get libraryViewGrid => 'Vista de cuadrícula';

  @override
  String get libraryViewList => 'Vista de lista';

  @override
  String get librarySort => 'Ordenar clips';

  @override
  String get librarySortNewest => 'Más recientes';

  @override
  String get librarySortOldest => 'Más antiguos';

  @override
  String get librarySortTitle => 'Título';

  @override
  String get libraryDeleteFailed =>
      'No se pudieron borrar los archivos seleccionados. Los clips siguen en la biblioteca.';

  @override
  String get libraryNoMatches => 'Ningún clip coincide con la búsqueda.';

  @override
  String get viewerRelayMissing =>
      'No hay servidor relay configurado. Escanea el QR de la cámara (con acceso remoto activado) o escribe la dirección del relay en Ajustes.';

  @override
  String get viewerCameraNotFound =>
      'Ninguna cámara conectada usa ese código. Revisa el código y que la cámara tenga el acceso remoto activado.';

  @override
  String get viewerRemoteCodeButton => 'Conectar por internet con un código';

  @override
  String get dossierPickerSearchHint => 'Clip, notas, jugador o dorsal';

  @override
  String get dossierFilterTeam => 'Equipo';

  @override
  String get dossierFilterSession => 'Sesión / partido';

  @override
  String get dossierFilterFolder => 'Carpeta de etiquetas';

  @override
  String get dossierFilterRating => 'Valoración';

  @override
  String get dossierFilterPlayer => 'Jugador';

  @override
  String get dossierFilterTags => 'Etiquetas';

  @override
  String get dossierFilterClear => 'Limpiar';

  @override
  String get dossierFilterDone => 'Listo';

  @override
  String get dataExportCsv => 'Exportar datos CSV';

  @override
  String get dataExportXml => 'Exportar XML (Sportscode)';

  @override
  String get dataExportPreparing => 'Preparando la exportación…';

  @override
  String get dataExportFailed => 'No se pudieron exportar los datos.';

  @override
  String get dataExportUntagged => 'Sin etiqueta';

  @override
  String get dataExportGroupPlayer => 'Jugador';

  @override
  String get dataExportGroupRating => 'Valoración';

  @override
  String get dataExportGroupNote => 'Nota';

  @override
  String get dataExportGroupSession => 'Sesión';

  @override
  String get dataExportGroupTeam => 'Equipo';

  @override
  String get presentationAction => 'Presentar';

  @override
  String get presentationPause => 'Pausar';

  @override
  String get presentationPlay => 'Reproducir';

  @override
  String get presentationDraw => 'Dibujar';

  @override
  String get presentationDrawDone => 'Listo';

  @override
  String get presentationPrevious => 'Clip anterior';

  @override
  String get presentationNext => 'Clip siguiente';

  @override
  String get presentationClose => 'Cerrar presentación';

  @override
  String get presentationSlow => 'Velocidad lenta 0,5x';

  @override
  String get presentationNormal => 'Velocidad normal 1x';

  @override
  String presentationSkipped(int count) {
    return 'Se omitieron $count clips que ya no están en la biblioteca.';
  }

  @override
  String get presentationEmpty => 'No hay clips que presentar.';

  @override
  String get presentationError => 'No se pudo reproducir este clip.';

  @override
  String get clubRoleClubAdmin => 'Admin Club';

  @override
  String get clubRoleHeadCoach => 'Primer Entrenador';

  @override
  String get clubRoleAssistantCoach => 'Segundo Entrenador';

  @override
  String get clubRoleAnalyst => 'Staff / Analista';

  @override
  String get clubRoleGoalkeeperCoach => 'Entrenador de porteros';

  @override
  String get clubRoleMonitor => 'Monitor';

  @override
  String get clubGenderLabel => 'Género';

  @override
  String get clubGenderMale => 'Masculino';

  @override
  String get clubGenderFemale => 'Femenino';

  @override
  String get clubGenderMixed => 'Mixto';

  @override
  String get clubGenderNone => 'Sin definir';

  @override
  String get clubTeamsMine => 'Mis equipos';

  @override
  String get clubTeamsAll => 'Todos los equipos';

  @override
  String get clubTeamsSearch => 'Buscar equipos';

  @override
  String get clubTeamsNoResults => 'Ningún equipo coincide con la búsqueda.';

  @override
  String get clubTeamsNoCategory => 'Sin categoría';

  @override
  String clubTeamsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count equipos',
      one: '1 equipo',
    );
    return '$_temp0';
  }

  @override
  String get clubTeamSwitchTitle => 'Cambiar de equipo';

  @override
  String get clubTeamSwitchTooltip => 'Cambiar equipo activo';

  @override
  String get clubTeamSwitchNone => 'Sin equipo';

  @override
  String get clubAssignPickTeams => 'Equipos (uno o varios)';

  @override
  String clubAssignSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Asignar a $count equipos',
      one: 'Asignar a 1 equipo',
    );
    return '$_temp0';
  }

  @override
  String get clubSectionHeader => 'Club';

  @override
  String get clubSectionFooter =>
      'Define qué equipos, sesiones y clips ves en este dispositivo. Es visibilidad de la interfaz, no seguridad.';

  @override
  String get clubNameLabel => 'Nombre del club';

  @override
  String get clubNameDefault => 'Mi club';

  @override
  String get clubActiveProfile => 'Perfil activo';

  @override
  String get clubActiveProfileTitle => '¿Quién usa la app?';

  @override
  String get clubMyTeams => 'Mis equipos y roles';

  @override
  String get clubNoAssignments => 'Sin equipos asignados';

  @override
  String get clubManage => 'Gestionar asignaciones';

  @override
  String get clubManageTitle => 'Gestión del club';

  @override
  String get clubCoachesHeader => 'Entrenadores';

  @override
  String get clubAddCoach => 'Añadir entrenador';

  @override
  String get clubCoachNameLabel => 'Nombre completo';

  @override
  String get clubAssignRole => 'Asignar equipo y rol';

  @override
  String get clubWholeClub => 'Todo el club';

  @override
  String get clubTeamLabel => 'Equipo';

  @override
  String get clubRoleLabel => 'Rol';

  @override
  String get clubNoTeamsYet =>
      'Aún no hay equipos. Créalos en la sección Equipos.';

  @override
  String get clubRemoveCoach => 'Eliminar entrenador';

  @override
  String clubRemoveCoachConfirm(String name) {
    return '¿Eliminar a $name y sus asignaciones?';
  }

  @override
  String get clubUnnamedCoach => 'Sin nombre';

  @override
  String get clubAuthorFilter => 'Autor';

  @override
  String get clubAuthorUnknown => 'Sin autor';

  @override
  String get taggersTitle => 'Etiquetadores';

  @override
  String get taggersHostHint =>
      'Quien escanee el QR de la cámara y use su botonera etiqueta en esta sesión. Prueba que conoce el QR, no es seguridad fuerte.';

  @override
  String get taggersEmpty => 'Nadie se ha unido todavía';

  @override
  String get taggersOnline => 'Conectado';

  @override
  String get taggersOffline => 'Sin conexión';

  @override
  String get taggersKick => 'Expulsar';

  @override
  String taggersKicked(String name) {
    return '$name fue expulsado de la sesión';
  }

  @override
  String get taggersShowQr => 'Mostrar QR para unirse';

  @override
  String taggersDiscarded(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensajes descartados (firma u hora no válidas)',
      one: '1 mensaje descartado (firma u hora no válidas)',
    );
    return '$_temp0';
  }

  @override
  String get taggersJoinScan => 'Unirse con el QR';

  @override
  String get taggersNeedKey =>
      'Escanea el QR de la cámara para etiquetar en equipo.';

  @override
  String get taggersPasteLink => 'Pegar enlace';

  @override
  String get taggersLinkLabel => 'Enlace del QR';

  @override
  String get taggersLinkInvalid => 'Ese enlace no lleva la clave de equipo.';

  @override
  String get taggersJoining => 'Uniéndose al equipo…';

  @override
  String taggersJoined(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En equipo · $count etiquetadores',
      one: 'En equipo · 1 etiquetador',
    );
    return '$_temp0';
  }

  @override
  String get taggersWaiting =>
      'Sin conexión con la cámara: tus etiquetas se guardan y se enviarán al volver.';

  @override
  String taggersPending(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas sin enviar',
      one: '1 etiqueta sin enviar',
    );
    return '$_temp0';
  }

  @override
  String get taggersRejectedKey =>
      'La clave del QR no es válida. Escanea el QR actual de la cámara.';

  @override
  String get taggersRejectedClock =>
      'La hora de este dispositivo no coincide con la de la cámara.';

  @override
  String get taggersRejectedOther => 'La cámara no aceptó la unión.';

  @override
  String get taggersKickedYou => 'La cámara te quitó del equipo de etiquetado.';

  @override
  String taggerRemoteNotice(String name, String tag) {
    return '$name etiquetó «$tag»';
  }

  @override
  String taggerRemoteUntag(String name, String tag) {
    return '$name quitó «$tag»';
  }

  @override
  String get taggerUnknownTag => 'una etiqueta';

  @override
  String get youtubeLiveCaptureBadge => 'DIRECTO EN CAPTURA';

  @override
  String get youtubeLiveBuffer => 'Búfer: 75 s';

  @override
  String get libraryUploadDriveTitle => 'Subir a Google Drive';

  @override
  String get libraryExportSelectionTitle => 'Exportar selección';

  @override
  String get dossierExportTitle => 'Exportar recopilación';

  @override
  String get libraryConfirmTitle => 'Confirmar';

  @override
  String get telestratorModeFreeze => 'Congelar imagen';

  @override
  String get telestratorModeWindow => 'En movimiento';

  @override
  String get telestratorModeLabel => 'Cuándo se muestra el dibujo';

  @override
  String telestratorSecondsShort(String value) {
    return '$value s';
  }

  @override
  String get telestratorWindowDecrease => 'Reducir duración';

  @override
  String get telestratorWindowIncrease => 'Aumentar duración';

  @override
  String get telestratorWindowDuration => 'Duración visible';

  @override
  String get telestratorFreezeDuration => 'Duración de la pausa';

  @override
  String get telestratorLayersTitle => 'Capas de dibujo';

  @override
  String telestratorLayerFreeze(String time, String hold) {
    return 'Pausa en $time, $hold';
  }

  @override
  String telestratorLayerWindow(String start, String end) {
    return 'Ventana de $start a $end';
  }

  @override
  String get telestratorLayerDelete => 'Eliminar capa';

  @override
  String get telestratorLayerStart => 'Ajustar inicio';

  @override
  String get telestratorLayerEnd => 'Ajustar fin';

  @override
  String get telestratorLayerMove => 'Mover capa';

  @override
  String telestratorLayerLimit(int count) {
    return 'Máximo $count capas de dibujo por clip';
  }

  @override
  String get telestratorHoldsWarning => 'Las pausas suman más de 20 s';

  @override
  String get telestratorKindSpot => 'Foco';

  @override
  String get telestratorKindArrow => 'Flecha';

  @override
  String get telestratorKindZone => 'Zona';

  @override
  String get telestratorKindText => 'Texto';

  @override
  String get telestratorKindStroke => 'Trazo';

  @override
  String get telestratorLayerEdit => 'Editar capa';

  @override
  String get telestratorLayerDuplicate => 'Duplicar capa';

  @override
  String get telestratorLayerForward => 'Subir capa';

  @override
  String get telestratorLayerBackward => 'Bajar capa';

  @override
  String get telestratorLayerEditing => 'editando';

  @override
  String telestratorTimelineTitle(int count) {
    return 'Capas · $count';
  }

  @override
  String get telestratorTimelineEmpty =>
      'Sin capas. Dibuja y pulsa «Confirmar capa».';

  @override
  String get telestratorTimelineZoomIn => 'Acercar línea de tiempo';

  @override
  String get telestratorTimelineZoomOut => 'Alejar línea de tiempo';

  @override
  String get viewerDrawConfirmLayer => 'Confirmar capa';

  @override
  String get clipEditOutsideTitle => 'Capas fuera del recorte';

  @override
  String get clipEditOutsideOne =>
      'Una capa queda fuera del recorte y no se incluirá en el nuevo clip. Seguirá en el clip original. ¿Continuar?';

  @override
  String clipEditOutsideMany(int count) {
    return '$count capas quedan fuera del recorte y no se incluirán en el nuevo clip. Seguirán en el clip original. ¿Continuar?';
  }

  @override
  String get clipEditCancel => 'Cancelar';

  @override
  String get clipEditContinue => 'Continuar';

  @override
  String clipEditSaveError(String detail) {
    return 'No se pudieron guardar los dibujos en el dispositivo. $detail';
  }

  @override
  String get clipEditRetry => 'Reintentar';

  @override
  String get navHome => 'Menú principal';

  @override
  String get navCamera => 'Cámara';

  @override
  String get navViewer => 'Repetición';

  @override
  String get navYoutube => 'YouTube';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navTeams => 'Equipos y jugadores';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navSettings => 'Configuración';

  @override
  String get navBack => 'Volver';

  @override
  String get navOpen => 'Abrir navegación';

  @override
  String get navTitle => 'Navegación';

  @override
  String get navClub => 'Gestión del club';

  @override
  String get navActiveTeam => 'Equipo activo';

  @override
  String get navNoTeam => 'Sin equipo';

  @override
  String get navNoTeamsYet => 'Aún no hay equipos';

  @override
  String get homeGreetingNight => 'Buenas noches';

  @override
  String get homeGreetingMorning => 'Buenos días';

  @override
  String get homeGreetingAfternoon => 'Buenas tardes';

  @override
  String get homeNoTeams => 'Sin equipos';

  @override
  String get homeSelectTeam => 'Seleccionar equipo';

  @override
  String get homeLastSession => 'Última sesión';

  @override
  String get homeRecentActivity => 'Actividad reciente';

  @override
  String get homeSeeAll => 'Ver todo';

  @override
  String get homeEmptyActivity =>
      'Aún no hay actividad. Graba o conecta una cámara para empezar.';

  @override
  String get homeYourWork => 'Tu trabajo';

  @override
  String get homeSectionLive => 'Directo';

  @override
  String get homeSectionAnalysis => 'Análisis y organización';

  @override
  String get homeYoutubeDescription =>
      'Emite en directo o abre un vídeo de YouTube.';

  @override
  String get homeLibraryDescription =>
      'Sesiones y clips guardados en el dispositivo.';

  @override
  String get homeCollections => 'Recopilaciones';

  @override
  String get homeCollectionsDescription =>
      'Agrupa clips en listas para presentar.';

  @override
  String get homeTeamsDescription =>
      'Plantillas de equipo y fichas de jugadores.';

  @override
  String get homeTemplatesDescription =>
      'Define las etiquetas para marcar jugadas.';

  @override
  String get homeSessionMatch => 'Partido';

  @override
  String get homeSessionTraining => 'Entrenamiento';

  @override
  String get homeSessionOther => 'Sesión';

  @override
  String get homePlaylist => 'Recopilación';

  @override
  String homeClipCount(int count) {
    return '$count clips';
  }

  @override
  String get viewerEditTitle => 'Editor de clip';

  @override
  String get viewerEditNoLocalFile =>
      'Este clip no tiene un archivo local que se pueda editar.';

  @override
  String get viewerEditTooShort =>
      'El vídeo es demasiado corto para recortarlo.';

  @override
  String viewerEditReadDrawingsError(String detail) {
    return 'No se pudieron leer los dibujos del clip: $detail';
  }

  @override
  String viewerEditOpenError(String detail) {
    return 'No se pudo abrir el vídeo: $detail';
  }

  @override
  String get viewerEditOpenFallback => 'No se pudo abrir el vídeo.';

  @override
  String get viewerEditPlaybackError => 'Error al reproducir el vídeo.';

  @override
  String get viewerEditMinSelection =>
      'Selecciona al menos 0,3 segundos de vídeo.';

  @override
  String get viewerEditMissingClipId =>
      'No se ha encontrado el identificador del clip original.';

  @override
  String get viewerEditMissingSession =>
      'No se ha encontrado la sesión original en la biblioteca. Vuelve a abrir el clip desde su sesión.';

  @override
  String get viewerEditDefaultTitle => 'Clip';

  @override
  String get viewerEditTrimmedTitle => 'Clip recortado';

  @override
  String viewerEditEditedTitle(String title) {
    return '$title (editado)';
  }

  @override
  String get viewerEditExporterNoOutput =>
      'El exportador no ha devuelto el vídeo generado.';

  @override
  String get viewerEditOutputEmpty =>
      'El vídeo recortado no existe o está vacío.';

  @override
  String viewerEditSidecarWarning(String detail) {
    return 'No se pudo guardar el análisis de velocidad del clip nuevo ($detail).';
  }

  @override
  String get viewerEditSavedCopy =>
      'Clip recortado y guardado como una copia nueva en la biblioteca.';

  @override
  String get viewerEditSavedBaked =>
      'Los dibujos quedan integrados en el vídeo y ya no se pueden editar en la copia; siguen editables en el clip original.';

  @override
  String viewerEditSaveFailed(String detail) {
    return 'No se pudo guardar el clip editado: $detail';
  }

  @override
  String get viewerEditSaving => 'Guardando…';

  @override
  String get viewerEditSaveNew => 'Guardar como nuevo clip';

  @override
  String viewerEditStart(String time) {
    return 'Inicio $time';
  }

  @override
  String viewerEditEnd(String time) {
    return 'Fin $time';
  }

  @override
  String get libraryNoTeam => 'Sin equipo';

  @override
  String get libraryTeamOptional => 'Equipo (opcional)';

  @override
  String get libraryTeam => 'Equipo';

  @override
  String get libraryTabSessions => 'Sesiones';

  @override
  String get libraryImportConnectFirst =>
      'Conecta Google Drive desde Usuario / Perfil antes de importar.';

  @override
  String get libraryImportPickerTitle =>
      'Seleccionar entrenamiento de Google Drive';

  @override
  String get libraryImportPickFolder =>
      'Selecciona una carpeta de entrenamiento, no «Mi unidad».';

  @override
  String libraryImportNoVideos(String folder) {
    return 'La carpeta «$folder» no contiene vídeos MP4.';
  }

  @override
  String get libraryImportTitle => 'Importar entrenamiento';

  @override
  String libraryImportConfirm(int count, String folder) {
    return 'Se descargarán $count clips de «$folder» a la biblioteca local. Los archivos originales de Drive no se modificarán.';
  }

  @override
  String get libraryImportAction => 'Importar';

  @override
  String get libraryImportDownloading =>
      'Descargando entrenamiento desde Drive…';

  @override
  String libraryImportDownloadingClip(int index, int total) {
    return 'Descargando clip $index de $total…';
  }

  @override
  String libraryImportTemplateName(String session) {
    return 'Etiquetas - $session';
  }

  @override
  String libraryImportDone(String name, int count) {
    return 'Entrenamiento «$name» importado con $count clips. Ya puedes borrarlo localmente y volver a importarlo desde Drive cuando lo necesites.';
  }

  @override
  String libraryImportFailed(String error) {
    return 'No se pudo importar desde Drive: $error';
  }

  @override
  String get libraryImportTooltip =>
      'Importar entrenamiento desde Google Drive';

  @override
  String get librarySearchSessionHint => 'Buscar sesión por nombre';

  @override
  String get libraryClearSearch => 'Limpiar búsqueda';

  @override
  String get libraryNoSessionMatches =>
      'No hay sesiones que coincidan con la búsqueda y el equipo seleccionados.';

  @override
  String get libraryEditSession => 'Editar sesión';

  @override
  String get librarySessionNameLabel => 'Nombre de la sesión';

  @override
  String get libraryTagFolder => 'Carpeta de etiquetas';

  @override
  String get libraryNoFolder => 'Sin carpeta';

  @override
  String get libraryFolderHint =>
      'También puedes cambiarla en entrenamientos importados desde Drive.';

  @override
  String get libraryDialogSave => 'Guardar';

  @override
  String get librarySessionUpdated => 'Sesión actualizada.';

  @override
  String librarySessionUpdateFailed(String error) {
    return 'No se pudo actualizar la sesión: $error';
  }

  @override
  String get libraryNoVideosYet => 'Esta sesión todavía no tiene vídeos.';

  @override
  String get libraryUploadFull => 'Subir entrenamiento completo';

  @override
  String get libraryUploadSingle => 'Subir un solo vídeo unificado';

  @override
  String get librarySaveLocal => 'Guardar en Local';

  @override
  String get libraryConnectingDrive => 'Conectando con Google Drive…';

  @override
  String get libraryConnectFirstUpload =>
      'Conecta Google Drive desde Usuario / Perfil antes de subir archivos.';

  @override
  String get libraryFileNameTitle => 'Nombre del archivo';

  @override
  String get libraryFileNameLabel => 'Nombre';

  @override
  String get libraryUploadingJoined => 'Subiendo vídeo unificado…';

  @override
  String libraryUploadingClip(int index, int total) {
    return 'Subiendo clip $index de $total…';
  }

  @override
  String libraryIntroRenderFailed(String title) {
    return 'No se ha podido generar el vídeo con intro para «$title».';
  }

  @override
  String get libraryUploadedSeparate =>
      'Clips subidos por separado a Google Drive.';

  @override
  String get libraryUploadDone => 'Subida a Google Drive completada.';

  @override
  String libraryUploadFailed(String error) {
    return 'No se pudo subir a Drive: $error';
  }

  @override
  String get libraryEditClip => 'Editar clip';

  @override
  String get libraryClipNameLabel => 'Nombre del clip';

  @override
  String get libraryClipDateTime => 'Fecha y hora';

  @override
  String get libraryClipNotes => 'Notas';

  @override
  String get libraryClipRating => 'Valoración';

  @override
  String get libraryClipPlayer => 'Jugador';

  @override
  String get libraryClipNoPlayer => 'Sin jugador';

  @override
  String get libraryClipTagsMulti => 'Etiquetas (puedes elegir varias)';

  @override
  String get libraryClipOtherFolder => 'De otra carpeta';

  @override
  String get libraryClipSessionOnly => 'Solo las de la sesión';

  @override
  String get libraryClipShowAll => 'Ver todas';

  @override
  String get libraryClipUpdated => 'Clip actualizado.';

  @override
  String get libraryClipChangesUnconfirmed =>
      'Los cambios del clip no se han confirmado en la biblioteca.';

  @override
  String libraryClipUpdateFailed(String error) {
    return 'No se pudo actualizar el clip: $error';
  }

  @override
  String get libraryClipNotFound =>
      'No se encuentra el clip que se está editando.';

  @override
  String get libraryExportPreparingLocal => 'Preparando exportación local…';

  @override
  String get libraryGeneratingDriveFile =>
      'Generando archivo para Google Drive…';

  @override
  String get libraryUploadingFile => 'Subiendo archivo a Google Drive…';

  @override
  String libraryExportFailed(String error) {
    return 'No se pudo completar la exportación: $error';
  }

  @override
  String get libraryExportUploadedDrive => 'Exportación subida a Google Drive.';

  @override
  String get libraryExportSettings => 'Configuración de exportación';

  @override
  String get libraryUploadSession => 'Subir sesión a Google Drive';

  @override
  String get libraryRatingPositive => 'Positivo';

  @override
  String get libraryRatingNegative => 'Negativo';

  @override
  String get libraryRatingFavorite => 'Favorito';

  @override
  String get libraryStatsTitle => 'Estadísticas de la sesión';

  @override
  String get libraryStatsEmpty => 'Todavía no hay clips en esta sesión.';

  @override
  String get libraryStatsDeletedPlayer => 'Jugador eliminado';

  @override
  String get libraryStatsByTag => 'Por etiqueta';

  @override
  String get libraryStatsByPlayer => 'Por jugador';

  @override
  String libraryStatsUntagged(int count) {
    return '$count sin etiqueta';
  }

  @override
  String libraryStatsWithoutPlayer(int count) {
    return '$count sin jugador';
  }

  @override
  String libraryStatsUnrated(int count) {
    return '$count sin valorar';
  }

  @override
  String get libraryStatsNoRated => 'Aún no hay jugadas valoradas.';

  @override
  String get libraryStatsNoData => 'Sin datos todavía.';

  @override
  String libraryStatsRatingSummary(int positive, int negative) {
    return '$positive positivas · $negative negativas';
  }

  @override
  String get libraryTemplatesNew => 'Nueva plantilla';

  @override
  String get libraryTemplatesEmpty => 'Todavía no hay plantillas.';

  @override
  String get libraryTemplateSubtitleBuiltIn => 'Plantilla incluida';

  @override
  String get libraryTemplateSubtitlePersonal => 'Plantilla personal';

  @override
  String get libraryTemplateNameRequired =>
      'Escribe un nombre para la plantilla.';

  @override
  String libraryTemplateSaveFailed(String error) {
    return 'No se pudieron guardar los cambios: $error';
  }

  @override
  String libraryTemplateOpenFailed(String error) {
    return 'No se pudo abrir la plantilla: $error';
  }

  @override
  String get libraryTemplateSaving => 'Guardando…';

  @override
  String get libraryTemplateAddTag => 'Añadir etiqueta';

  @override
  String get libraryTemplateNameLabel => 'Nombre de la plantilla';

  @override
  String get libraryTemplateNoTags =>
      'Esta plantilla no tiene etiquetas todavía. Añade la primera.';

  @override
  String get libraryTemplateRemoveTag => 'Eliminar etiqueta';

  @override
  String get libraryTemplateSport => 'Deporte';

  @override
  String get libraryTemplateSportGeneric => 'Genérico / otro';

  @override
  String get libraryTemplateCreate => 'Crear';

  @override
  String get viewerEditSidecarUnreadable =>
      'No se pudo leer el archivo de dibujos de este clip (dañado o de una versión más nueva). Al guardar se conservará una copia de seguridad.';

  @override
  String get viewerEditExitSaveFailed =>
      'No se pudieron guardar los últimos cambios de los dibujos al salir.';

  @override
  String viewerEditExitDiscarded(int max) {
    return 'El trazo en curso no se guardó: se alcanzó el límite de $max capas.';
  }

  @override
  String get viewerNleBaseTrack => 'Vídeo';

  @override
  String get viewerNleToolbar => 'Herramientas de edición';

  @override
  String get viewerNleTrimHint =>
      'Recorte: arrastra los tiradores de inicio y fin';

  @override
  String viewerNleDuration(String time) {
    return 'Duración $time';
  }

  @override
  String tagAuthorSemantics(String tag, String author) {
    return '$tag, etiquetada por $author';
  }

  @override
  String get multitagFlowInviteViewer => 'Espectador';

  @override
  String get multitagFlowInviteTagger => 'Etiquetador';

  @override
  String get multitagFlowInviteViewerHint =>
      'Solo ve en directo y guarda clips. No puede etiquetar en equipo.';

  @override
  String get multitagFlowInviteTaggerHint =>
      'Un segundo analista escanea este QR en su Viewer y etiqueta contigo; veréis las etiquetas del otro con su autor.';

  @override
  String get multitagFlowInviteTaggerWarn =>
      'El enlace incluye la clave del equipo: compártelo solo con tu cuerpo técnico.';

  @override
  String get multitagFlowCopyLink => 'Copiar enlace';

  @override
  String get multitagFlowLinkCopied => 'Enlace copiado';

  @override
  String get multitagFlowActivityTitle => 'Actividad reciente';

  @override
  String get multitagFlowActivityEmpty => 'Aún no hay etiquetas del equipo.';

  @override
  String multitagFlowActivityAdded(String author, String tag) {
    return '$author añadió $tag';
  }

  @override
  String multitagFlowActivityRemoved(String author, String tag) {
    return '$author quitó $tag';
  }

  @override
  String multitagFlowActivityTitleSet(String author, String title) {
    return '$author tituló: $title';
  }

  @override
  String get viewerSpeedLayersNote =>
      'Los dibujos siguen al vídeo: en cámara lenta duran más tiempo.';

  @override
  String get clubTeamCategoryLabel => 'Categoría (opcional)';

  @override
  String get clubTeamCategoryHint => 'Ej. Juvenil, Senior';

  @override
  String get clubTeamNameLabel => 'Nombre del equipo';

  @override
  String get viewerTextTool => 'Texto';

  @override
  String get viewerTextHint =>
      'Toca el vídeo para añadir un texto. Arrastra para moverlo; tócalo de nuevo para editarlo.';

  @override
  String get viewerTextDialogNew => 'Nuevo texto';

  @override
  String get viewerTextDialogEdit => 'Editar texto';

  @override
  String get viewerTextFieldHint => 'Escribe el texto';

  @override
  String get viewerTextCancel => 'Cancelar';

  @override
  String get viewerTextAccept => 'Aceptar';

  @override
  String get viewerTextStylePill => 'Píldora';

  @override
  String get viewerTextStyleClean => 'Limpio';

  @override
  String get viewerTextSize => 'Tamaño';

  @override
  String get viewerZoomTool => 'Zoom';

  @override
  String get viewerZoomBoard => 'Pizarra';

  @override
  String get viewerZoomAdd => 'Añadir zoom';

  @override
  String get viewerZoomPreset6m => 'Zona 6 m';

  @override
  String get viewerZoomPreset9m => 'Zona 9 m';

  @override
  String get viewerZoomPresetGoal => 'Portería';

  @override
  String get viewerZoomHint =>
      'Arrastra y pellizca sobre el vídeo para encuadrar. Los dibujos y textos hacen zoom con el vídeo.';

  @override
  String get viewerZoomEmpty => 'Sin zooms. Añade uno en el momento actual.';

  @override
  String viewerZoomReadout(String factor, String start, String end) {
    return 'Zoom ×$factor · $start–$end';
  }

  @override
  String get viewerZoomFrame => 'Encuadre del zoom';

  @override
  String get viewerZoomSavedBaked => 'El zoom queda aplicado al vídeo.';

  @override
  String get clubPublicTab => 'Pública del club';

  @override
  String get clubPublicPublishAction => 'Publicar para compañeros';

  @override
  String get clubPublicPublishConfirm => 'Publicar';

  @override
  String clubPublicSubjectClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$_temp0';
  }

  @override
  String clubPublicSubjectSession(String name) {
    return 'Sesión «$name»';
  }

  @override
  String clubPublicSubjectDossier(String name) {
    return 'Recopilación «$name»';
  }

  @override
  String get clubPublicTeamLabel => 'Equipo';

  @override
  String get clubPublicWholeClub => 'Todo el club';

  @override
  String get clubPublicCategoryLabel => 'Categoría';

  @override
  String get clubPublicCategoryHint => 'Otra categoría (opcional)';

  @override
  String get clubPublicCatAttack => 'Ataque';

  @override
  String get clubPublicCatDefense => 'Defensa';

  @override
  String get clubPublicCatTransition => 'Contraataque';

  @override
  String get clubPublicCatGoalkeepers => 'Porteros';

  @override
  String get clubPublicCatSetPieces => 'Balón parado';

  @override
  String get clubPublicCatTraining => 'Entrenamiento';

  @override
  String get clubPublicPermissionsNote =>
      'Los permisos por equipo son de interfaz, no de seguridad: quien tenga acceso a la carpeta de Drive del club puede ver todo lo publicado.';

  @override
  String get clubPublicNoTeams =>
      'No tienes equipos asignados. Pide a un administrador del club que te asigne uno.';

  @override
  String clubPublicPublishing(int done, int total) {
    return 'Publicando $done de $total…';
  }

  @override
  String clubPublicPublished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips publicados',
      one: '1 clip publicado',
    );
    return '$_temp0';
  }

  @override
  String clubPublicPublishPartial(int ok, int failed, String reason) {
    return 'Publicados $ok; fallaron $failed. $reason';
  }

  @override
  String get clubPublicNothingToPublish => 'No hay clips que publicar.';

  @override
  String get clubPublicEmpty => 'Aún no hay nada publicado';

  @override
  String get clubPublicEmptyHint =>
      'Publica clips, sesiones o recopilaciones desde la biblioteca y tus compañeros los verán aquí. Desliza hacia abajo para actualizar.';

  @override
  String get clubPublicNoMatches => 'Ningún clip coincide con los filtros.';

  @override
  String clubIndexSummary(int videos, int folders) {
    String _temp0 = intl.Intl.pluralLogic(
      videos,
      locale: localeName,
      other: '$videos vídeos',
      one: '1 vídeo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders carpetas',
      one: '1 carpeta',
    );
    return '$_temp0 en $_temp1';
  }

  @override
  String get clubIndexTruncated =>
      'Carpeta muy grande: se muestran solo los primeros resultados. Organiza los vídeos en menos niveles para verlos todos.';

  @override
  String clubIndexEmpty(String folder) {
    return 'No se han encontrado vídeos en $folder';
  }

  @override
  String get clubIndexEmptyHint =>
      'Sube vídeos a esa carpeta de Drive (o a sus subcarpetas) o publica clips desde la biblioteca. Desliza hacia abajo para actualizar.';

  @override
  String get clubPublicFilterAuthor => 'Autor';

  @override
  String get clubPublicFilterTeam => 'Equipo';

  @override
  String get clubPublicFilterCategory => 'Categoría';

  @override
  String get clubPublicFilterAll => 'Todos';

  @override
  String clubPublicFromTeam(String team) {
    return 'Equipo: $team';
  }

  @override
  String get clubPublicPlay => 'Ver';

  @override
  String get clubPublicDownload => 'Descargar a mi biblioteca';

  @override
  String get clubPublicInLibrary => 'En tu biblioteca';

  @override
  String get clubPublicDownloading => 'Descargando…';

  @override
  String get clubPublicDownloadDone => 'Clip añadido a tu biblioteca';

  @override
  String clubPublicSessionName(String team) {
    return 'Pública del club · $team';
  }

  @override
  String get clubPublicTemplateName => 'Biblioteca pública del club';

  @override
  String get clubPublicUnpublish => 'Quitar de la pública';

  @override
  String clubPublicUnpublishConfirm(String title) {
    return '¿Quitar «$title» de la biblioteca pública? Tus compañeros dejarán de verlo.';
  }

  @override
  String get clubPublicUnpublished => 'Quitado de la biblioteca pública';

  @override
  String get clubPublicRetry => 'Reintentar';

  @override
  String clubPublicRefreshSkipped(int count) {
    return 'No se pudieron leer $count entradas de la carpeta.';
  }

  @override
  String get clubPublicErrNotLinked =>
      'El club no tiene una carpeta pública enlazada en este móvil.';

  @override
  String get clubPublicErrNotConnected =>
      'Conecta Google Drive desde Perfil para usar la biblioteca pública.';

  @override
  String get clubPublicErrNoPermission =>
      'Tu cuenta de Google no tiene permiso sobre la carpeta del club. Pide al administrador que la comparta contigo como editor.';

  @override
  String get clubPublicErrOffline =>
      'Sin conexión con Google Drive. Comprueba internet y reintenta.';

  @override
  String get clubPublicErrNotFound =>
      'No se encuentra el archivo o la carpeta en Drive. Puede que se haya movido o eliminado.';

  @override
  String get clubPublicErrCorrupted =>
      'La descarga no coincide con el original. Reinténtalo.';

  @override
  String get clubPublicErrNotAllowed =>
      'Solo el autor o un administrador del club puede quitar esto de la biblioteca pública.';

  @override
  String get clubPublicErrUnknown =>
      'No se pudo completar la operación con Google Drive.';

  @override
  String get clubPublicFolderTitle => 'Biblioteca pública del club';

  @override
  String get clubPublicFolderNotLinked => 'Sin carpeta enlazada';

  @override
  String clubPublicFolderLinked(String name) {
    return 'Carpeta: $name';
  }

  @override
  String get clubPublicFolderHowTo =>
      'El administrador elige o crea una carpeta de Drive, la comparte con las cuentas de Google de los entrenadores (como editores) y les pasa el enlace o el código. Cada entrenador lo pega en su móvil para enlazar la misma carpeta.';

  @override
  String get clubPublicFolderChoose => 'Elegir carpeta de Drive';

  @override
  String get clubPublicFolderPickerTitle => 'Carpeta pública del club';

  @override
  String get clubPublicFolderCreate => 'Crear carpeta nueva';

  @override
  String clubPublicFolderDefaultName(String club) {
    return '$club · Biblioteca pública';
  }

  @override
  String get clubPublicFolderPaste => 'Enlazar con enlace o código';

  @override
  String get clubPublicFolderPasteLabel => 'Enlace o código de la carpeta';

  @override
  String get clubPublicFolderLinkAction => 'Enlazar';

  @override
  String get clubPublicFolderCode => 'Código de carpeta';

  @override
  String get clubPublicFolderCopy => 'Copiar código';

  @override
  String get clubPublicFolderCopied => 'Código copiado';

  @override
  String get clubPublicFolderUnlink => 'Desenlazar carpeta';

  @override
  String get clubPublicFolderUnlinkConfirm =>
      'Este móvil dejará de usar la biblioteca pública del club. Lo publicado seguirá en Drive.';

  @override
  String get clubPublicFolderInvalid =>
      'No reconozco ese enlace o código de carpeta de Drive.';

  @override
  String get clubPublicFolderConnectFirst =>
      'Conecta Google Drive desde Perfil antes de enlazar la carpeta.';

  @override
  String clubPublicFolderLinkedSnack(String name) {
    return 'Carpeta enlazada: $name';
  }

  @override
  String get clubPublicLinkTooltip => 'Biblioteca pública del club';

  @override
  String get clubPublicPlayerError => 'No se pudo reproducir el vídeo.';

  @override
  String multitagFixUnsaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips con etiquetas de otros sin guardar en la biblioteca',
      one: '1 clip con etiquetas de otros sin guardar en la biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get multitagFixRetry => 'Reintentar';

  @override
  String get l10nFixCameraInviteViewer => 'Invitar a un visor';

  @override
  String get l10nFixCameraTechPanel => 'Panel técnico';

  @override
  String get l10nFixCameraStatusLive => 'EN EMISIÓN';

  @override
  String get l10nFixCameraStatusReady => 'LISTA';

  @override
  String get l10nFixCameraStatusStarting => 'INICIANDO';

  @override
  String l10nFixCameraCodeChip(String code) {
    return 'Código $code';
  }

  @override
  String get l10nFixCameraPowerSaver => 'Modo ahorro de energía';

  @override
  String get l10nFixCameraPowerSaverHint =>
      'Apaga la pantalla; la cámara sigue emitiendo';

  @override
  String get l10nFixCameraCopyCode => 'Copiar código';

  @override
  String get l10nFixCameraCodeCopied => 'Código copiado';

  @override
  String get l10nFixDelete => 'Eliminar';

  @override
  String get l10nFixRename => 'Renombrar';

  @override
  String get l10nFixRemove => 'Quitar';

  @override
  String get l10nFixLoading => 'Cargando…';

  @override
  String get l10nFixMoveUp => 'Subir';

  @override
  String get l10nFixMoveDown => 'Bajar';

  @override
  String get l10nFixDossierEmptyTitle => 'Crea tu primera recopilación';

  @override
  String get l10nFixDossierEmptyBody =>
      'Reúne clips de cualquier sesión, ordénalos, añade notas tácticas y expórtalos como un solo vídeo.';

  @override
  String l10nFixDossierSubtitle(int count, String date) {
    return '$count clips · $date';
  }

  @override
  String get l10nFixDossierDelete => 'Eliminar recopilación';

  @override
  String get l10nFixDossierNew => 'Nueva recopilación';

  @override
  String get l10nFixDossierNameHint => 'Nombre (rival, jornada, tema…)';

  @override
  String l10nFixDossierDeleteTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get l10nFixDossierDeleteBody =>
      'Los clips no se borran de la biblioteca.';

  @override
  String get l10nFixDossierNotFound => 'Recopilación no encontrada';

  @override
  String get l10nFixDossierRename => 'Renombrar recopilación';

  @override
  String get l10nFixDossierAddClips => 'Añadir clips';

  @override
  String get l10nFixDossierIntroTitle => 'Intro por sesión / rival';

  @override
  String get l10nFixDossierIntroBody =>
      'Portada de la recopilación y una diapositiva antes de cada sesión';

  @override
  String get l10nFixDossierAddHint => 'Añade clips con el botón inferior.';

  @override
  String get l10nFixDossierClipUnavailable => 'Clip no disponible';

  @override
  String get l10nFixDossierNote => 'Nota táctica';

  @override
  String get l10nFixDossierNoteHint => 'Aparece 5 s tras el clip';

  @override
  String get l10nFixDossierExporting => 'Exportando…';

  @override
  String get l10nFixDossierExportVideo => 'Exportar vídeo unificado';

  @override
  String get l10nFixDossierNoGalleryPermission =>
      'Sin permiso para guardar en la galería.';

  @override
  String get l10nFixDossierClipsGone =>
      'Los clips de la recopilación ya no están en la biblioteca.';

  @override
  String get l10nFixDossierCreating => 'Creando el vídeo de la recopilación…';

  @override
  String get l10nFixDossierExported => 'Recopilación exportada.';

  @override
  String get l10nFixDossierExportFailed =>
      'No se pudo exportar la recopilación.';

  @override
  String get l10nFixEdit => 'Editar';

  @override
  String get l10nFixOptions => 'Opciones';

  @override
  String get l10nFixTeamsNameExists => 'Ya existe un equipo con ese nombre.';

  @override
  String get l10nFixTeamsNew => 'Nuevo equipo';

  @override
  String get l10nFixTeamsEdit => 'Editar equipo';

  @override
  String get l10nFixTeamsDelete => 'Eliminar equipo';

  @override
  String l10nFixTeamsDeleteConfirm(String name, int players, int exercises) {
    return '¿Eliminar «$name», sus $players jugadores y sus $exercises ejercicios?';
  }

  @override
  String get l10nFixTeamsCreate => 'Crear equipo';

  @override
  String get l10nFixTeamsOptions => 'Opciones del equipo';

  @override
  String get l10nFixTeamsCreateToStart => 'Crea un equipo para empezar';

  @override
  String get l10nFixTeamsLocalOnly =>
      'Guardado local en esta tablet · Sin Internet';

  @override
  String get l10nFixTeamsIntroSaved =>
      'Intro guardada. Se aplicará automáticamente al exportar.';

  @override
  String l10nFixTeamsIntroNone(String target) {
    return 'No hay ninguna intro configurada para $target.';
  }

  @override
  String get l10nFixTeamsIntroRemove => 'Quitar intro';

  @override
  String l10nFixTeamsIntroRemoveConfirm(String target) {
    return '¿Eliminar la intro asignada a $target? Se aplicará el siguiente nivel disponible (equipo o general).';
  }

  @override
  String get l10nFixTeamsIntroRemoved =>
      'Intro eliminada. Se aplicará el siguiente nivel de la jerarquía.';

  @override
  String get l10nFixTeamsIntroConfigure => 'Configurar intro';

  @override
  String get l10nFixTeamsIntroRemoveAssigned => 'Quitar intro asignada';

  @override
  String l10nFixTeamsIntroOfTeam(String name) {
    return 'Intro del equipo · $name';
  }

  @override
  String l10nFixTeamsIntroOfPlayer(String name) {
    return 'Intro del jugador · $name';
  }

  @override
  String l10nFixTeamsTheTeam(String name) {
    return 'el equipo $name';
  }

  @override
  String l10nFixTeamsThePlayer(String name) {
    return 'el jugador $name';
  }

  @override
  String get l10nFixTeamsExerciseCategories => 'Categorías de ejercicios';

  @override
  String get l10nFixTeamsPlayerCategories => 'Categorías de jugadores';

  @override
  String get l10nFixTeamsNoCategories => 'Todavía no hay categorías.';

  @override
  String get l10nFixTeamsRenameCategory => 'Renombrar categoría';

  @override
  String get l10nFixTeamsCategoryExists =>
      'Ya existe una categoría con ese nombre.';

  @override
  String get l10nFixTeamsDeleteCategory => 'Eliminar categoría';

  @override
  String l10nFixTeamsDeleteCategoryBody(String name) {
    return 'Los elementos de «$name» se conservarán como «Sin categoría».';
  }

  @override
  String get l10nFixTeamsNewExerciseCategory => 'Nueva categoría de ejercicios';

  @override
  String get l10nFixTeamsNewPlayerCategory => 'Nueva categoría de jugadores';

  @override
  String get l10nFixTeamsCategoryName => 'Nombre de la categoría';

  @override
  String get l10nFixTeamsAddCategory => 'Añadir categoría';

  @override
  String get l10nFixTeamsCategories => 'Categorías';

  @override
  String get l10nFixTeamsCategory => 'Categoría';

  @override
  String get l10nFixTeamsNoCategory => 'Sin categoría';

  @override
  String get l10nFixTeamsAddPlayer => 'Añadir jugador';

  @override
  String get l10nFixTeamsEditPlayer => 'Editar jugador';

  @override
  String get l10nFixTeamsPlayerName => 'Nombre del jugador';

  @override
  String get l10nFixTeamsEnterName => 'Escribe un nombre';

  @override
  String get l10nFixTeamsPlayerExists => 'Ya existe un jugador con ese nombre';

  @override
  String get l10nFixTeamsJerseyLabel => 'Dorsal (0–99)';

  @override
  String get l10nFixTeamsJerseyRange => 'Introduce un dorsal entre 0 y 99';

  @override
  String get l10nFixTeamsJerseyTaken => 'Ese dorsal ya está asignado';

  @override
  String l10nFixTeamsJersey(int number) {
    return 'Dorsal $number';
  }

  @override
  String get l10nFixTeamsDeletePlayer => 'Eliminar jugador';

  @override
  String l10nFixTeamsDeletePlayerConfirm(String name) {
    return '¿Eliminar a $name?';
  }

  @override
  String get l10nFixTeamsAddExercise => 'Añadir ejercicio';

  @override
  String get l10nFixTeamsEditExercise => 'Editar ejercicio';

  @override
  String get l10nFixTeamsExerciseName => 'Nombre del ejercicio';

  @override
  String get l10nFixTeamsExerciseExists =>
      'Ya existe un ejercicio con ese nombre';

  @override
  String get l10nFixTeamsDeleteExercise => 'Eliminar ejercicio';

  @override
  String l10nFixTeamsDeleteExerciseConfirm(String name) {
    return '¿Eliminar «$name» del catálogo?';
  }

  @override
  String get l10nFixTeamsTabPlayers => 'Jugadores';

  @override
  String get l10nFixTeamsTabExercises => 'Ejercicios';

  @override
  String get l10nFixTeamsPlayer => 'Jugador';

  @override
  String get l10nFixTeamsExercise => 'Ejercicio';

  @override
  String l10nFixTeamsPlayersSummary(int total, int categorized) {
    return '$total jugadores · $categorized clasificados';
  }

  @override
  String get l10nFixTeamsPlayersEmpty =>
      'Añade jugadores y organízalos por categorías.';

  @override
  String l10nFixTeamsPlayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jugadores',
      one: '1 jugador',
    );
    return '$_temp0';
  }

  @override
  String get l10nFixTeamsNoPlayersInCategory =>
      'Sin jugadores en esta categoría';

  @override
  String get l10nFixTeamsExercisesNoTeam =>
      'Crea un equipo para configurar su catálogo de ejercicios.';

  @override
  String l10nFixTeamsExercisesSummary(int count) {
    return '$count ejercicios en el catálogo';
  }

  @override
  String get l10nFixTeamsExercisesEmpty =>
      'El catálogo está vacío. Añade el primer ejercicio.';

  @override
  String l10nFixTeamsExerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ejercicios',
      one: '1 ejercicio',
    );
    return '$_temp0';
  }

  @override
  String get l10nFixTeamsNoExercisesInCategory =>
      'Sin ejercicios en esta categoría';

  @override
  String get l10nFixYes => 'sí';

  @override
  String get l10nFixProfileTitle => 'Perfil';

  @override
  String l10nFixProfileDriveNotConfigured(String error) {
    return 'Google Drive todavía no está configurado: $error';
  }

  @override
  String l10nFixProfilePhotoFailed(String error) {
    return 'No se pudo cargar la foto: $error';
  }

  @override
  String l10nFixProfileDriveConnectedAs(String email) {
    return 'Google Drive conectado como $email.';
  }

  @override
  String l10nFixProfileDriveConnectFailed(String error) {
    return 'No se pudo conectar con Google Drive: $error';
  }

  @override
  String get l10nFixProfileDriveDisconnected => 'Google Drive desconectado.';

  @override
  String l10nFixProfileDisconnectFailed(String error) {
    return 'No se pudo desconectar: $error';
  }

  @override
  String get l10nFixProfileDefaultFolder => 'Carpeta destino por defecto';

  @override
  String l10nFixProfileDriveOpenFailed(String error) {
    return 'No se pudo abrir Drive: $error';
  }

  @override
  String get l10nFixProfileIdentityTitle => 'Identidad del técnico';

  @override
  String get l10nFixProfileFullName => 'Nombre completo';

  @override
  String get l10nFixProfileStaffRole => 'Rol en el cuerpo técnico';

  @override
  String get l10nFixProfileChoosePhoto => 'Elegir foto de la galería';

  @override
  String get l10nFixProfileUseInitials => 'Usar iniciales';

  @override
  String l10nFixProfileCodeCopied(String code) {
    return 'Código $code copiado.';
  }

  @override
  String get l10nFixProfileChangePhoto => 'Cambiar foto de perfil';

  @override
  String get l10nFixProfileNoName => 'Sin nombre';

  @override
  String get l10nFixProfileCompleteIdentity =>
      'Completa tu identidad de técnico';

  @override
  String get l10nFixProfileIdentity => 'Identidad';

  @override
  String get l10nFixProfileIdentityFooter =>
      'Tu nombre y rol se usan como autor por defecto de las sesiones y etiquetas que crees.';

  @override
  String get l10nFixProfileUndefined => 'Sin definir';

  @override
  String get l10nFixProfileRole => 'Rol';

  @override
  String get l10nFixProfileAnalystId => 'ID de analista';

  @override
  String get l10nFixProfileShareCode => 'Compartir código';

  @override
  String get l10nFixProfileActivity => 'Actividad';

  @override
  String get l10nFixProfileActivityFailed => 'No se pudo leer la actividad.';

  @override
  String get l10nFixProfileSessions => 'Sesiones';

  @override
  String get l10nFixProfileClips => 'Clips';

  @override
  String get l10nFixProfilePlaylists => 'Recopilaciones';

  @override
  String get l10nFixProfileAccountSync => 'Cuenta y sincronización';

  @override
  String get l10nFixProfileDriveFooter =>
      'La conexión con Drive permite subir vídeos y entrenamientos a la carpeta que elijas.';

  @override
  String get l10nFixProfileDriveConnected => 'Google Drive conectado';

  @override
  String get l10nFixProfileConnectToSync =>
      'Conecta tu cuenta para sincronizar';

  @override
  String get l10nFixProfilePermissions => 'Permisos';

  @override
  String get l10nFixProfileDriveGranted => 'Acceso a Drive concedido';

  @override
  String get l10nFixProfileTargetFolder => 'Carpeta destino';

  @override
  String get l10nFixProfileDisconnect => 'Desconectar';

  @override
  String get l10nFixProfileConnectGoogle => 'Conectar con Google';

  @override
  String get l10nFixProfileDiagTitle => 'Diagnóstico de conexión con Google';

  @override
  String l10nFixProfileDiagUnavailable(String value) {
    return 'Datos de firma no disponibles en esta plataforma.\nGOOGLE_SERVER_CLIENT_ID incluido en esta compilación: $value';
  }

  @override
  String get l10nFixProfileDiagHelp =>
      'Si otra persona no puede conectar, pídele que abra esta pantalla en SU móvil y registra ESA huella SHA-1 en el cliente OAuth «Android» de Google Cloud (con el paquete indicado).';

  @override
  String get l10nFixProfileDiagCopied => 'Diagnóstico copiado.';

  @override
  String get l10nFixProfileDiagCopy => 'Copiar diagnóstico';

  @override
  String get l10nFixConnectBackToMenu => 'Volver al menú';

  @override
  String get l10nFixConnectScanHint => 'Apunta al QR de la cámara';

  @override
  String get l10nFixConnectScanOrType =>
      'Escanea el QR de la cámara o escribe su dirección.';

  @override
  String get l10nFixPermGranted => 'Concedido';

  @override
  String get l10nFixPermLimited => 'Parcial';

  @override
  String get l10nFixPermDenied => 'Denegado';

  @override
  String get l10nFixPermPermanent => 'Permanente';

  @override
  String get l10nFixPermNotNeeded => 'No necesario';

  @override
  String get l10nFixPermUnknown => 'Sin comprobar';

  @override
  String get l10nFixPermCameraTitle => 'Cámara';

  @override
  String get l10nFixPermCameraWhy =>
      'Escanear el código QR y grabar como cámara de repetición.';

  @override
  String get l10nFixPermCameraPath => 'Permisos › Cámara';

  @override
  String get l10nFixPermMicTitle => 'Micrófono';

  @override
  String get l10nFixPermMicWhy =>
      'Sonido en la grabación completa y en el vídeo en directo.';

  @override
  String get l10nFixPermMicPath => 'Permisos › Micrófono';

  @override
  String get l10nFixPermGalleryTitle => 'Almacenamiento / Galería';

  @override
  String get l10nFixPermGalleryWhy =>
      'Guardar clips exportados y elegir vídeos de intro o imágenes de marca.';

  @override
  String get l10nFixPermGalleryPathIos => 'Fotos';

  @override
  String get l10nFixPermGalleryPath =>
      'Permisos › Fotos y vídeos (o Almacenamiento)';

  @override
  String get l10nFixPermNotifTitle => 'Notificaciones / Segundo plano';

  @override
  String get l10nFixPermNotifWhy =>
      'Mantener la conexión con la cámara con la pantalla apagada (aviso fijo).';

  @override
  String get l10nFixPermNotifPath => 'Notificaciones';

  @override
  String get l10nFixPermLanTitle => 'Red local';

  @override
  String get l10nFixPermLanWhy =>
      'Encontrar y conectarse a la cámara de repetición en tu Wi-Fi o punto de acceso.';

  @override
  String get l10nFixPermLanPath => 'Red local';

  @override
  String get l10nFixPermNoExtraNeeded =>
      'En este dispositivo no hace falta ningún permiso adicional para esta función.';

  @override
  String get l10nFixPermPanelTitle => 'Permisos del sistema';

  @override
  String get l10nFixPermPanelSubtitle =>
      'Toca un permiso para pedirlo de nuevo. Si el sistema ya no lo permite, te llevamos a los ajustes de la app.';

  @override
  String get l10nFixPermOpenAppSettings => 'Abrir ajustes de la app';

  @override
  String get l10nFixPermChecking => 'Comprobando permisos…';

  @override
  String get l10nFixPermAllReady => 'Todo listo: la app tiene lo que necesita.';

  @override
  String l10nFixPermSomeReady(int done, int total) {
    return '$done de $total listos. Revisa los que faltan para no perder funciones en un partido.';
  }

  @override
  String get l10nFixPermAsk => 'Pedir';

  @override
  String get l10nFixPermSettings => 'Ajustes';

  @override
  String get l10nFixPermStep1 =>
      'Pulsa «Abrir ajustes» para ir a la ficha de VincereHandball.';

  @override
  String l10nFixPermStep2(String path) {
    return 'Entra en «$path».';
  }

  @override
  String get l10nFixPermStep3Blocked =>
      'Cámbialo a «Permitir» y vuelve a la app.';

  @override
  String get l10nFixPermStep3Free =>
      'Ajusta el permiso como prefieras y vuelve a la app.';

  @override
  String get l10nFixPermBlockedBody =>
      'El sistema ya no vuelve a mostrar el aviso de este permiso, así que hay que activarlo a mano.';

  @override
  String l10nFixPermCurrentState(String state) {
    return 'Estado actual: $state. Los cambios se hacen desde los ajustes del sistema.';
  }

  @override
  String get l10nFixPermOpenSettings => 'Abrir ajustes';

  @override
  String get l10nFixNone => 'Ninguna';

  @override
  String get l10nFixQuickTagTitle => 'Etiquetado rápido';

  @override
  String l10nFixQuickTagTitleHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Etiquetado rápido · +$count ocultas',
      one: 'Etiquetado rápido · +1 oculta',
    );
    return '$_temp0';
  }

  @override
  String get l10nFixQuickTagVisiblePads => 'Botoneras visibles';

  @override
  String get l10nFixQuickTagConfigure => 'Configurar botonera';

  @override
  String get l10nFixQuickTagNoButtons =>
      'Sin botones. Pulsa el icono de ajustes para añadir.';

  @override
  String l10nFixQuickTagRatingSemantics(String rating) {
    return 'Valoración: $rating';
  }

  @override
  String l10nFixQuickTagTeamTooltip(String name) {
    return 'Equipo: $name';
  }

  @override
  String l10nFixQuickTagPlayerSemantics(int number, String name) {
    return 'Jugador $number $name';
  }

  @override
  String get l10nFixQuickTagPinned => 'Jugador fijado: se mantiene entre clips';

  @override
  String get l10nFixQuickTagPin => 'Fijar jugador entre clips';

  @override
  String l10nFixQuickTagVisibleHint(int limit) {
    return 'Esta vista muestra hasta $limit a la vez (2 en Estándar, 3 en Compacta, 4 en Solo etiquetado). Las demás se conservan activadas para vistas más grandes.';
  }

  @override
  String l10nFixQuickTagButtonCount(int count) {
    return '$count botones';
  }

  @override
  String get l10nFixQuickTagHiddenInView => 'oculta en esta vista';

  @override
  String get l10nFixQuickTagMinOne =>
      'Debe quedar al menos una botonera activa.';

  @override
  String l10nFixQuickTagMaxActive(int max) {
    return 'Máximo $max botoneras activas.';
  }

  @override
  String get l10nFixQuickTagEditorTitle => 'Botoneras de etiquetado rápido';

  @override
  String get l10nFixQuickTagEditorHint =>
      'Cada botón guarda un clip con su duración y le pone su etiqueta.';

  @override
  String get l10nFixQuickTagAddButton => 'Añadir botón';

  @override
  String get l10nFixQuickTagRating => 'Valoración rápida';

  @override
  String get l10nFixQuickTagRatingHint =>
      'Positivo, Negativo o Favorito para la siguiente jugada';

  @override
  String get l10nFixQuickTagPlayers => 'Fila de jugadores';

  @override
  String get l10nFixQuickTagPlayersHint =>
      'Elige dorsal y luego la acción: el clip queda con jugador y etiqueta';

  @override
  String get l10nFixQuickTagKeyboard => 'Atajos de teclado';

  @override
  String get l10nFixQuickTagKeyboardHint =>
      'Teclas físicas en tablet u ordenador';

  @override
  String get l10nFixQuickTagDefaultKeyLabel => 'Tecla de «Guardar» normal';

  @override
  String get l10nFixQuickTagKey => 'Tecla';

  @override
  String get l10nFixQuickTagSpace => 'Espacio';

  @override
  String get l10nFixQuickTagPadColor => 'Color de la botonera';

  @override
  String l10nFixQuickTagDuration(int seconds) {
    return 'Duración: $seconds s';
  }

  @override
  String get l10nFixQuickTagTag => 'Etiqueta';

  @override
  String get l10nFixQuickTagNoTag => 'Sin etiqueta';

  @override
  String get l10nFixQuickTagTemplates => 'Plantillas por categoría';

  @override
  String get l10nFixQuickTagTemplatesHint =>
      'Toca una plantilla para cargarla en «Mi botonera» y editarla; guárdala con el mismo nombre para actualizarla. Para ver varias a la vez usa el icono de botoneras visibles de la consola.';

  @override
  String get l10nFixQuickTagSaveAsTemplate => 'Guardar botonera como plantilla';

  @override
  String get l10nFixQuickTagSaveTemplate => 'Guardar plantilla';

  @override
  String get l10nFixYtLiveTitle => 'Directo de YouTube';

  @override
  String get l10nFixYtFinishedTitle => 'Vídeo terminado de YouTube';

  @override
  String get l10nFixYtFinishedDefaultTitle => 'Vídeo de YouTube';

  @override
  String get l10nFixYtSectionLiveDesc =>
      'Conéctate a un directo y guarda jugadas mientras se emite.';

  @override
  String get l10nFixYtSectionFinishedDesc =>
      'Introduce la URL de un vídeo, revísalo a distintas velocidades y crea cortes etiquetados.';

  @override
  String get l10nFixYtLiveInterrupted => 'Se ha interrumpido el directo.';

  @override
  String get l10nFixYtInvalidLink => 'Pega un enlace válido de YouTube.';

  @override
  String get l10nFixYtConnectFailed => 'No se pudo conectar con el directo.';

  @override
  String l10nFixYtClipSaved(String label) {
    return '$label guardado en la biblioteca.';
  }

  @override
  String l10nFixYtClipSaveFailed(String error) {
    return 'No se pudo guardar el clip: $error';
  }

  @override
  String get l10nFixYtStopManualFirst => 'Detén el clip manual antes de salir.';

  @override
  String get l10nFixYtWaitClipSaving =>
      'Espera a que termine de guardarse el clip.';

  @override
  String get l10nFixYtEditTemplateTags => 'Editar etiquetas de la plantilla';

  @override
  String get l10nFixYtChangeSessionOrTemplate => 'Cambiar sesión o plantilla';

  @override
  String get l10nFixYtChangeSession => 'Cambiar sesión';

  @override
  String l10nFixYtSecondsLabel(int seconds) {
    return '$seconds segundos';
  }

  @override
  String get l10nFixYtManualClip => 'Clip manual';

  @override
  String get l10nFixYtConnectIntro =>
      'Conecta un directo de AutomaticTV para analizar y recortar jugadas desde VincereHandball.';

  @override
  String get l10nFixYtVideoSource => 'Fuente de vídeo';

  @override
  String get l10nFixYtLinkLabel => 'Enlace de YouTube';

  @override
  String get l10nFixYtCropZone => 'Zona de la imagen que quieres capturar';

  @override
  String get l10nFixYtCropFull => 'Imagen completa';

  @override
  String get l10nFixYtCropTopLeft => 'Pista izquierda (arriba a la izquierda)';

  @override
  String get l10nFixYtCropTopRight => 'Pista derecha (arriba a la derecha)';

  @override
  String get l10nFixYtCropBottom => 'Panorámica (parte inferior)';

  @override
  String get l10nFixYtCropHint =>
      'El recorte elegido se aplica a la vista previa y al vídeo que se guarda en la biblioteca.';

  @override
  String get l10nFixYtConnecting => 'Conectando con YouTube…';

  @override
  String get l10nFixYtConnectLive => 'Conectar al directo';

  @override
  String get l10nFixYtRecentLives => 'Directos recientes';

  @override
  String get l10nFixYtClearHistory => 'Borrar historial';

  @override
  String get l10nFixYtLiveNote =>
      'La tablet obtiene el vídeo directamente desde YouTube. No necesita la IP de AutomaticTV ni un ordenador adicional. Los clips guardados contienen vídeo, sin pista de audio.';

  @override
  String get l10nFixYtInvalidUrl => 'Introduce una URL válida de YouTube.';

  @override
  String get l10nFixYtDownloadFailed => 'No se pudo descargar el vídeo.';

  @override
  String get l10nFixYtMinSelection =>
      'Selecciona un fragmento de al menos 0,3 segundos.';

  @override
  String get l10nFixYtCutSaved =>
      'Corte guardado en una nueva sesión de la biblioteca.';

  @override
  String l10nFixYtCutSaveFailed(String error) {
    return 'No se pudo guardar el corte: $error';
  }

  @override
  String get l10nFixYtWaitCutSaving =>
      'Espera a que termine de guardarse el corte.';

  @override
  String get l10nFixYtPasteUrl =>
      'Pega la URL de un vídeo de YouTube que ya haya terminado.';

  @override
  String get l10nFixYtVideoUrl => 'URL del vídeo';

  @override
  String get l10nFixYtRecentVideos => 'Vídeos recientes';

  @override
  String l10nFixYtDownloadProgress(String percent) {
    return 'Descarga $percent%';
  }

  @override
  String l10nFixYtDownloadEta(int seconds) {
    return ' · quedan aprox. ${seconds}s';
  }

  @override
  String get l10nFixYtDownloading => 'Descargando vídeo…';

  @override
  String get l10nFixYtLoadVideo => 'Cargar vídeo';

  @override
  String get l10nFixYtDownloadNote =>
      'El vídeo se descarga temporalmente en el dispositivo. Solo los cortes que guardes se incorporan a la biblioteca.';

  @override
  String l10nFixYtSession(String name) {
    return 'Sesión: $name';
  }

  @override
  String get l10nFixYtBack10 => 'Retroceder 10 segundos';

  @override
  String get l10nFixYtForward10 => 'Avanzar 10 segundos';

  @override
  String get l10nFixYtSelectCut => 'Selecciona el corte';

  @override
  String l10nFixYtStartAt(String time) {
    return 'Inicio $time';
  }

  @override
  String l10nFixYtEndAt(String time) {
    return 'Fin $time';
  }

  @override
  String get l10nFixYtMarkStart => 'Marcar inicio aquí';

  @override
  String get l10nFixYtMarkEnd => 'Marcar fin aquí';

  @override
  String get l10nFixYtNoTeam => 'Sin equipo';

  @override
  String get l10nFixYtTagTemplate => 'Plantilla de etiquetas';

  @override
  String get l10nFixYtSelectPreset => 'Seleccionar preset';

  @override
  String get l10nFixYtSavingCut => 'Guardando corte…';

  @override
  String get l10nFixYtSaveCut => 'Guardar corte en la biblioteca';

  @override
  String get l10nFixYtLoadAnother => 'Cargar otro vídeo';

  @override
  String get viewerLayoutSave => 'Guardar';

  @override
  String get clubCloudBuffering => 'Cargando vídeo…';

  @override
  String get clubCloudReconnecting => 'Renovando la sesión de Google…';

  @override
  String get clubCloudPlayerOffline =>
      'Sin conexión. Necesitas internet para ver este clip; guárdalo en tu biblioteca para verlo sin conexión.';

  @override
  String get clubCloudSaveToLibrary => 'Guardar en mi biblioteca';

  @override
  String clubCloudThumbnailOf(String title) {
    return 'Miniatura de $title';
  }

  @override
  String get toolbarMore => 'Más acciones';

  @override
  String get toolbarClearSelection => 'Quitar selección';

  @override
  String get toolbarExportData => 'Exportar datos';

  @override
  String get toolbarSearchCollections => 'Buscar recopilaciones';

  @override
  String get clubTreeRoot => 'Club';

  @override
  String get clubTreeBack => 'Atrás';

  @override
  String get clubTreeLoose => 'Clips sueltos';

  @override
  String get clubTreeKindSession => 'Sesión';

  @override
  String get clubTreeKindCollection => 'Recopilación';

  @override
  String clubTreeLatest(String date) {
    return 'Última: $date';
  }

  @override
  String clubTreeBy(String names) {
    return 'De $names';
  }

  @override
  String get clubTreeCloudOnly => 'Solo en la nube';

  @override
  String clubTreeSavedCount(int saved, int total) {
    return '$saved de $total guardados';
  }

  @override
  String get clubTreeAllSaved => 'Todo guardado';

  @override
  String get clubTreeSaveGroup => 'Guardar todo en mi biblioteca';

  @override
  String clubTreeSaveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Guardar $count clips en tu biblioteca?',
      one: '¿Guardar 1 clip en tu biblioteca?',
    );
    return '$_temp0';
  }

  @override
  String clubTreeSaveMessage(String size) {
    return 'Tamaño de la descarga: $size. Los clips se guardan en este teléfono y luego puedes verlos sin conexión. No se descarga nada hasta que confirmes.';
  }

  @override
  String get clubTreeSizeUnknown => 'desconocido';

  @override
  String clubTreeSizeAtLeast(String size) {
    return 'al menos $size';
  }

  @override
  String get clubTreeSaveConfirm => 'Guardar';

  @override
  String clubTreeSaving(int done, int total) {
    return 'Guardando $done de $total…';
  }

  @override
  String get clubTreeStop => 'Parar';

  @override
  String clubTreeSaveDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips guardados en tu biblioteca',
      one: '1 clip guardado en tu biblioteca',
    );
    return '$_temp0';
  }

  @override
  String clubTreeSavePartial(int ok, int failed, String reason) {
    return 'Guardados $ok; $failed han fallado. $reason';
  }

  @override
  String clubTreeSaveStopped(int ok) {
    return 'Detenido tras guardar $ok.';
  }

  @override
  String get clubTreeNothingToSave =>
      'Todo lo de aquí ya está en tu biblioteca.';

  @override
  String get clubTreeOfflinePlay =>
      'Sin conexión. Este clip solo está en la nube: guárdalo con conexión para verlo sin ella.';

  @override
  String get clubTreeOfflineCached => 'Se muestra lo último sincronizado.';

  @override
  String clubTreeLastSync(String when) {
    return 'Última sincronización: $when';
  }

  @override
  String get clubTreeAgoNow => 'ahora mismo';

  @override
  String clubTreeAgoMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count min',
      one: 'hace 1 min',
    );
    return '$_temp0';
  }

  @override
  String clubTreeAgoHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count horas',
      one: 'hace 1 hora',
    );
    return '$_temp0';
  }

  @override
  String clubTreeAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String get clubTreeSearch => 'Buscar en la biblioteca del club';

  @override
  String get clubTreeResults => 'Resultados';

  @override
  String get clubTreeClearFilters => 'Quitar filtros';

  @override
  String get clubTreeLoadError => 'No se pudo cargar la biblioteca del club';

  @override
  String get viewerAuditExporting =>
      'Exportando el clip… puede tardar unos minutos.';

  @override
  String get viewerAuditExportTimeout =>
      'La exportación tardó demasiado y se ha cancelado. Prueba con un recorte más corto o menos efectos.';

  @override
  String get viewerAuditLeaveTitle => '¿Salir durante la exportación?';

  @override
  String get viewerAuditLeaveBody =>
      'No se puede cancelar la exportación: seguirá en segundo plano, pero su resultado se descartará y no se guardará ningún clip.';

  @override
  String get viewerAuditLeaveStay => 'Seguir esperando';

  @override
  String get viewerAuditLeaveExit => 'Salir y descartar';

  @override
  String get viewerAuditNoSource =>
      'Este clip no tiene un archivo local que se pueda editar.';

  @override
  String get viewerExportPlayerReleased =>
      'Vista previa en pausa durante la exportación';

  @override
  String viewerExportRestoreFailed(String detail) {
    return 'No se pudo reabrir la vista previa: $detail';
  }

  @override
  String get viewerExportRetry => 'Reintentar';

  @override
  String clubLayoutNoTeamAccess(String team) {
    return 'Sin acceso a $team. Pide al administrador del club que te comparta su carpeta de Drive.';
  }

  @override
  String get clubLayoutNoTeamAccessGeneric => 'Sin acceso a este equipo';

  @override
  String get clubLayoutPrepare => 'Preparar estructura';

  @override
  String clubLayoutPrepareDone(int count) {
    return 'Carpetas listas para $count equipos';
  }

  @override
  String get clubScopeMine => 'Mis equipos';

  @override
  String get clubScopeClub => 'Club';

  @override
  String get clubScopeResources => 'Recursos';

  @override
  String get clubScopeCollections => 'Recopilaciones';

  @override
  String get clubScopeAllTeams => 'Todos los equipos';

  @override
  String get clubScopeTeamFilter => 'Equipo';

  @override
  String get clubScopeEmptyMine => 'Todavía no hay nada de tus equipos';

  @override
  String get clubScopeEmptyClub =>
      'Todavía no hay nada compartido con todo el club';

  @override
  String get clubScopeEmptyResources => 'Todavía no hay recursos generales';

  @override
  String clubScopeEmptyTeam(String team) {
    return 'Todavía no hay nada de $team';
  }

  @override
  String get clubScopeEmptyHint =>
      'Comparte un clip, una sesión o una recopilación y aparecerá aquí.';

  @override
  String get clubScopeResourcesHelp =>
      'Los PDF, documentos de Google e imágenes se añaden copiándolos en la carpeta Recursos_y_Metodologia de Drive; la app solo sube vídeos.';

  @override
  String clubScopeItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get clubKindAll => 'Todo';

  @override
  String get clubKindVideo => 'Vídeo';

  @override
  String get clubKindDocument => 'Documento';

  @override
  String get clubKindImage => 'Imagen';

  @override
  String get clubDocsTitle => 'Documentos';

  @override
  String get clubDocsLink => 'Vincular documento';

  @override
  String get clubDocsUnlink => 'Desvincular';

  @override
  String get clubDocsPickTitle => 'Elige un documento';

  @override
  String get clubDocsSearch => 'Buscar documentos';

  @override
  String get clubDocsNoMatches => 'No hay documentos que coincidan';

  @override
  String get clubDocsNone => 'Sin documentos vinculados';

  @override
  String get clubDocsNoneAvailable =>
      'No quedan documentos por vincular. Copia el PDF o documento en la carpeta de Drive del club y actualiza la biblioteca.';

  @override
  String get clubDocsOpen => 'Abrir en Drive';

  @override
  String get clubDocsOpenFailed => 'No se pudo abrir el documento';

  @override
  String get clubDocsLinked => 'Vídeos y sesiones vinculados';

  @override
  String get clubDocsLinkedNone => 'Sin vídeos ni sesiones vinculados';

  @override
  String get clubDocsUnavailable => 'No disponible en este dispositivo';

  @override
  String get clubDocsSessionNotPublished =>
      'Publica la sesión para vincular documentos que vea tu club';

  @override
  String get clubDocsSession => 'Sesión';

  @override
  String get clubShareTitle => 'Compartir con';

  @override
  String clubShareMyTeam(String team) {
    return 'Mi equipo: $team';
  }

  @override
  String get clubShareOtherTeam => 'Otro de mis equipos';

  @override
  String get clubShareWholeClub => 'Todo el club';

  @override
  String get clubShareResources => 'Recursos generales';

  @override
  String get clubShareCategory => 'Categoría (opcional)';

  @override
  String get clubShareNoCategory => 'Sin categoría';

  @override
  String get clubShareVideosOnly =>
      'Solo se comparten vídeos. Los permisos reales dependen de cómo esté compartida cada carpeta en Drive.';

  @override
  String get clubImportCopyAction => 'Importar copia para editar';

  @override
  String get clubImportCopyProgress => 'Importando una copia editable…';

  @override
  String get clubImportCopyDone =>
      'Copia editable añadida a tu biblioteca. El original no cambia.';

  @override
  String get clubImportCopyOpen => 'Abrir';

  @override
  String clubImportCopySession(String team) {
    return 'Copias para editar · $team';
  }

  @override
  String clubImportCopyFailed(String reason) {
    return 'No se pudo importar la copia. $reason';
  }

  @override
  String clubLayoutPreparing(int done, int total) {
    return 'Preparando carpetas: $done de $total';
  }

  @override
  String clubLayoutPreparePartial(int ok, String teams, String reason) {
    return '$ok equipos preparados; fallaron: $teams. $reason';
  }

  @override
  String clubLayoutNoAccessWarning(String teams) {
    return 'Sin acceso a: $teams. Pide al administrador que comparta esas carpetas de Drive.';
  }

  @override
  String get clubLayoutPermissionsNote =>
      'Los permisos de la app solo ordenan la interfaz. Para aislar equipos, comparte cada carpeta en Drive solo con quien deba verla.';

  @override
  String get webShellPendingTitle => 'Aún no disponible en la web';

  @override
  String get webShellLibraryPending =>
      'La biblioteca y las recopilaciones llegarán pronto al navegador. Mientras tanto, úsalas en la app del móvil.';

  @override
  String get webShellYoutubePending =>
      'El marcado de vídeos de YouTube en el navegador llegará pronto.';

  @override
  String get webShellYoutubeDescription =>
      'Marca momentos de vídeos de YouTube.';

  @override
  String get webShellCloudPending =>
      'El inicio de sesión con Google llegará pronto a la web.';

  @override
  String get webShellBackHome => 'Volver al inicio';

  @override
  String get webConnectNav => 'Conectar';

  @override
  String get webConnectTitle => 'Conectar a cámara o sesión';

  @override
  String get webConnectDescription =>
      'Conéctate por internet con el código o el enlace de la cámara.';

  @override
  String get webConnectIntro =>
      'El navegador se conecta por internet. Activa el acceso remoto en la cámara y escribe su código.';

  @override
  String get webConnectCodeSubmit => 'Conectar';

  @override
  String get webConnectOrLink => 'O pega su enlace';

  @override
  String get webConnectLinkLabel => 'Enlace de la cámara';

  @override
  String get webConnectLinkHint => 'Pega el enlace del código QR de la cámara';

  @override
  String get webConnectLinkSubmit => 'Abrir enlace';

  @override
  String get webConnectLinkInvalid => 'Ese texto no es un enlace de cámara.';

  @override
  String get webConnectLinkNoRemote =>
      'Ese enlace no tiene acceso remoto. Actívalo en la cámara y vuelve a copiar el enlace.';

  @override
  String get webConnectNoRelay =>
      'Esta versión web no tiene servidor relay configurado, así que no se puede conectar solo con el código. Pega el enlace completo de la cámara (con acceso remoto activado).';

  @override
  String get cloudAccountNotConfigured =>
      'Esta compilación no incluye el acceso con Google.';

  @override
  String get cloudAccountDriveAppFiles =>
      'Acceso a los archivos que crea VincereHandball';

  @override
  String get cloudAccountDriveFull =>
      'Acceso completo a Drive (club e importación)';

  @override
  String get cloudAccountNeedsPermission => 'Falta permitir Google Drive';

  @override
  String get cloudAccountNeedsPermissionDetail =>
      'La app solo verá los archivos que ella misma cree.';

  @override
  String get cloudAccountPaused => 'Sincronización en pausa';

  @override
  String get cloudAccountPausedDetail =>
      'Google pide que confirmes de nuevo el permiso.';

  @override
  String get cloudAuthAllowDrive => 'Permitir Drive';

  @override
  String get cloudAuthResume => 'Reanudar sincronización';

  @override
  String get cloudAuthAllowFullDrive => 'Permitir acceso completo a Drive';

  @override
  String get cloudAuthFullDriveExplain =>
      'Para explorar tus carpetas hace falta acceso completo a Drive.';

  @override
  String get cloudAuthSignOut => 'Cerrar sesión';

  @override
  String get cloudAuthSignedOutDone => 'Sesión de Google cerrada.';

  @override
  String get cloudErrCanceled =>
      'Has cerrado la ventana de Google antes de terminar.';

  @override
  String get cloudErrPopupBlocked =>
      'El navegador ha bloqueado la ventana de Google. Permite las ventanas emergentes de esta página y reintenta.';

  @override
  String get cloudErrAccessDenied =>
      'Google ha denegado el acceso. Comprueba que tu cuenta está autorizada para probar la app.';

  @override
  String cloudErrAccountMismatch(String email) {
    return 'Has elegido $email. Para cambiar de cuenta, cierra sesión primero.';
  }

  @override
  String get cloudErrUnavailable =>
      'No se pudo cargar Google. Comprueba la conexión a internet.';

  @override
  String get cloudErrNotConfigured =>
      'Esta compilación no tiene configurado el acceso con Google.';

  @override
  String cloudErrFailed(String detail) {
    return 'No se pudo completar con Google. $detail';
  }

  @override
  String get webYtLinkLabel => 'Enlace de YouTube';

  @override
  String get webYtLoad => 'Abrir';

  @override
  String get webYtInvalidLink => 'No es un enlace de vídeo de YouTube.';

  @override
  String get webYtIntroTitle => 'Marca momentos de un vídeo';

  @override
  String get webYtIntroBody =>
      'Pega el enlace de un partido o entrenamiento. Se guardan las marcas, no el vídeo: no se descarga ni se recorta.';

  @override
  String get webYtBefore => 'Antes';

  @override
  String get webYtAfter => 'Después';

  @override
  String webYtSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get webYtTagSet => 'Carpeta de etiquetas';

  @override
  String get webYtMark => 'Marca';

  @override
  String get webYtMarksTitle => 'Marcas';

  @override
  String get webYtNoMarks => 'Aún no hay marcas en este vídeo.';

  @override
  String get webYtDelete => 'Borrar marca';

  @override
  String get webYtDeleted => 'Marca borrada';

  @override
  String get webYtUndo => 'Deshacer';

  @override
  String webYtSaved(String range) {
    return 'Marca guardada $range';
  }

  @override
  String get webYtSaveFailed => 'No se pudo guardar la marca.';

  @override
  String get webYtEmbedBlocked =>
      'El propietario no permite ver este vídeo fuera de YouTube.';

  @override
  String get webYtNotFound => 'El vídeo no existe o es privado.';

  @override
  String get webYtPlayerError =>
      'No se pudo cargar el reproductor de YouTube. Comprueba la conexión.';

  @override
  String get webYtOpenOnYoutube => 'Abrir en YouTube';

  @override
  String get webYtUnavailable =>
      'El reproductor de YouTube no está disponible aquí.';

  @override
  String get webYtLibraryUnavailable =>
      'Las marcas necesitan la biblioteca, que no está disponible en este navegador.';

  @override
  String webYtExportName(String videoId) {
    return 'YouTube $videoId';
  }

  @override
  String get webLibImportVideos => 'Importar MP4';

  @override
  String get webLibImportOnlyMp4 => 'Elige archivos MP4.';

  @override
  String webLibImporting(int current, int total) {
    return 'Importando vídeo $current de $total…';
  }

  @override
  String webLibImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos importados',
      one: '1 vídeo importado',
    );
    return '$_temp0';
  }

  @override
  String webLibImportSessionName(String date) {
    return 'Importados $date';
  }

  @override
  String get webLibImportFailed => 'No se pudo importar el vídeo.';

  @override
  String get webLibNoSpace =>
      'No queda espacio en el navegador para este vídeo. Borra clips y vuelve a intentarlo.';

  @override
  String webLibSpaceLow(int percent) {
    return 'Importado. El espacio del navegador está al $percent %.';
  }

  @override
  String get webLibUnavailableHere => 'No disponible en este dispositivo';

  @override
  String get webLibEditorUnavailable =>
      'El editor solo está disponible en la app.';

  @override
  String get webLibExportUnavailable =>
      'La exportación de vídeo solo está disponible en la app.';

  @override
  String get cloudSyncSynced => 'Sincronizado';

  @override
  String get cloudSyncReady => 'Listo para sincronizar';

  @override
  String get cloudSyncSyncing => 'Sincronizando…';

  @override
  String cloudSyncLast(String time) {
    return 'Última vez $time';
  }

  @override
  String cloudSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios pendientes',
      one: '1 cambio pendiente',
    );
    return '$_temp0';
  }

  @override
  String get cloudSyncNow => 'Sincronizar ahora';

  @override
  String get cloudSyncOffline => 'Sin conexión';

  @override
  String get cloudSyncOfflineHint =>
      'Tus cambios se guardan aquí hasta que vuelva la red.';

  @override
  String get cloudSyncResume => 'Reanudar sincronización';

  @override
  String get cloudSyncResumeHint => 'Google necesita tu permiso otra vez.';

  @override
  String get cloudSyncResumeFailed =>
      'Google no concedió el permiso. Vuelve a intentarlo.';

  @override
  String get cloudSyncAccountTitle => 'Has cambiado de cuenta';

  @override
  String get cloudSyncAccountHint => 'Elige qué hacer con tus datos.';

  @override
  String get cloudSyncAccountBody =>
      'Los datos de este dispositivo se sincronizaron con otra cuenta de Google.';

  @override
  String get cloudSyncAccountUpload => 'Subir mis datos a esta cuenta';

  @override
  String get cloudSyncAccountReplace =>
      'Sustituir por los de la cuenta (se guarda una copia)';

  @override
  String get cloudSyncAccountCancel => 'Cancelar y cerrar sesión';

  @override
  String get cloudSyncFirstTitle => 'Revisar primera sincronización';

  @override
  String cloudSyncFirstHint(int local, int remote) {
    return '$local aquí · $remote en tu cuenta';
  }

  @override
  String cloudSyncFirstBody(int local, int remote) {
    return 'Este dispositivo tiene $local elementos y tu cuenta $remote. Se unirán sin borrar nada, después de guardar una copia de lo que hay aquí.';
  }

  @override
  String get cloudSyncFirstConfirm => 'Unir y sincronizar';

  @override
  String get cloudSyncFirstLater => 'Ahora no';

  @override
  String get cloudSyncError => 'No se pudo sincronizar';

  @override
  String get cloudSyncErrorRetry => 'Toca para volver a intentarlo.';

  @override
  String get cloudSyncErrorDriveFull =>
      'Tu Google Drive está lleno. Libera espacio y toca para reintentar.';

  @override
  String get cloudSyncErrorThrottled =>
      'Google está ocupado. Se reintentará en breve.';

  @override
  String get cloudSyncErrorUpdateApp =>
      'Tus datos se guardaron con una versión más nueva. Actualiza la app.';

  @override
  String get cloudSyncErrorCorrupt =>
      'Un archivo de sincronización de Drive está dañado. No se ha cambiado nada.';

  @override
  String get cloudSyncConnect => 'Conectar';

  @override
  String get cloudSyncConnectHint =>
      'Vuelve a conectar Google Drive para sincronizar.';

  @override
  String get cloudSyncReplaceTitle => 'Sustituir los datos de aquí';

  @override
  String cloudSyncReplaceBody(int sessions, int clips, int teams, int others) {
    return 'Se eliminarán de este dispositivo: sesiones $sessions, clips $clips, equipos $teams y otros elementos $others. Los vídeos no se borran. Antes se guarda una copia que puedes restaurar desde Perfil.';
  }

  @override
  String get cloudSyncReplaceIncomplete =>
      'La cuenta está vacía o le falta algún archivo de sincronización, así que no se borrará nada de aquí: se añadirá lo que haya en la cuenta.';

  @override
  String get cloudSyncReplaceNothing =>
      'No se borrará nada de este dispositivo: solo se añadirá y actualizará lo de la cuenta.';

  @override
  String get cloudSyncReplaceConfirm => 'Sustituir';

  @override
  String cloudSyncRestore(String time) {
    return 'Restaurar última copia ($time)';
  }

  @override
  String get cloudSyncRestoreTitle => 'Restaurar copia';

  @override
  String cloudSyncRestoreBody(String time) {
    return 'Se recuperarán los datos de la copia del $time: lo eliminado vuelve y lo cambiado desde entonces recupera su valor anterior. No se borra nada y se sincronizará con la cuenta actual.';
  }

  @override
  String get cloudSyncRestoreConfirm => 'Restaurar';

  @override
  String get cloudSyncRestoreDone => 'Copia restaurada';

  @override
  String get cloudSyncRestoreFailed => 'No se pudo restaurar la copia';

  @override
  String get ytpContinueTitle => 'Continuar proyecto guardado';

  @override
  String get ytpAllTitle => 'Proyectos guardados';

  @override
  String get ytpSeeAll => 'Ver todos';

  @override
  String get ytpSeeLess => 'Ver menos';

  @override
  String get ytpNoProjects => 'Aún no hay proyectos guardados.';

  @override
  String get ytpOpenProject => 'Abrir proyecto';

  @override
  String ytpMarkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marcas',
      one: '1 marca',
      zero: 'Sin marcas',
    );
    return '$_temp0';
  }

  @override
  String get ytpNoTeam => 'Sin equipo';

  @override
  String get ytpKindYoutube => 'YouTube';

  @override
  String get ytpKindLive => 'Partido en vivo';

  @override
  String get ytpSectionMarkTitle => 'Marcar un vídeo';

  @override
  String get ytpSectionMarkDesc =>
      'Mira el vídeo aquí y guarda marcas en un proyecto.';

  @override
  String get ytpSave => 'Guardar proyecto';

  @override
  String get ytpSaved => 'Proyecto guardado';

  @override
  String get ytpAutosaved => 'Guardado automáticamente';

  @override
  String get ytpSaveFailed => 'No se pudo guardar el proyecto.';

  @override
  String get ytpAlreadyExists =>
      'Este vídeo ya tenía un proyecto: se ha abierto.';

  @override
  String get ytpNameLabel => 'Título del proyecto';

  @override
  String ytpDefaultTitle(String videoId) {
    return 'YouTube $videoId';
  }

  @override
  String get ytpRename => 'Cambiar nombre';

  @override
  String get ytpTeamLabel => 'Equipo';

  @override
  String get ytpOpponentLabel => 'Rival';

  @override
  String get ytpDetails => 'Datos del proyecto';

  @override
  String get ytpDelete => 'Borrar proyecto';

  @override
  String get ytpDeleteTitle => '¿Borrar este proyecto?';

  @override
  String ytpDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se borrarán el proyecto y sus $count marcas. Los clips ya exportados se conservan.',
      one:
          'Se borrarán el proyecto y su marca. Los clips ya exportados se conservan.',
      zero: 'Se borrará el proyecto.',
    );
    return '$_temp0';
  }

  @override
  String get ytpDeleteConfirm => 'Borrar';

  @override
  String get ytpCancel => 'Cancelar';

  @override
  String get ytpDeleted => 'Proyecto borrado';

  @override
  String get ytpNotFound => 'Este proyecto ya no existe.';

  @override
  String get ytpVideoUnavailable =>
      'El vídeo es privado o no se puede reproducir aquí. Tus marcas siguen disponibles para revisarlas y exportarlas.';

  @override
  String get ytpNoVideo => 'Aún no hay vídeo vinculado.';

  @override
  String ytpResumedAt(String time) {
    return 'Retomado en $time';
  }

  @override
  String get ytpPlayerUnsupported =>
      'El reproductor integrado no está disponible en este dispositivo.';

  @override
  String get ytpOpenOnYoutube => 'Abrir en YouTube';

  @override
  String get ytpExportData => 'Exportar datos';

  @override
  String get ytpLibraryUnavailable =>
      'Los proyectos necesitan la biblioteca, que no está disponible aquí.';

  @override
  String get ytxButton => 'Exportar clips a Biblioteca';

  @override
  String get ytxTitle => 'Exportar clips';

  @override
  String get ytxOwnVideosWarning =>
      'Usa solo vídeos propios o que tengas autorización para usar.';

  @override
  String get ytxSelectAll => 'Todas';

  @override
  String get ytxSelectNone => 'Ninguna';

  @override
  String ytxSelected(int count, int total) {
    return '$count de $total seleccionadas';
  }

  @override
  String get ytxFilterTags => 'Etiquetas';

  @override
  String get ytxFilterPlayers => 'Jugadores';

  @override
  String get ytxFilterRating => 'Valoración';

  @override
  String get ytxFilterPeriod => 'Parte';

  @override
  String get ytxFilterAll => 'Todo';

  @override
  String get ytxNoMatches => 'Ninguna marca coincide con los filtros.';

  @override
  String get ytxNoMarks => 'No hay marcas que exportar.';

  @override
  String get ytxNext => 'Siguiente';

  @override
  String get ytxBack => 'Atrás';

  @override
  String get ytxNameLabel => 'Nombre de la sesión';

  @override
  String get ytxNameRequired => 'Ponle un nombre a la sesión.';

  @override
  String get ytxTeamLabel => 'Equipo';

  @override
  String get ytxTemplateLabel => 'Carpeta de etiquetas';

  @override
  String ytxStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exportar $count clips',
      one: 'Exportar 1 clip',
    );
    return '$_temp0';
  }

  @override
  String ytxDownloading(int percent) {
    return 'Descargando el vídeo… $percent %';
  }

  @override
  String get ytxPreparing => 'Preparando la descarga…';

  @override
  String ytxEta(String time) {
    return 'Quedan $time';
  }

  @override
  String ytxCutting(int done, int total) {
    return 'Cortando $done de $total';
  }

  @override
  String get ytxKeepOpen => 'Mantén la app abierta hasta que termine.';

  @override
  String get ytxCancel => 'Cancelar';

  @override
  String get ytxCancelTitle => '¿Cancelar la exportación?';

  @override
  String get ytxCancelBody => 'Los clips ya creados se conservan.';

  @override
  String get ytxCancelKeep => 'Seguir exportando';

  @override
  String get ytxCancelConfirm => 'Cancelar exportación';

  @override
  String get ytxCancelled => 'Exportación cancelada';

  @override
  String get ytxDone => 'Exportación terminada';

  @override
  String ytxDoneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips guardados en la Biblioteca.',
      one: '1 clip guardado en la Biblioteca.',
      zero: 'No se ha guardado ningún clip.',
    );
    return '$_temp0';
  }

  @override
  String ytxFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips han fallado',
      one: '1 clip ha fallado',
    );
    return '$_temp0';
  }

  @override
  String ytxSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marcas omitidas',
      one: '1 marca omitida',
    );
    return '$_temp0';
  }

  @override
  String get ytxSkippedOutOfRange => 'Fuera del vídeo';

  @override
  String get ytxSkippedTooShort => 'Dura menos de 0,3 s';

  @override
  String get ytxOpenSession => 'Abrir sesión';

  @override
  String get ytxRetryFailed => 'Reintentar fallidos';

  @override
  String get ytxRetry => 'Reintentar';

  @override
  String get ytxClose => 'Cerrar';

  @override
  String get ytxErrorInvalidUrl => 'El enlace del vídeo no es válido.';

  @override
  String get ytxErrorDownload =>
      'No se pudo descargar el vídeo. Comprueba la conexión y que sea público.';

  @override
  String get ytxErrorDiskFull =>
      'No queda espacio en el dispositivo. Libera espacio y vuelve a intentarlo.';

  @override
  String get ytxErrorCachePurged =>
      'El sistema borró el vídeo descargado. Vuelve a intentarlo.';

  @override
  String get ytxErrorCut => 'No se pudo cortar este clip.';

  @override
  String get ytxErrorSave => 'No se pudo guardar el clip en la Biblioteca.';

  @override
  String get ytxErrorGeneric => 'No se pudo completar la exportación.';

  @override
  String get ytxBlockedCapture =>
      'Hay un directo o una captura en curso. Termínalo antes de exportar.';

  @override
  String get ytxBlockedBusy => 'Ya hay otra descarga en curso.';

  @override
  String get ytxBlockedNotSynced =>
      'Sincroniza primero el proyecto con su vídeo.';

  @override
  String get ytxAndroidOnlyBody =>
      'Descargar y cortar clips solo está disponible en la app de Android. Aquí puedes exportar las marcas en CSV o XML.';

  @override
  String ytxNotesPlayers(String players) {
    return 'Jugadores: $players';
  }

  @override
  String get ytsyncLink => 'Vincular vídeo';

  @override
  String get ytsyncLinkHint => 'Pega el enlace de YouTube del partido.';

  @override
  String get ytsyncLinkButton => 'Vincular';

  @override
  String get ytsyncChangeVideo => 'Cambiar vídeo';

  @override
  String get ytsyncChangeVideoBody =>
      'Las marcas se conservan. Tendrás que volver a indicar el pitido inicial.';

  @override
  String get ytsyncSeekHint => 'Avanza el vídeo hasta el pitido inicial.';

  @override
  String get ytsyncInstruction =>
      'Busca el pitido inicial en el vídeo y pulsa Sincronizar Marcas';

  @override
  String get ytsyncStartHere => 'Sincronizar Inicio Aquí';

  @override
  String get ytsyncSecondHalfHere => 'Sincronizar 2ª parte aquí';

  @override
  String get ytsyncSecondHalfHint =>
      'Opcional: busca el inicio de la 2ª parte para ajustarla mejor.';

  @override
  String get ytsyncSecondHalfMissing =>
      'Sin punto de 2ª parte: se usa el pitido inicial y puede haber desfase.';

  @override
  String get ytsyncDone => 'Marcas sincronizadas';

  @override
  String get ytsyncPending => 'Sin sincronizar';

  @override
  String ytsyncStartAt(String time) {
    return 'Pitido inicial en $time';
  }

  @override
  String ytsyncSecondAt(String time) {
    return '2ª parte en $time';
  }

  @override
  String get ytsyncResync => 'Volver a sincronizar';

  @override
  String get ytsyncResyncBody =>
      'Las marcas se recalculan desde su instante. ¿Conservar los ajustes finos?';

  @override
  String get ytsyncResyncKeep => 'Conservar ajustes';

  @override
  String get ytsyncResyncReset => 'Borrar ajustes';

  @override
  String get ytsyncHereIs => 'Está aquí';

  @override
  String get ytsyncHereIsHint =>
      'El vídeo muestra esta marca: colocar todas a partir de aquí.';

  @override
  String get ytsyncReview => 'Revisa las marcas';

  @override
  String get ytsyncFineTune => 'Ajuste fino';

  @override
  String ytsyncBack(int seconds) {
    return '−$seconds s';
  }

  @override
  String ytsyncForward(int seconds) {
    return '+$seconds s';
  }

  @override
  String get ytsyncUseCurrent => 'Usar posición actual';

  @override
  String get ytsyncSetStart => 'Inicio aquí';

  @override
  String get ytsyncSetEnd => 'Fin aquí';

  @override
  String ytsyncClipRange(String start, String end) {
    return 'Clip de $start a $end';
  }

  @override
  String get ytsyncOutOfRange => 'Fuera del vídeo: no se exportará';

  @override
  String ytsyncOutOfRangeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marcas caen fuera del vídeo',
      one: '1 marca cae fuera del vídeo',
    );
    return '$_temp0';
  }

  @override
  String get ytsyncLiveStream =>
      'El vídeo está en directo: aún no se comprueba la duración.';

  @override
  String get ytsyncPlayerNotReady => 'Espera a que cargue el vídeo.';

  @override
  String get livetagTitle => 'Partido en vivo';

  @override
  String get livetagNav => 'Marcado en vivo';

  @override
  String get livetagNavDescription =>
      'Marca un partido mientras se juega y vincula el vídeo después.';

  @override
  String get livetagIntro =>
      'Marca las jugadas durante el partido, sin vídeo. Después podrás vincular el de YouTube.';

  @override
  String get livetagNewTitle => 'Nuevo partido';

  @override
  String get livetagNameLabel => 'Título';

  @override
  String livetagDefaultTitle(String date) {
    return 'Partido $date';
  }

  @override
  String get livetagTeamLabel => 'Equipo';

  @override
  String get livetagNoTeam => 'Sin equipo';

  @override
  String get livetagOpponentLabel => 'Rival';

  @override
  String get livetagHalfLabel => 'Duración de cada parte';

  @override
  String livetagMinutes(int count) {
    return '$count min';
  }

  @override
  String get livetagCreate => 'Crear partido';

  @override
  String get livetagCreateFailed => 'No se pudo crear el partido.';

  @override
  String get livetagRecent => 'Partidos anteriores';

  @override
  String get livetagNoMatches => 'Aún no hay partidos.';

  @override
  String livetagMarkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marcas',
      one: '1 marca',
      zero: 'Sin marcas',
    );
    return '$_temp0';
  }

  @override
  String get livetagDelete => 'Borrar partido';

  @override
  String get livetagDeleteTitle => '¿Borrar este partido?';

  @override
  String livetagDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se borrarán el partido y sus $count marcas.',
      one: 'Se borrarán el partido y su marca.',
      zero: 'Se borrará el partido.',
    );
    return '$_temp0';
  }

  @override
  String get livetagDeleteConfirm => 'Borrar';

  @override
  String get livetagCancel => 'Cancelar';

  @override
  String get livetagNotFound => 'Este partido ya no existe.';

  @override
  String get livetagLibraryUnavailable =>
      'El marcado en vivo necesita la biblioteca, que no está disponible aquí.';

  @override
  String get livetagKickoff => 'Pitido Inicial';

  @override
  String get livetagKickoffHint => 'Púlsalo justo cuando pite el árbitro.';

  @override
  String get livetagHalftime => 'Descanso';

  @override
  String get livetagSecondHalf => 'Inicio 2ª parte';

  @override
  String get livetagFinish => 'Finalizar Partido';

  @override
  String get livetagFinishTitle => '¿Finalizar el partido?';

  @override
  String livetagFinishBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han guardado $count marcas.',
      one: 'Se ha guardado 1 marca.',
      zero: 'No se ha guardado ninguna marca.',
    );
    return '$_temp0';
  }

  @override
  String get livetagFinishConfirm => 'Finalizar';

  @override
  String get livetagPhaseNotStarted => 'Sin empezar';

  @override
  String get livetagPhaseFirst => '1ª parte';

  @override
  String get livetagPhaseHalftime => 'Descanso';

  @override
  String get livetagPhaseSecond => '2ª parte';

  @override
  String get livetagPhaseFinished => 'Finalizado';

  @override
  String get livetagNoTimeouts => 'El reloj no descuenta los tiempos muertos.';

  @override
  String get livetagMarkDisabled =>
      'Pulsa Pitido Inicial para empezar a marcar.';

  @override
  String livetagMarkSaved(String time) {
    return 'Marca guardada en $time';
  }

  @override
  String get livetagUndo => 'Deshacer';

  @override
  String get livetagMarkDeleted => 'Marca borrada';

  @override
  String get livetagSaveFailed =>
      'No se pudo guardar en la biblioteca. Queda en la copia de seguridad.';

  @override
  String get livetagJournalFailed =>
      'El almacenamiento está lleno: no se pudo escribir la copia de seguridad de las marcas.';

  @override
  String get livetagStorageWarning =>
      'El navegador puede borrar datos si falta espacio. Exporta el partido al terminar.';

  @override
  String get livetagSummaryTitle => 'Resumen del partido';

  @override
  String get livetagSummaryByTag => 'Por etiqueta';

  @override
  String get livetagSyncYoutube => 'Sincronizar con YouTube';

  @override
  String get livetagSyncUnavailable =>
      'La sincronización con YouTube no está disponible en este dispositivo.';

  @override
  String get livetagExport => 'Exportar datos';

  @override
  String get livetagReopen => 'Reabrir partido';

  @override
  String get livetagReopenTitle => '¿Reabrir el partido?';

  @override
  String get livetagReopenBody =>
      'El reloj sigue contando desde el pitido inicial.';

  @override
  String livetagResumeBanner(String title) {
    return 'Partido en curso: $title';
  }

  @override
  String get livetagResume => 'Reanudar';

  @override
  String get livetagRecovered => 'Se han recuperado las marcas.';

  @override
  String get livetagOtherDevice =>
      'Este partido se está marcando en otro dispositivo: solo lectura.';

  @override
  String get livetagOneActive =>
      'Ya hay un partido en curso. Finalízalo antes de empezar otro.';

  @override
  String get livetagClockJumpTitle => 'El reloj del dispositivo ha cambiado';

  @override
  String livetagClockJumpBody(int seconds) {
    return 'Se ha desviado $seconds s del cronómetro. ¿Corregir el pitido inicial?';
  }

  @override
  String get livetagClockJumpFix => 'Corregir';

  @override
  String get livetagClockJumpIgnore => 'Dejarlo';

  @override
  String get livetagClockOddTitle => 'Revisa el reloj del partido';

  @override
  String livetagClockLongBody(String time) {
    return 'El partido lleva $time en marcha. ¿Sigue en juego?';
  }

  @override
  String get livetagClockNegativeBody =>
      'El reloj del dispositivo marca una hora anterior al pitido inicial. Revisa la fecha y la hora.';

  @override
  String get livetagKeepPlaying => 'Sigue en juego';

  @override
  String get livetagTakeControl => 'Tomar el control';

  @override
  String get livetagTakeControlTitle => '¿Tomar el control del partido?';

  @override
  String get livetagTakeControlBody =>
      'Este dispositivo pasará a llevar el reloj y podrá marcar y finalizar; el otro quedará en solo lectura al sincronizar. Hazlo solo si allí ya no se está marcando.';

  @override
  String get livetagOpen => 'Abrir';

  @override
  String livetagOtherActiveBanner(String title) {
    return 'En curso en otro dispositivo: $title';
  }

  @override
  String get livetagOtherActiveTitle =>
      'Hay un partido en curso en otro dispositivo';

  @override
  String livetagOtherActiveBody(String title) {
    return '«$title» sigue en curso. ¿Crear otro partido de todos modos?';
  }

  @override
  String get livetagCreateAnyway => 'Crear igualmente';

  @override
  String livetagClockBackBody(String gap, String time) {
    return 'La hora del dispositivo está $gap por detrás de la última registrada. Si ajustas el pitido inicial, el reloj sigue desde $time.';
  }

  @override
  String livetagClockAwayBody(String gap, String time) {
    return 'El partido no se actualizaba desde hace $gap. Si la hora del dispositivo ha cambiado, ajusta el pitido inicial para seguir desde $time.';
  }

  @override
  String get livetagClockAdjust => 'Ajustar pitido';

  @override
  String get livetagPadMark => 'Marca';

  @override
  String get livetagPadTags => 'Etiquetas';

  @override
  String get livetagPadTagSet => 'Carpeta de etiquetas';

  @override
  String get livetagPadTemplate => 'Plantilla de botones';

  @override
  String get livetagPadNoTemplate => 'Sin plantilla';

  @override
  String get livetagPadPlayers => 'Jugadores';

  @override
  String get livetagPadNoTeam => 'Elige un equipo para marcar dorsales.';

  @override
  String get livetagPadNoPlayers => 'Este equipo no tiene jugadores.';

  @override
  String get livetagPadClearPlayers => 'Quitar jugadores';

  @override
  String get livetagPadRating => 'Valoración';

  @override
  String get livetagRatingPositive => 'Positiva';

  @override
  String get livetagRatingNegative => 'Negativa';

  @override
  String get livetagRatingFavorite => 'Favorita';

  @override
  String get livetagRatingNone => 'Sin valorar';

  @override
  String get livetagPadMargins => 'Márgenes del clip';

  @override
  String get livetagPadMarginsHint =>
      'Segundos que incluye cada clip antes y después de la pulsación.';

  @override
  String get livetagPadBefore => 'Antes';

  @override
  String get livetagPadAfter => 'Después';

  @override
  String livetagSeconds(int count) {
    return '$count s';
  }

  @override
  String get livetagPadShortcutsHint =>
      'Con teclado, pulsa la tecla de cada botón para marcar.';

  @override
  String get livetagHistoryTitle => 'Marcas';

  @override
  String get livetagHistoryEmpty => 'Aún no hay marcas.';

  @override
  String get livetagEditorTitle => 'Editar marca';

  @override
  String get livetagEditorName => 'Título';

  @override
  String get livetagEditorNote => 'Nota';

  @override
  String livetagEditorInstant(String time) {
    return 'Momento $time';
  }

  @override
  String get livetagEditorExtraPlayers =>
      'El clip usa el primer jugador; el resto va en las notas.';

  @override
  String get livetagEditorSave => 'Guardar';

  @override
  String get livetagEditorDelete => 'Borrar marca';

  @override
  String get livetagEditorSaveFailed => 'No se pudo guardar la marca.';
}
