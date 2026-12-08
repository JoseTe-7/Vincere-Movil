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
  String get viewerDrawDone => 'Listo';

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
  String get clubRoleClubAdmin => 'Administrador del club';

  @override
  String get clubRoleHeadCoach => 'Primer entrenador';

  @override
  String get clubRoleAssistantCoach => 'Segundo entrenador';

  @override
  String get clubRoleAnalyst => 'Analista';

  @override
  String get clubRoleGoalkeeperCoach => 'Entrenador de porteros';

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
}
