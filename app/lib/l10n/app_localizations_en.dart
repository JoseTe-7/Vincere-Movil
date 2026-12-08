// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'VincereHandball';

  @override
  String get brandTagline => 'INSTANT REPLAY FOR HANDBALL';

  @override
  String get roleGateTitle => 'How would you like to use it?';

  @override
  String get roleGateSubtitle =>
      'Choose whether this device will record the match or review the plays.';

  @override
  String get roleCamera => 'Add camera';

  @override
  String get roleCameraDescription =>
      'Records the game and keeps the replay buffer.';

  @override
  String get roleViewer => 'Connect to camera';

  @override
  String get roleViewerDescription =>
      'Connects to a camera to watch live and save plays.';

  @override
  String get roleLibrary => 'Clip library';

  @override
  String get labEntry => 'Lab (Phase 0 harness)';

  @override
  String get labUnavailable => 'The lab is only available on Android.';

  @override
  String get switchRole => 'Switch role';

  @override
  String get cameraStarting => 'Starting the camera…';

  @override
  String get cameraPermissionDenied =>
      'VincereHandball needs camera and storage permissions to record. On Android 8.1 and 9, also allow storage access.';

  @override
  String get cameraNoProfiles =>
      'This device has no supported recording quality.';

  @override
  String cameraStartFailed(String error) {
    return 'The camera could not start: $error';
  }

  @override
  String get cameraRetry => 'Try again';

  @override
  String get cameraProfile => 'Quality';

  @override
  String get cameraStartOperating => 'Turn on power-saving mode';

  @override
  String get cameraOperatingHint =>
      'Power-saving mode: tap the screen to light it up again';

  @override
  String cameraOperatingStatus(int seconds, int clips, String temperature) {
    return 'REC · buffer $seconds s · outbox $clips · $temperature';
  }

  @override
  String get cameraWaitingForStats => 'Waiting for statistics…';

  @override
  String get cameraStatCamera => 'Camera';

  @override
  String get cameraStateStreaming => 'Live';

  @override
  String get cameraStatFps => 'Frame rate';

  @override
  String cameraFpsValue(String fps) {
    return '$fps fps';
  }

  @override
  String get cameraStatGaps => 'Frame gaps';

  @override
  String cameraGapsValue(int total, int camera, int gl) {
    return '$total (camera $camera, GL $gl)';
  }

  @override
  String get cameraStatBuffer => 'Buffer';

  @override
  String cameraBufferValue(int seconds, String megabytes) {
    return '$seconds s · $megabytes MB';
  }

  @override
  String get cameraStatOutbox => 'Outbox';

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
  String get cameraStatThermal => 'Thermal status';

  @override
  String get cameraStatBattery => 'Battery';

  @override
  String cameraBatteryValue(String temperature, String percent, String power) {
    return '$temperature · $percent · $power';
  }

  @override
  String get cameraCharging => 'charging';

  @override
  String get cameraNotCharging => 'not charging';

  @override
  String get cameraNotChargingWarning =>
      'Not charging. Connect power for long sessions.';

  @override
  String get cameraNotificationsDenied =>
      'Notifications are off, so Android will not show the recording notice. Recording still works.';

  @override
  String get cameraErrorsTitle => 'Camera errors';

  @override
  String get cameraDismissErrors => 'Dismiss';

  @override
  String get cameraSaveTestClip => 'Save test clip (last 20 s)';

  @override
  String cameraTestClipSaved(String seconds, String megabytes) {
    return 'Test clip saved: $seconds s, $megabytes MB';
  }

  @override
  String cameraTestClipFailed(String error) {
    return 'Test clip failed: $error';
  }

  @override
  String get thermalNone => 'Normal';

  @override
  String get thermalLight => 'Light';

  @override
  String get thermalModerate => 'Moderate';

  @override
  String get thermalSevere => 'Severe';

  @override
  String get thermalCritical => 'Critical';

  @override
  String get thermalEmergency => 'Emergency';

  @override
  String get thermalShutdown => 'Shutdown';

  @override
  String get viewerConnectTitle => 'Connect to the camera';

  @override
  String get viewerAddressLabel => 'Camera address';

  @override
  String get viewerAddressInvalid =>
      'Enter an address like http://192.168.1.20:8080';

  @override
  String get viewerAddressSubmit => 'Continue';

  @override
  String get viewerScanQr => 'Scan QR';

  @override
  String get viewerScanHint => 'Point at the QR shown on the camera';

  @override
  String get viewerScanNotCamera =>
      'This QR is not from a VincereHandball camera. Keep pointing at the camera\'s QR.';

  @override
  String get viewerScanPermissionDenied =>
      'No camera permission. Type the address, or allow the camera in Settings.';

  @override
  String get viewerCodeTitle => 'Enter the code shown on the camera';

  @override
  String viewerCameraAt(String address) {
    return 'Camera at $address';
  }

  @override
  String get viewerCodeLabel => '6-digit code';

  @override
  String get viewerCodeSubmit => 'Connect';

  @override
  String get viewerCodeWrong =>
      'Wrong code. Check the camera screen and try again.';

  @override
  String get viewerCodeTooManyAttempts =>
      'Too many attempts. Wait a minute and try again.';

  @override
  String get viewerCameraUnreachable =>
      'Cannot reach the camera. Check that both devices are on the same Wi-Fi, or use the internet code option.';

  @override
  String get viewerSessionExpired =>
      'The camera started a new session. Enter its new code.';

  @override
  String get viewerChangeCamera => 'Change camera';

  @override
  String get viewerLinkConnecting => 'Connecting…';

  @override
  String get viewerLinkReconnecting => 'Reconnecting…';

  @override
  String get viewerLinkIncompatible =>
      'This camera runs another version of VincereHandball. Update both devices.';

  @override
  String get viewerLiveStarting => 'Starting live view…';

  @override
  String get viewerLiveInterrupted => 'Live view interrupted. Restarting…';

  @override
  String get viewerLiveRestart => 'Restart live view';

  @override
  String get viewerStatusRec => 'REC';

  @override
  String get viewerStatusIdle => 'Not recording';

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
    return 'SAVE $seconds s';
  }

  @override
  String viewerSaveQuick(int seconds) {
    return '$seconds s';
  }

  @override
  String viewerSaveHint(int seconds) {
    return 'Saves the last seconds plus $seconds s after the tap.';
  }

  @override
  String get viewerSessionOnlyNotice =>
      'Clips stay in this browser tab only. Download the ones you want to keep.';

  @override
  String get viewerClipsEmpty => 'Saved clips appear here.';

  @override
  String get viewerClipRequesting => 'Requesting…';

  @override
  String get viewerClipRecording => 'Recording…';

  @override
  String get viewerClipDownloadingStarted => 'Downloading…';

  @override
  String viewerClipDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get viewerClipReady => 'Ready';

  @override
  String get viewerClipFailedRequest => 'The camera did not answer';

  @override
  String get viewerClipFailedDownload => 'Download failed';

  @override
  String get viewerClipFailedChecksum => 'The download was corrupted';

  @override
  String get viewerClipExpired => 'Expired on the camera';

  @override
  String get viewerClipRetry => 'Retry';

  @override
  String get viewerClipDownload => 'Download';

  @override
  String get viewerReviewPrevFrame => 'Previous frame';

  @override
  String get viewerReviewNextFrame => 'Next frame';

  @override
  String viewerReviewBackFrames(int count) {
    return 'Go back $count frames';
  }

  @override
  String viewerReviewForwardFrames(int count) {
    return 'Advance $count frames';
  }

  @override
  String viewerReviewFrameCounter(int current, int total) {
    return 'Frame $current of $total';
  }

  @override
  String get viewerDraw => 'Draw';

  @override
  String get viewerDrawColor => 'Colour';

  @override
  String get viewerDrawUndo => 'Undo';

  @override
  String get viewerDrawClear => 'Clear drawing';

  @override
  String get viewerDrawDone => 'Done';

  @override
  String get viewerDrawRedo => 'Redo';

  @override
  String get viewerDrawFold => 'Collapse tools';

  @override
  String get viewerDrawExpand => 'Show tools';

  @override
  String get viewerDrawCustomColor => 'Custom colour';

  @override
  String get viewerDrawHex => 'Hex';

  @override
  String get viewerDrawApply => 'Apply';

  @override
  String get viewerDrawWidth => 'Thickness';

  @override
  String get viewerDrawToolEraser => 'Eraser';

  @override
  String get viewerDrawHintEraser =>
      'Tap or swipe over a stroke, zone, spotlight or arrow to erase it.';

  @override
  String viewerDrawOpacityValue(int percent) {
    return 'Opacity $percent%';
  }

  @override
  String get viewerDrawFollow => 'Follow motion (0.5x)';

  @override
  String get viewerDrawFollowHint =>
      'Select a spotlight or an arrow, press Play and drag your finger while the video runs.';

  @override
  String get viewerDrawRecording => 'Recording';

  @override
  String get viewerDrawFollowPlay => 'Play at 0.5x';

  @override
  String get viewerDrawFollowPause => 'Pause';

  @override
  String get viewerDrawFollowRestart => 'Back to the start of the drawing';

  @override
  String get viewerDrawOpacity => 'Opacity';

  @override
  String get viewerDrawArrowStraight => 'Straight';

  @override
  String get viewerDrawArrowCurved => 'Curved';

  @override
  String get viewerDrawArrowDashed => 'Dashed';

  @override
  String get viewerDrawCurveFlip => 'Bend the other way';

  @override
  String get viewerDrawToolPen => 'Pen';

  @override
  String get viewerDrawToolArrow => 'Arrow';

  @override
  String get viewerDrawToolZone => 'Shaded zone';

  @override
  String get viewerDrawToolSpotlight => 'Spotlight';

  @override
  String get viewerDrawToolCourt => 'Court';

  @override
  String get viewerDrawHintPen => 'Draw freehand.';

  @override
  String get viewerDrawHintArrow => 'Drag from start to end.';

  @override
  String get viewerDrawHintZone =>
      'Drag to create the zone. Tap a side to add a vertex; long-press a vertex to delete it.';

  @override
  String get viewerDrawHintSpotlight =>
      'Tap to place a spotlight; drag it to move it.';

  @override
  String get viewerDrawHintCourt =>
      'Drag from one corner of the visible court to the other.';

  @override
  String get clipEditModeTrim => 'Trim';

  @override
  String get clipEditModePaint => 'Draw';

  @override
  String get clipEditModeSpeed => 'Speed';

  @override
  String get clipEditTrimHint => 'Select the part you want to keep';

  @override
  String get clipEditDrawingsNote =>
      'Drawings are applied to every frame of the saved clip.';

  @override
  String get clipEditSpeedAdd => 'New segment';

  @override
  String get clipEditFreezeAdd => 'Freeze here';

  @override
  String get clipEditSpeedEmpty =>
      'Add a segment to change the speed, or freeze the picture at the current moment.';

  @override
  String get clipEditSpeedPreviewNote =>
      'Speed and freezes are previewed here; they will be applied to the exported video in a future version.';

  @override
  String get viewerReviewPlay => 'Play';

  @override
  String get viewerReviewPause => 'Pause';

  @override
  String viewerReviewSpeed(double speed) {
    final intl.NumberFormat speedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String speedString = speedNumberFormat.format(speed);

    return '$speedString×';
  }

  @override
  String get viewerReviewError => 'This clip cannot be played here.';

  @override
  String get cameraPairingTitle => 'Connect a viewer';

  @override
  String get cameraPairingCode => 'Pairing code';

  @override
  String get cameraPairingScanHint =>
      'Scan the QR code, or open this address in a browser on the same Wi-Fi:';

  @override
  String get cameraPairingNoNetwork =>
      'No Wi-Fi or hotspot found. Turn on the hotspot or join a Wi-Fi network.';

  @override
  String cameraViewersConnected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count viewers connected',
      one: '1 viewer connected',
      zero: 'No viewers connected',
    );
    return '$_temp0';
  }

  @override
  String cameraOperatingViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count viewers',
      one: '1 viewer',
    );
    return '$_temp0';
  }

  @override
  String get serverStarting => 'Starting the viewer server…';

  @override
  String serverStartFailed(String error) {
    return 'The viewer server could not start: $error';
  }

  @override
  String get viewerStatusTitle => 'Camera status';

  @override
  String get viewerStatusRecording => 'Recording';

  @override
  String get viewerStatusFpsLabel => 'Frame rate';

  @override
  String get viewerStatusBufferLabel => 'Replay buffer';

  @override
  String viewerStatusSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get viewerStatusPendingLabel => 'Clips pending on the camera';

  @override
  String get viewerStatusTemperatureLabel => 'Temperature';

  @override
  String get viewerStatusBatteryLabel => 'Battery';

  @override
  String viewerStatusBatteryPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerStatusCharging => 'charging';

  @override
  String get viewerStatusNotCharging => 'not charging';

  @override
  String get viewerProblemDisconnected => 'Disconnected';

  @override
  String get viewerProblemHot => 'Overheating';

  @override
  String viewerProblemBatteryLow(int percent) {
    return 'Battery $percent%';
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
  String get viewerClipChangeTag => 'Tag';

  @override
  String get viewerClipNoTag => 'No tag';

  @override
  String get viewerFilterAll => 'All';

  @override
  String get viewerTagDefaultGood => 'Good';

  @override
  String get viewerTagDefaultBad => 'Bad';

  @override
  String get viewerTagDefaultOther => 'Other';

  @override
  String get viewerTagsEdit => 'Edit tags';

  @override
  String get viewerTagsTitle => 'Tags';

  @override
  String get viewerTagsAdd => 'Add tag';

  @override
  String get viewerTagsEmpty => 'No tags. Add one to label your clips.';

  @override
  String get viewerTagEdit => 'Edit tag';

  @override
  String get viewerTagName => 'Name';

  @override
  String get viewerTagColor => 'Colour';

  @override
  String get viewerTagDelete => 'Delete tag';

  @override
  String get viewerTagCancel => 'Cancel';

  @override
  String get viewerTagOk => 'Save';

  @override
  String get cameraAdvanced => 'Advanced';

  @override
  String cameraHotWarning(String level) {
    return 'The phone is hot ($level). Shade it or lower the quality.';
  }

  @override
  String viewerTagDeleted(String name) {
    return '\"$name\" deleted';
  }

  @override
  String get viewerTagUndo => 'Undo';

  @override
  String get recTitle => 'Full recording';

  @override
  String get recRecord => 'Record';

  @override
  String get recResume => 'Resume';

  @override
  String get recPause => 'Pause';

  @override
  String get recFinish => 'Finish';

  @override
  String get recOptions => 'Recording options';

  @override
  String get recFromNow => 'Record from now';

  @override
  String get recResumeFromNow => 'Resume from now';

  @override
  String recIncludeLast(int seconds) {
    return 'Record including the last $seconds s';
  }

  @override
  String recResumeIncludeLast(int seconds) {
    return 'Resume including the last $seconds s';
  }

  @override
  String get recIdle => 'Not recording';

  @override
  String recPaused(String elapsed) {
    return 'Paused · $elapsed';
  }

  @override
  String recPart(int part) {
    return 'part $part';
  }

  @override
  String recRemaining(String time) {
    return '$time left';
  }

  @override
  String recLowSpace(String time) {
    return 'Low space: $time left';
  }

  @override
  String get recLowSpaceUnknown => 'Low space on the camera';

  @override
  String recFree(String gigabytes) {
    return '$gigabytes GB free';
  }

  @override
  String get recFinishTitle => 'Finish the recording?';

  @override
  String recFinishBody(String elapsed) {
    return 'The $elapsed recorded will be saved to the camera\'s gallery (Movies/VincereHandball).';
  }

  @override
  String get recFinishKeep => 'Keep recording';

  @override
  String recSaved(int parts, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      parts,
      locale: localeName,
      other:
          'Recording saved to the camera\'s gallery ($duration, $parts parts)',
      one: 'Recording saved to the camera\'s gallery ($duration)',
    );
    return '$_temp0';
  }

  @override
  String recSavedLowSpace(String duration) {
    return 'The camera ran out of space: the recording stopped and was saved ($duration)';
  }

  @override
  String recSavedError(String duration) {
    return 'The recording stopped because of an error; what was recorded is saved ($duration)';
  }

  @override
  String recRecovered(String duration) {
    return 'Recovered a $duration recording';
  }

  @override
  String get recRecoveredHint =>
      'It was left open when the app closed. It is in the gallery (Movies/VincereHandball).';

  @override
  String get recNoSpace =>
      'Not enough space on the camera to record (it needs 1 GB free)';

  @override
  String recFailed(String message) {
    return 'Recording failed: $message';
  }

  @override
  String get viewerClipSaveToGallery => 'Save to gallery';

  @override
  String get viewerClipShare => 'Share';

  @override
  String get viewerClipSavedToGallery => 'Saved to the gallery';

  @override
  String get viewerClipGalleryDenied => 'No permission to save to the gallery';

  @override
  String get viewerClipExportNoSpace => 'Not enough space on the phone';

  @override
  String get viewerClipExportFailed => 'Couldn\'t export the clip';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryChangeSession => 'Change session';

  @override
  String get librarySessionLatest => 'Latest session';

  @override
  String get librarySessionContinue => 'Continue';

  @override
  String get librarySessionNew => 'New session';

  @override
  String get librarySessionName => 'Name';

  @override
  String librarySessionDefaultName(String type, String date) {
    return '$type $date';
  }

  @override
  String get librarySessionTemplate => 'Tag template';

  @override
  String get librarySessionStart => 'Start session';

  @override
  String get librarySessionTypeMatch => 'Match';

  @override
  String get librarySessionTypeTraining => 'Training';

  @override
  String get librarySessionTypeOther => 'Other';

  @override
  String librarySessionClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
      zero: 'no clips',
    );
    return '$_temp0';
  }

  @override
  String get librarySessionClipsEmpty => 'No clips in this session.';

  @override
  String get libraryEmpty => 'No sessions yet.';

  @override
  String librarySelected(int count) {
    return '$count selected';
  }

  @override
  String get librarySelectAll => 'Select all';

  @override
  String get libraryExport => 'Export';

  @override
  String get libraryExportJoinedGallery => 'One video → gallery';

  @override
  String get libraryExportJoinedShare => 'One video → share';

  @override
  String get libraryExportZip => 'ZIP with separate videos';

  @override
  String get libraryExporting => 'Exporting…';

  @override
  String get libraryDelete => 'Delete';

  @override
  String libraryDeleteClipsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count clips? This can\'t be undone.',
      one: 'Delete 1 clip? This can\'t be undone.',
    );
    return '$_temp0';
  }

  @override
  String get libraryDeleteSession => 'Delete session';

  @override
  String libraryDeleteSessionConfirm(String name) {
    return 'Delete \"$name\" and all its clips? This can\'t be undone.';
  }

  @override
  String get libraryTemplatesTitle => 'Tag templates';

  @override
  String get libraryTemplateBuiltIn => 'Built-in';

  @override
  String get libraryTemplateExport => 'Copy as JSON';

  @override
  String get libraryTemplateExported => 'Template copied to the clipboard';

  @override
  String get libraryTemplateImport => 'Import JSON';

  @override
  String get libraryTemplateImportHint =>
      'Paste a template exported from VincereHandball';

  @override
  String libraryTemplateImported(String name) {
    return '\"$name\" imported';
  }

  @override
  String libraryTemplateImportError(String reason) {
    return 'Not a valid template: $reason';
  }

  @override
  String get libraryTemplateDelete => 'Delete template';

  @override
  String get libraryTemplateFootball => 'Football';

  @override
  String get libraryTemplateBasketball => 'Basketball';

  @override
  String get libraryTemplateHandball => 'Handball';

  @override
  String get libraryTemplateHockey => 'Hockey';

  @override
  String get libraryTemplateGeneric => 'Generic';

  @override
  String get libraryTemplateMigrated => 'My tags';

  @override
  String get libraryTagAttack => 'Attack';

  @override
  String get libraryTagDefense => 'Defence';

  @override
  String get libraryTagTransition => 'Transition';

  @override
  String get libraryTagSetPiece => 'Set piece';

  @override
  String get libraryTagGoal => 'Goal';

  @override
  String get libraryTagShot => 'Shot';

  @override
  String get libraryTagFoul => 'Foul';

  @override
  String get libraryTagCorner => 'Corner';

  @override
  String get libraryTagFreeKick => 'Free kick';

  @override
  String get libraryTagTurnover => 'Turnover';

  @override
  String get libraryTagBasket => 'Basket';

  @override
  String get libraryTagThreePointer => '3-pointer';

  @override
  String get libraryTagRebound => 'Rebound';

  @override
  String get libraryTagSteal => 'Steal';

  @override
  String get libraryTagSave => 'Save';

  @override
  String get libraryTagSevenMeters => '7 m throw';

  @override
  String get libraryTagPenalty => 'Penalty';

  @override
  String get viewerNearbyTitle => 'Cameras on this network';

  @override
  String get viewerNearbySearching => 'Looking for cameras…';

  @override
  String get viewerNearbyIncompatible => 'Different VincereHandball version';

  @override
  String get viewerNearbyOther => 'Or connect another way';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSaveSection => 'Save button';

  @override
  String get settingsDefaultDuration => 'Default duration';

  @override
  String get settingsQuickPresets => 'Quick buttons';

  @override
  String settingsQuickPresetsHint(int max) {
    return 'Choose up to $max. Each one saves at once with its own duration.';
  }

  @override
  String settingsPostRoll(int seconds) {
    return 'Post-roll: $seconds s';
  }

  @override
  String get settingsPostRollHint =>
      'Seconds still recorded after you tap Save.';

  @override
  String get settingsDisplaySection => 'Display';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsStorageSection => 'Storage';

  @override
  String get settingsStorageClips => 'Saved clips';

  @override
  String settingsStorageUsage(String size, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$size in $_temp0';
  }

  @override
  String get settingsStorageUnavailable => 'Could not read the storage used.';

  @override
  String viewerClipDeleted(String name) {
    return '$name deleted';
  }

  @override
  String get viewerClipUndo => 'Undo';

  @override
  String get viewerTagPanelTitle => 'Tag this play';

  @override
  String get viewerTagPanelClose => 'Close';

  @override
  String get labCameraPermissionDenied =>
      'Camera or storage permission denied.';

  @override
  String labLogError(Object message) {
    return 'ERROR: $message';
  }

  @override
  String labLogCamera(Object state) {
    return 'Camera: $state';
  }

  @override
  String labLogThermal(Object action, Object status) {
    return 'Thermal: status $status · action $action';
  }

  @override
  String labLogStarted(
    Object encoder,
    Object high,
    Object orientation,
    Object profile,
  ) {
    return 'Started with $profile · encoder $encoder · high profile $high · orientation $orientation°';
  }

  @override
  String labLogStartFailed(Object error) {
    return 'Could not start: $error';
  }

  @override
  String labLogSaved(
    Object assembly,
    Object duration,
    Object id,
    Object megabytes,
    Object total,
  ) {
    return 'Saved clip $id: $duration s, $megabytes MB · assembly $assembly ms · total $total ms';
  }

  @override
  String labLogSaveFailed(Object error) {
    return 'Could not save clip: $error';
  }

  @override
  String labServerLabel(Object url) {
    return 'Server: $url';
  }

  @override
  String get labStart => 'Start';

  @override
  String get labStop => 'Stop';

  @override
  String labSaveSeconds(Object seconds) {
    return 'Save $seconds s';
  }

  @override
  String get labProfileLabel => 'Quality';

  @override
  String get labFpsLabel => 'Frames per second';

  @override
  String get labEncodedFrames => 'Encoded frames';

  @override
  String get labFrameGaps => 'Frame gaps';

  @override
  String get labPlugged => 'plugged in';

  @override
  String get labUnplugged => 'not plugged in';

  @override
  String get labThermalActionNone => 'no change';

  @override
  String get labThermalActionPreviewOff => 'turn off preview';

  @override
  String get labThermalActionReduceLiveBitrate => 'reduce live-stream bitrate';

  @override
  String get labThermalActionReduceFps => 'reduce frame rate';

  @override
  String get labThermalActionReduceResolution => 'reduce resolution';

  @override
  String get labThermalActionStopLive => 'stop live stream';

  @override
  String get labThermalLabel => 'Thermal status';

  @override
  String get labHeadroomLabel => 'headroom';

  @override
  String get libraryLoadError => 'The library could not be loaded.';

  @override
  String get labYes => 'yes';

  @override
  String get labNo => 'no';

  @override
  String get librarySearch => 'Search clips';

  @override
  String get librarySearchHint => 'Title, notes or tag';

  @override
  String get libraryViewGrid => 'Grid view';

  @override
  String get libraryViewList => 'List view';

  @override
  String get librarySort => 'Sort clips';

  @override
  String get librarySortNewest => 'Newest first';

  @override
  String get librarySortOldest => 'Oldest first';

  @override
  String get librarySortTitle => 'Title';

  @override
  String get libraryDeleteFailed =>
      'Could not delete the selected video files. The clips are still listed.';

  @override
  String get libraryNoMatches => 'No clips match the search.';

  @override
  String get viewerRelayMissing =>
      'No relay server is set. Scan the camera\'s QR (with remote access on) or enter the relay address in Settings.';

  @override
  String get viewerCameraNotFound =>
      'No online camera uses that code. Check the code and that the camera has remote access on.';

  @override
  String get viewerRemoteCodeButton => 'Connect over the internet with a code';

  @override
  String get dossierPickerSearchHint => 'Clip, notes, player or number';

  @override
  String get dossierFilterTeam => 'Team';

  @override
  String get dossierFilterSession => 'Session / match';

  @override
  String get dossierFilterFolder => 'Tag folder';

  @override
  String get dossierFilterRating => 'Rating';

  @override
  String get dossierFilterPlayer => 'Player';

  @override
  String get dossierFilterTags => 'Tags';

  @override
  String get dossierFilterClear => 'Clear';

  @override
  String get dossierFilterDone => 'Done';

  @override
  String get dataExportCsv => 'Export data (CSV)';

  @override
  String get dataExportXml => 'Export XML (Sportscode)';

  @override
  String get dataExportPreparing => 'Preparing export…';

  @override
  String get dataExportFailed => 'Could not export the data.';

  @override
  String get dataExportUntagged => 'Untagged';

  @override
  String get dataExportGroupPlayer => 'Player';

  @override
  String get dataExportGroupRating => 'Rating';

  @override
  String get dataExportGroupNote => 'Note';

  @override
  String get dataExportGroupSession => 'Session';

  @override
  String get dataExportGroupTeam => 'Team';

  @override
  String get presentationAction => 'Present';

  @override
  String get presentationPause => 'Pause';

  @override
  String get presentationPlay => 'Play';

  @override
  String get presentationDraw => 'Draw';

  @override
  String get presentationDrawDone => 'Done';

  @override
  String get presentationPrevious => 'Previous clip';

  @override
  String get presentationNext => 'Next clip';

  @override
  String get presentationClose => 'Close presentation';

  @override
  String get presentationSlow => 'Slow speed 0.5x';

  @override
  String get presentationNormal => 'Normal speed 1x';

  @override
  String presentationSkipped(int count) {
    return 'Skipped $count clips no longer in the library.';
  }

  @override
  String get presentationEmpty => 'No clips to present.';

  @override
  String get presentationError => 'This clip could not be played.';

  @override
  String get clubRoleClubAdmin => 'Club administrator';

  @override
  String get clubRoleHeadCoach => 'Head coach';

  @override
  String get clubRoleAssistantCoach => 'Assistant coach';

  @override
  String get clubRoleAnalyst => 'Analyst';

  @override
  String get clubRoleGoalkeeperCoach => 'Goalkeeper coach';

  @override
  String get clubSectionHeader => 'Club';

  @override
  String get clubSectionFooter =>
      'Sets which teams, sessions and clips you see on this device. This is interface visibility, not security.';

  @override
  String get clubNameLabel => 'Club name';

  @override
  String get clubNameDefault => 'My club';

  @override
  String get clubActiveProfile => 'Active profile';

  @override
  String get clubActiveProfileTitle => 'Who is using the app?';

  @override
  String get clubMyTeams => 'My teams and roles';

  @override
  String get clubNoAssignments => 'No teams assigned';

  @override
  String get clubManage => 'Manage assignments';

  @override
  String get clubManageTitle => 'Club management';

  @override
  String get clubCoachesHeader => 'Coaches';

  @override
  String get clubAddCoach => 'Add coach';

  @override
  String get clubCoachNameLabel => 'Full name';

  @override
  String get clubAssignRole => 'Assign team and role';

  @override
  String get clubWholeClub => 'Whole club';

  @override
  String get clubTeamLabel => 'Team';

  @override
  String get clubRoleLabel => 'Role';

  @override
  String get clubNoTeamsYet =>
      'There are no teams yet. Create them in the Teams section.';

  @override
  String get clubRemoveCoach => 'Remove coach';

  @override
  String clubRemoveCoachConfirm(String name) {
    return 'Remove $name and their assignments?';
  }

  @override
  String get clubUnnamedCoach => 'No name';

  @override
  String get clubAuthorFilter => 'Author';

  @override
  String get clubAuthorUnknown => 'No author';

  @override
  String get taggersTitle => 'Taggers';

  @override
  String get taggersHostHint =>
      'Anyone who scans the camera\'s QR and uses their own pad tags in this session. It proves they know the QR; it is not strong security.';

  @override
  String get taggersEmpty => 'Nobody has joined yet';

  @override
  String get taggersOnline => 'Online';

  @override
  String get taggersOffline => 'Offline';

  @override
  String get taggersKick => 'Remove';

  @override
  String taggersKicked(String name) {
    return '$name was removed from the session';
  }

  @override
  String get taggersShowQr => 'Show QR to join';

  @override
  String taggersDiscarded(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages dropped (bad signature or time)',
      one: '1 message dropped (bad signature or time)',
    );
    return '$_temp0';
  }

  @override
  String get taggersJoinScan => 'Join with the QR';

  @override
  String get taggersNeedKey => 'Scan the camera\'s QR to tag as a team.';

  @override
  String get taggersPasteLink => 'Paste link';

  @override
  String get taggersLinkLabel => 'QR link';

  @override
  String get taggersLinkInvalid => 'That link does not carry the team key.';

  @override
  String get taggersJoining => 'Joining the team…';

  @override
  String taggersJoined(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In the team · $count taggers',
      one: 'In the team · 1 tagger',
    );
    return '$_temp0';
  }

  @override
  String get taggersWaiting =>
      'No connection to the camera: your tags are kept and will be sent when it is back.';

  @override
  String taggersPending(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags not sent yet',
      one: '1 tag not sent yet',
    );
    return '$_temp0';
  }

  @override
  String get taggersRejectedKey =>
      'The QR key is not valid. Scan the camera\'s current QR.';

  @override
  String get taggersRejectedClock =>
      'This device\'s clock does not match the camera\'s.';

  @override
  String get taggersRejectedOther => 'The camera did not accept the join.';

  @override
  String get taggersKickedYou =>
      'The camera removed you from the tagging team.';

  @override
  String taggerRemoteNotice(String name, String tag) {
    return '$name tagged «$tag»';
  }

  @override
  String taggerRemoteUntag(String name, String tag) {
    return '$name removed «$tag»';
  }

  @override
  String get taggerUnknownTag => 'a tag';
}
