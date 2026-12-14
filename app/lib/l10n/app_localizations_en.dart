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
  String get clubRoleClubAdmin => 'Club admin';

  @override
  String get clubRoleHeadCoach => 'Head coach';

  @override
  String get clubRoleAssistantCoach => 'Assistant coach';

  @override
  String get clubRoleAnalyst => 'Staff / Analyst';

  @override
  String get clubRoleGoalkeeperCoach => 'Goalkeeper coach';

  @override
  String get clubRoleMonitor => 'Monitor';

  @override
  String get clubGenderLabel => 'Gender';

  @override
  String get clubGenderMale => 'Male';

  @override
  String get clubGenderFemale => 'Female';

  @override
  String get clubGenderMixed => 'Mixed';

  @override
  String get clubGenderNone => 'Not set';

  @override
  String get clubTeamsMine => 'My teams';

  @override
  String get clubTeamsAll => 'All teams';

  @override
  String get clubTeamsSearch => 'Search teams';

  @override
  String get clubTeamsNoResults => 'No teams match your search.';

  @override
  String get clubTeamsNoCategory => 'No category';

  @override
  String clubTeamsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count teams',
      one: '1 team',
    );
    return '$_temp0';
  }

  @override
  String get clubTeamSwitchTitle => 'Switch team';

  @override
  String get clubTeamSwitchTooltip => 'Change active team';

  @override
  String get clubTeamSwitchNone => 'No team';

  @override
  String get clubAssignPickTeams => 'Teams (one or more)';

  @override
  String clubAssignSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assign to $count teams',
      one: 'Assign to 1 team',
    );
    return '$_temp0';
  }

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

  @override
  String get youtubeLiveCaptureBadge => 'LIVE ON CAPTURE';

  @override
  String get youtubeLiveBuffer => 'Buffer: 75 s';

  @override
  String get libraryUploadDriveTitle => 'Upload to Google Drive';

  @override
  String get libraryExportSelectionTitle => 'Export selection';

  @override
  String get dossierExportTitle => 'Export dossier';

  @override
  String get libraryConfirmTitle => 'Confirm';

  @override
  String get telestratorModeFreeze => 'Freeze frame';

  @override
  String get telestratorModeWindow => 'In motion';

  @override
  String get telestratorModeLabel => 'When the drawing shows';

  @override
  String telestratorSecondsShort(String value) {
    return '$value s';
  }

  @override
  String get telestratorWindowDecrease => 'Shorten';

  @override
  String get telestratorWindowIncrease => 'Lengthen';

  @override
  String get telestratorWindowDuration => 'Visible time';

  @override
  String get telestratorFreezeDuration => 'Pause length';

  @override
  String get telestratorLayersTitle => 'Drawing layers';

  @override
  String telestratorLayerFreeze(String time, String hold) {
    return 'Pause at $time, $hold';
  }

  @override
  String telestratorLayerWindow(String start, String end) {
    return 'Window $start to $end';
  }

  @override
  String get telestratorLayerDelete => 'Delete layer';

  @override
  String get telestratorLayerStart => 'Adjust start';

  @override
  String get telestratorLayerEnd => 'Adjust end';

  @override
  String get telestratorLayerMove => 'Move layer';

  @override
  String telestratorLayerLimit(int count) {
    return 'At most $count drawing layers per clip';
  }

  @override
  String get telestratorHoldsWarning => 'Pauses add up to more than 20 s';

  @override
  String get telestratorKindSpot => 'Spotlight';

  @override
  String get telestratorKindArrow => 'Arrow';

  @override
  String get telestratorKindZone => 'Zone';

  @override
  String get telestratorKindText => 'Text';

  @override
  String get telestratorKindStroke => 'Stroke';

  @override
  String get telestratorLayerEdit => 'Edit layer';

  @override
  String get telestratorLayerDuplicate => 'Duplicate layer';

  @override
  String get telestratorLayerForward => 'Bring forward';

  @override
  String get telestratorLayerBackward => 'Send backward';

  @override
  String get telestratorLayerEditing => 'editing';

  @override
  String telestratorTimelineTitle(int count) {
    return 'Layers · $count';
  }

  @override
  String get telestratorTimelineEmpty =>
      'No layers. Draw and tap \"Confirm layer\".';

  @override
  String get telestratorTimelineZoomIn => 'Zoom timeline in';

  @override
  String get telestratorTimelineZoomOut => 'Zoom timeline out';

  @override
  String get viewerDrawConfirmLayer => 'Confirm layer';

  @override
  String get clipEditOutsideTitle => 'Layers outside the trim';

  @override
  String get clipEditOutsideOne =>
      'One layer is outside the trim and will not be included in the new clip. It stays in the original clip. Continue?';

  @override
  String clipEditOutsideMany(int count) {
    return '$count layers are outside the trim and will not be included in the new clip. They stay in the original clip. Continue?';
  }

  @override
  String get clipEditCancel => 'Cancel';

  @override
  String get clipEditContinue => 'Continue';

  @override
  String clipEditSaveError(String detail) {
    return 'Could not save the drawings on the device. $detail';
  }

  @override
  String get clipEditRetry => 'Retry';

  @override
  String get navHome => 'Main menu';

  @override
  String get navCamera => 'Camera';

  @override
  String get navViewer => 'Replay';

  @override
  String get navYoutube => 'YouTube';

  @override
  String get navLibrary => 'Library';

  @override
  String get navTeams => 'Teams and players';

  @override
  String get navProfile => 'Profile';

  @override
  String get navSettings => 'Settings';

  @override
  String get navBack => 'Back';

  @override
  String get navOpen => 'Open navigation';

  @override
  String get navTitle => 'Navigation';

  @override
  String get navClub => 'Club management';

  @override
  String get navActiveTeam => 'Active team';

  @override
  String get navNoTeam => 'No team';

  @override
  String get navNoTeamsYet => 'No teams yet';

  @override
  String get homeGreetingNight => 'Good night';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeNoTeams => 'No teams';

  @override
  String get homeSelectTeam => 'Select team';

  @override
  String get homeLastSession => 'Last session';

  @override
  String get homeRecentActivity => 'Recent activity';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeEmptyActivity =>
      'No activity yet. Record or connect a camera to get started.';

  @override
  String get homeYourWork => 'Your work';

  @override
  String get homeSectionLive => 'Live';

  @override
  String get homeSectionAnalysis => 'Analysis and organization';

  @override
  String get homeYoutubeDescription => 'Stream live or open a YouTube video.';

  @override
  String get homeLibraryDescription =>
      'Sessions and clips saved on this device.';

  @override
  String get homeCollections => 'Collections';

  @override
  String get homeCollectionsDescription => 'Group clips into lists to present.';

  @override
  String get homeTeamsDescription => 'Team rosters and player profiles.';

  @override
  String get homeTemplatesDescription => 'Define the tags used to mark plays.';

  @override
  String get homeSessionMatch => 'Match';

  @override
  String get homeSessionTraining => 'Training';

  @override
  String get homeSessionOther => 'Session';

  @override
  String get homePlaylist => 'Playlist';

  @override
  String homeClipCount(int count) {
    return '$count clips';
  }

  @override
  String get viewerEditTitle => 'Clip editor';

  @override
  String get viewerEditNoLocalFile =>
      'This clip has no local file that can be edited.';

  @override
  String get viewerEditTooShort => 'The video is too short to trim.';

  @override
  String viewerEditReadDrawingsError(String detail) {
    return 'Could not read the clip drawings: $detail';
  }

  @override
  String viewerEditOpenError(String detail) {
    return 'Could not open the video: $detail';
  }

  @override
  String get viewerEditOpenFallback => 'Could not open the video.';

  @override
  String get viewerEditPlaybackError => 'Video playback error.';

  @override
  String get viewerEditMinSelection => 'Select at least 0.3 seconds of video.';

  @override
  String get viewerEditMissingClipId =>
      'The original clip identifier was not found.';

  @override
  String get viewerEditMissingSession =>
      'The original session was not found in the library. Reopen the clip from its session.';

  @override
  String get viewerEditDefaultTitle => 'Clip';

  @override
  String get viewerEditTrimmedTitle => 'Trimmed clip';

  @override
  String viewerEditEditedTitle(String title) {
    return '$title (edited)';
  }

  @override
  String get viewerEditExporterNoOutput =>
      'The exporter did not return the generated video.';

  @override
  String get viewerEditOutputEmpty =>
      'The trimmed video does not exist or is empty.';

  @override
  String viewerEditSidecarWarning(String detail) {
    return 'Could not save the speed analysis of the new clip ($detail).';
  }

  @override
  String get viewerEditSavedCopy =>
      'Clip trimmed and saved as a new copy in the library.';

  @override
  String get viewerEditSavedBaked =>
      'The drawings are burned into the video and can no longer be edited in the copy; they remain editable in the original clip.';

  @override
  String viewerEditSaveFailed(String detail) {
    return 'Could not save the edited clip: $detail';
  }

  @override
  String get viewerEditSaving => 'Saving…';

  @override
  String get viewerEditSaveNew => 'Save as new clip';

  @override
  String viewerEditStart(String time) {
    return 'Start $time';
  }

  @override
  String viewerEditEnd(String time) {
    return 'End $time';
  }

  @override
  String get libraryNoTeam => 'No team';

  @override
  String get libraryTeamOptional => 'Team (optional)';

  @override
  String get libraryTeam => 'Team';

  @override
  String get libraryTabSessions => 'Sessions';

  @override
  String get libraryImportConnectFirst =>
      'Connect Google Drive from User / Profile before importing.';

  @override
  String get libraryImportPickerTitle => 'Select a training from Google Drive';

  @override
  String get libraryImportPickFolder =>
      'Select a training folder, not \"My Drive\".';

  @override
  String libraryImportNoVideos(String folder) {
    return 'The folder \"$folder\" contains no MP4 videos.';
  }

  @override
  String get libraryImportTitle => 'Import training';

  @override
  String libraryImportConfirm(int count, String folder) {
    return '$count clips from \"$folder\" will be downloaded to the local library. The original Drive files will not be modified.';
  }

  @override
  String get libraryImportAction => 'Import';

  @override
  String get libraryImportDownloading => 'Downloading training from Drive…';

  @override
  String libraryImportDownloadingClip(int index, int total) {
    return 'Downloading clip $index of $total…';
  }

  @override
  String libraryImportTemplateName(String session) {
    return 'Tags - $session';
  }

  @override
  String libraryImportDone(String name, int count) {
    return 'Training \"$name\" imported with $count clips. You can delete it locally and import it again from Drive whenever you need.';
  }

  @override
  String libraryImportFailed(String error) {
    return 'Could not import from Drive: $error';
  }

  @override
  String get libraryImportTooltip => 'Import training from Google Drive';

  @override
  String get librarySearchSessionHint => 'Search session by name';

  @override
  String get libraryClearSearch => 'Clear search';

  @override
  String get libraryNoSessionMatches =>
      'No sessions match the search and the selected team.';

  @override
  String get libraryEditSession => 'Edit session';

  @override
  String get librarySessionNameLabel => 'Session name';

  @override
  String get libraryTagFolder => 'Tag folder';

  @override
  String get libraryNoFolder => 'No folder';

  @override
  String get libraryFolderHint =>
      'You can also change it in trainings imported from Drive.';

  @override
  String get libraryDialogSave => 'Save';

  @override
  String get librarySessionUpdated => 'Session updated.';

  @override
  String librarySessionUpdateFailed(String error) {
    return 'Could not update the session: $error';
  }

  @override
  String get libraryNoVideosYet => 'This session has no videos yet.';

  @override
  String get libraryUploadFull => 'Upload full training';

  @override
  String get libraryUploadSingle => 'Upload a single joined video';

  @override
  String get librarySaveLocal => 'Save locally';

  @override
  String get libraryConnectingDrive => 'Connecting to Google Drive…';

  @override
  String get libraryConnectFirstUpload =>
      'Connect Google Drive from User / Profile before uploading files.';

  @override
  String get libraryFileNameTitle => 'File name';

  @override
  String get libraryFileNameLabel => 'Name';

  @override
  String get libraryUploadingJoined => 'Uploading joined video…';

  @override
  String libraryUploadingClip(int index, int total) {
    return 'Uploading clip $index of $total…';
  }

  @override
  String libraryIntroRenderFailed(String title) {
    return 'Could not render the video with intro for \"$title\".';
  }

  @override
  String get libraryUploadedSeparate =>
      'Clips uploaded separately to Google Drive.';

  @override
  String get libraryUploadDone => 'Upload to Google Drive completed.';

  @override
  String libraryUploadFailed(String error) {
    return 'Could not upload to Drive: $error';
  }

  @override
  String get libraryEditClip => 'Edit clip';

  @override
  String get libraryClipNameLabel => 'Clip name';

  @override
  String get libraryClipDateTime => 'Date and time';

  @override
  String get libraryClipNotes => 'Notes';

  @override
  String get libraryClipRating => 'Rating';

  @override
  String get libraryClipPlayer => 'Player';

  @override
  String get libraryClipNoPlayer => 'No player';

  @override
  String get libraryClipTagsMulti => 'Tags (you can pick several)';

  @override
  String get libraryClipOtherFolder => 'From another folder';

  @override
  String get libraryClipSessionOnly => 'Session tags only';

  @override
  String get libraryClipShowAll => 'Show all';

  @override
  String get libraryClipUpdated => 'Clip updated.';

  @override
  String get libraryClipChangesUnconfirmed =>
      'The clip changes were not confirmed in the library.';

  @override
  String libraryClipUpdateFailed(String error) {
    return 'Could not update the clip: $error';
  }

  @override
  String get libraryClipNotFound => 'The clip being edited was not found.';

  @override
  String get libraryExportPreparingLocal => 'Preparing local export…';

  @override
  String get libraryGeneratingDriveFile => 'Generating file for Google Drive…';

  @override
  String get libraryUploadingFile => 'Uploading file to Google Drive…';

  @override
  String libraryExportFailed(String error) {
    return 'Could not complete the export: $error';
  }

  @override
  String get libraryExportUploadedDrive => 'Export uploaded to Google Drive.';

  @override
  String get libraryExportSettings => 'Export settings';

  @override
  String get libraryUploadSession => 'Upload session to Google Drive';

  @override
  String get libraryRatingPositive => 'Positive';

  @override
  String get libraryRatingNegative => 'Negative';

  @override
  String get libraryRatingFavorite => 'Favorite';

  @override
  String get libraryStatsTitle => 'Session statistics';

  @override
  String get libraryStatsEmpty => 'There are no clips in this session yet.';

  @override
  String get libraryStatsDeletedPlayer => 'Deleted player';

  @override
  String get libraryStatsByTag => 'By tag';

  @override
  String get libraryStatsByPlayer => 'By player';

  @override
  String libraryStatsUntagged(int count) {
    return '$count untagged';
  }

  @override
  String libraryStatsWithoutPlayer(int count) {
    return '$count without player';
  }

  @override
  String libraryStatsUnrated(int count) {
    return '$count unrated';
  }

  @override
  String get libraryStatsNoRated => 'No rated plays yet.';

  @override
  String get libraryStatsNoData => 'No data yet.';

  @override
  String libraryStatsRatingSummary(int positive, int negative) {
    return '$positive positive · $negative negative';
  }

  @override
  String get libraryTemplatesNew => 'New template';

  @override
  String get libraryTemplatesEmpty => 'There are no templates yet.';

  @override
  String get libraryTemplateSubtitleBuiltIn => 'Built-in template';

  @override
  String get libraryTemplateSubtitlePersonal => 'Personal template';

  @override
  String get libraryTemplateNameRequired => 'Enter a name for the template.';

  @override
  String libraryTemplateSaveFailed(String error) {
    return 'Could not save the changes: $error';
  }

  @override
  String libraryTemplateOpenFailed(String error) {
    return 'Could not open the template: $error';
  }

  @override
  String get libraryTemplateSaving => 'Saving…';

  @override
  String get libraryTemplateAddTag => 'Add tag';

  @override
  String get libraryTemplateNameLabel => 'Template name';

  @override
  String get libraryTemplateNoTags =>
      'This template has no tags yet. Add the first one.';

  @override
  String get libraryTemplateRemoveTag => 'Remove tag';

  @override
  String get libraryTemplateSport => 'Sport';

  @override
  String get libraryTemplateSportGeneric => 'Generic / other';

  @override
  String get libraryTemplateCreate => 'Create';

  @override
  String get viewerEditSidecarUnreadable =>
      'The drawings file of this clip could not be read (damaged or from a newer version). A backup copy will be kept when saving.';

  @override
  String get viewerEditExitSaveFailed =>
      'The latest drawing changes could not be saved on exit.';

  @override
  String viewerEditExitDiscarded(int max) {
    return 'The stroke in progress was not saved: the limit of $max layers was reached.';
  }

  @override
  String get viewerNleBaseTrack => 'Video';

  @override
  String get viewerNleToolbar => 'Editing tools';

  @override
  String get viewerNleTrimHint => 'Trim: drag the start and end handles';

  @override
  String viewerNleDuration(String time) {
    return 'Duration $time';
  }

  @override
  String tagAuthorSemantics(String tag, String author) {
    return '$tag, tagged by $author';
  }

  @override
  String get multitagFlowInviteViewer => 'Viewer';

  @override
  String get multitagFlowInviteTagger => 'Tagger';

  @override
  String get multitagFlowInviteViewerHint =>
      'Watches live and saves clips. Cannot tag with the team.';

  @override
  String get multitagFlowInviteTaggerHint =>
      'A second analyst scans this QR in their Viewer and tags with you; you will see each other\'s tags with the author.';

  @override
  String get multitagFlowInviteTaggerWarn =>
      'The link includes the team key: share it only with your staff.';

  @override
  String get multitagFlowCopyLink => 'Copy link';

  @override
  String get multitagFlowLinkCopied => 'Link copied';

  @override
  String get multitagFlowActivityTitle => 'Recent activity';

  @override
  String get multitagFlowActivityEmpty => 'No team tags yet.';

  @override
  String multitagFlowActivityAdded(String author, String tag) {
    return '$author added $tag';
  }

  @override
  String multitagFlowActivityRemoved(String author, String tag) {
    return '$author removed $tag';
  }

  @override
  String multitagFlowActivityTitleSet(String author, String title) {
    return '$author titled: $title';
  }

  @override
  String get viewerSpeedLayersNote =>
      'Drawings follow the video: in slow motion they last longer.';

  @override
  String get clubTeamCategoryLabel => 'Category (optional)';

  @override
  String get clubTeamCategoryHint => 'E.g. Junior, Senior';

  @override
  String get clubTeamNameLabel => 'Team name';

  @override
  String get viewerTextTool => 'Text';

  @override
  String get viewerTextHint =>
      'Tap the video to add text. Drag to move it; tap it again to edit.';

  @override
  String get viewerTextDialogNew => 'New text';

  @override
  String get viewerTextDialogEdit => 'Edit text';

  @override
  String get viewerTextFieldHint => 'Type the text';

  @override
  String get viewerTextCancel => 'Cancel';

  @override
  String get viewerTextAccept => 'OK';

  @override
  String get viewerTextStylePill => 'Pill';

  @override
  String get viewerTextStyleClean => 'Clean';

  @override
  String get viewerTextSize => 'Size';

  @override
  String get viewerZoomTool => 'Zoom';

  @override
  String get viewerZoomBoard => 'Board';

  @override
  String get viewerZoomAdd => 'Add zoom';

  @override
  String get viewerZoomPreset6m => '6 m area';

  @override
  String get viewerZoomPreset9m => '9 m area';

  @override
  String get viewerZoomPresetGoal => 'Goal';

  @override
  String get viewerZoomHint =>
      'Drag and pinch on the video to frame it. Drawings and texts zoom with the video.';

  @override
  String get viewerZoomEmpty => 'No zooms. Add one at the current moment.';

  @override
  String viewerZoomReadout(String factor, String start, String end) {
    return 'Zoom ×$factor · $start–$end';
  }

  @override
  String get viewerZoomFrame => 'Zoom framing';

  @override
  String get viewerZoomSavedBaked => 'The zoom is applied to the video.';

  @override
  String get clubPublicTab => 'Club library';

  @override
  String get clubPublicPublishAction => 'Publish for colleagues';

  @override
  String get clubPublicPublishConfirm => 'Publish';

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
    return 'Session \"$name\"';
  }

  @override
  String clubPublicSubjectDossier(String name) {
    return 'Collection \"$name\"';
  }

  @override
  String get clubPublicTeamLabel => 'Team';

  @override
  String get clubPublicWholeClub => 'Whole club';

  @override
  String get clubPublicCategoryLabel => 'Category';

  @override
  String get clubPublicCategoryHint => 'Another category (optional)';

  @override
  String get clubPublicCatAttack => 'Attack';

  @override
  String get clubPublicCatDefense => 'Defence';

  @override
  String get clubPublicCatTransition => 'Fast break';

  @override
  String get clubPublicCatGoalkeepers => 'Goalkeepers';

  @override
  String get clubPublicCatSetPieces => 'Set pieces';

  @override
  String get clubPublicCatTraining => 'Training';

  @override
  String get clubPublicPermissionsNote =>
      'Team permissions are interface visibility, not security: anyone with access to the club\'s Drive folder can see everything published.';

  @override
  String get clubPublicNoTeams =>
      'You have no teams assigned. Ask a club administrator to assign you one.';

  @override
  String clubPublicPublishing(int done, int total) {
    return 'Publishing $done of $total…';
  }

  @override
  String clubPublicPublished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips published',
      one: '1 clip published',
    );
    return '$_temp0';
  }

  @override
  String clubPublicPublishPartial(int ok, int failed, String reason) {
    return 'Published $ok; $failed failed. $reason';
  }

  @override
  String get clubPublicNothingToPublish => 'There are no clips to publish.';

  @override
  String get clubPublicEmpty => 'Nothing published yet';

  @override
  String get clubPublicEmptyHint =>
      'Publish clips, sessions or collections from the library and your colleagues will see them here. Pull down to refresh.';

  @override
  String get clubPublicNoMatches => 'No clip matches the filters.';

  @override
  String clubIndexSummary(int videos, int folders) {
    String _temp0 = intl.Intl.pluralLogic(
      videos,
      locale: localeName,
      other: '$videos videos',
      one: '1 video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders folders',
      one: '1 folder',
    );
    return '$_temp0 in $_temp1';
  }

  @override
  String get clubIndexTruncated =>
      'Very large folder: only the first results are shown. Organize the videos in fewer levels to see them all.';

  @override
  String clubIndexEmpty(String folder) {
    return 'No videos found in $folder';
  }

  @override
  String get clubIndexEmptyHint =>
      'Upload videos to that Drive folder (or its subfolders) or publish clips from the library. Pull down to refresh.';

  @override
  String get clubPublicFilterAuthor => 'Author';

  @override
  String get clubPublicFilterTeam => 'Team';

  @override
  String get clubPublicFilterCategory => 'Category';

  @override
  String get clubPublicFilterAll => 'All';

  @override
  String clubPublicFromTeam(String team) {
    return 'Team: $team';
  }

  @override
  String get clubPublicPlay => 'Watch';

  @override
  String get clubPublicDownload => 'Download to my library';

  @override
  String get clubPublicInLibrary => 'In your library';

  @override
  String get clubPublicDownloading => 'Downloading…';

  @override
  String get clubPublicDownloadDone => 'Clip added to your library';

  @override
  String clubPublicSessionName(String team) {
    return 'Club library · $team';
  }

  @override
  String get clubPublicTemplateName => 'Club public library';

  @override
  String get clubPublicUnpublish => 'Remove from club library';

  @override
  String clubPublicUnpublishConfirm(String title) {
    return 'Remove \"$title\" from the club library? Your colleagues will no longer see it.';
  }

  @override
  String get clubPublicUnpublished => 'Removed from the club library';

  @override
  String get clubPublicRetry => 'Retry';

  @override
  String clubPublicRefreshSkipped(int count) {
    return '$count entries of the folder could not be read.';
  }

  @override
  String get clubPublicErrNotLinked =>
      'The club has no public folder linked on this phone.';

  @override
  String get clubPublicErrNotConnected =>
      'Connect Google Drive from Profile to use the club library.';

  @override
  String get clubPublicErrNoPermission =>
      'Your Google account has no permission on the club folder. Ask the administrator to share it with you as an editor.';

  @override
  String get clubPublicErrOffline =>
      'No connection to Google Drive. Check your internet and retry.';

  @override
  String get clubPublicErrNotFound =>
      'The file or folder was not found in Drive. It may have been moved or deleted.';

  @override
  String get clubPublicErrCorrupted =>
      'The download does not match the original. Try again.';

  @override
  String get clubPublicErrNotAllowed =>
      'Only the author or a club administrator can remove this from the club library.';

  @override
  String get clubPublicErrUnknown =>
      'The operation with Google Drive could not be completed.';

  @override
  String get clubPublicFolderTitle => 'Club public library';

  @override
  String get clubPublicFolderNotLinked => 'No folder linked';

  @override
  String clubPublicFolderLinked(String name) {
    return 'Folder: $name';
  }

  @override
  String get clubPublicFolderHowTo =>
      'The administrator picks or creates a Drive folder, shares it with the coaches\' Google accounts (as editors) and gives them the link or code. Each coach pastes it on their phone to link the same folder.';

  @override
  String get clubPublicFolderChoose => 'Choose Drive folder';

  @override
  String get clubPublicFolderPickerTitle => 'Club public folder';

  @override
  String get clubPublicFolderCreate => 'Create new folder';

  @override
  String clubPublicFolderDefaultName(String club) {
    return '$club · Public library';
  }

  @override
  String get clubPublicFolderPaste => 'Link with a link or code';

  @override
  String get clubPublicFolderPasteLabel => 'Folder link or code';

  @override
  String get clubPublicFolderLinkAction => 'Link';

  @override
  String get clubPublicFolderCode => 'Folder code';

  @override
  String get clubPublicFolderCopy => 'Copy code';

  @override
  String get clubPublicFolderCopied => 'Code copied';

  @override
  String get clubPublicFolderUnlink => 'Unlink folder';

  @override
  String get clubPublicFolderUnlinkConfirm =>
      'This phone will stop using the club library. What was published stays in Drive.';

  @override
  String get clubPublicFolderInvalid =>
      'That is not a recognised Drive folder link or code.';

  @override
  String get clubPublicFolderConnectFirst =>
      'Connect Google Drive from Profile before linking the folder.';

  @override
  String clubPublicFolderLinkedSnack(String name) {
    return 'Folder linked: $name';
  }

  @override
  String get clubPublicLinkTooltip => 'Club public library';

  @override
  String get clubPublicPlayerError => 'The video could not be played.';

  @override
  String multitagFixUnsaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips with tags from others not saved to the library',
      one: '1 clip with tags from others not saved to the library',
    );
    return '$_temp0';
  }

  @override
  String get multitagFixRetry => 'Retry';

  @override
  String get l10nFixCameraInviteViewer => 'Invite a viewer';

  @override
  String get l10nFixCameraTechPanel => 'Technical panel';

  @override
  String get l10nFixCameraStatusLive => 'LIVE';

  @override
  String get l10nFixCameraStatusReady => 'READY';

  @override
  String get l10nFixCameraStatusStarting => 'STARTING';

  @override
  String l10nFixCameraCodeChip(String code) {
    return 'Code $code';
  }

  @override
  String get l10nFixCameraPowerSaver => 'Power saving mode';

  @override
  String get l10nFixCameraPowerSaverHint =>
      'Turns the screen off; the camera keeps streaming';

  @override
  String get l10nFixCameraCopyCode => 'Copy code';

  @override
  String get l10nFixCameraCodeCopied => 'Code copied';

  @override
  String get l10nFixDelete => 'Delete';

  @override
  String get l10nFixRename => 'Rename';

  @override
  String get l10nFixRemove => 'Remove';

  @override
  String get l10nFixLoading => 'Loading…';

  @override
  String get l10nFixMoveUp => 'Move up';

  @override
  String get l10nFixMoveDown => 'Move down';

  @override
  String get l10nFixDossierEmptyTitle => 'Create your first playlist';

  @override
  String get l10nFixDossierEmptyBody =>
      'Gather clips from any session, reorder them, add tactical notes and export them as a single video.';

  @override
  String l10nFixDossierSubtitle(int count, String date) {
    return '$count clips · $date';
  }

  @override
  String get l10nFixDossierDelete => 'Delete playlist';

  @override
  String get l10nFixDossierNew => 'New playlist';

  @override
  String get l10nFixDossierNameHint => 'Name (opponent, match day, topic…)';

  @override
  String l10nFixDossierDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get l10nFixDossierDeleteBody =>
      'Clips are not deleted from the library.';

  @override
  String get l10nFixDossierNotFound => 'Playlist not found';

  @override
  String get l10nFixDossierRename => 'Rename playlist';

  @override
  String get l10nFixDossierAddClips => 'Add clips';

  @override
  String get l10nFixDossierIntroTitle => 'Intro per session / opponent';

  @override
  String get l10nFixDossierIntroBody =>
      'Playlist cover and a slide before each session';

  @override
  String get l10nFixDossierAddHint => 'Add clips with the button below.';

  @override
  String get l10nFixDossierClipUnavailable => 'Clip unavailable';

  @override
  String get l10nFixDossierNote => 'Tactical note';

  @override
  String get l10nFixDossierNoteHint => 'Shown for 5 s after the clip';

  @override
  String get l10nFixDossierExporting => 'Exporting…';

  @override
  String get l10nFixDossierExportVideo => 'Export unified video';

  @override
  String get l10nFixDossierNoGalleryPermission =>
      'No permission to save to the gallery.';

  @override
  String get l10nFixDossierClipsGone =>
      'The playlist clips are no longer in the library.';

  @override
  String get l10nFixDossierCreating => 'Creating the playlist video…';

  @override
  String get l10nFixDossierExported => 'Playlist exported.';

  @override
  String get l10nFixDossierExportFailed => 'Could not export the playlist.';

  @override
  String get l10nFixEdit => 'Edit';

  @override
  String get l10nFixOptions => 'Options';

  @override
  String get l10nFixTeamsNameExists => 'A team with that name already exists.';

  @override
  String get l10nFixTeamsNew => 'New team';

  @override
  String get l10nFixTeamsEdit => 'Edit team';

  @override
  String get l10nFixTeamsDelete => 'Delete team';

  @override
  String l10nFixTeamsDeleteConfirm(String name, int players, int exercises) {
    return 'Delete \"$name\", its $players players and its $exercises exercises?';
  }

  @override
  String get l10nFixTeamsCreate => 'Create team';

  @override
  String get l10nFixTeamsOptions => 'Team options';

  @override
  String get l10nFixTeamsCreateToStart => 'Create a team to get started';

  @override
  String get l10nFixTeamsLocalOnly =>
      'Stored locally on this tablet · No Internet needed';

  @override
  String get l10nFixTeamsIntroSaved =>
      'Intro saved. It will be applied automatically on export.';

  @override
  String l10nFixTeamsIntroNone(String target) {
    return 'No intro is configured for $target.';
  }

  @override
  String get l10nFixTeamsIntroRemove => 'Remove intro';

  @override
  String l10nFixTeamsIntroRemoveConfirm(String target) {
    return 'Remove the intro assigned to $target? The next available level (team or general) will apply.';
  }

  @override
  String get l10nFixTeamsIntroRemoved =>
      'Intro removed. The next level in the hierarchy will apply.';

  @override
  String get l10nFixTeamsIntroConfigure => 'Configure intro';

  @override
  String get l10nFixTeamsIntroRemoveAssigned => 'Remove assigned intro';

  @override
  String l10nFixTeamsIntroOfTeam(String name) {
    return 'Team intro · $name';
  }

  @override
  String l10nFixTeamsIntroOfPlayer(String name) {
    return 'Player intro · $name';
  }

  @override
  String l10nFixTeamsTheTeam(String name) {
    return 'team $name';
  }

  @override
  String l10nFixTeamsThePlayer(String name) {
    return 'player $name';
  }

  @override
  String get l10nFixTeamsExerciseCategories => 'Exercise categories';

  @override
  String get l10nFixTeamsPlayerCategories => 'Player categories';

  @override
  String get l10nFixTeamsNoCategories => 'There are no categories yet.';

  @override
  String get l10nFixTeamsRenameCategory => 'Rename category';

  @override
  String get l10nFixTeamsCategoryExists =>
      'A category with that name already exists.';

  @override
  String get l10nFixTeamsDeleteCategory => 'Delete category';

  @override
  String l10nFixTeamsDeleteCategoryBody(String name) {
    return 'Items in \"$name\" will be kept as \"No category\".';
  }

  @override
  String get l10nFixTeamsNewExerciseCategory => 'New exercise category';

  @override
  String get l10nFixTeamsNewPlayerCategory => 'New player category';

  @override
  String get l10nFixTeamsCategoryName => 'Category name';

  @override
  String get l10nFixTeamsAddCategory => 'Add category';

  @override
  String get l10nFixTeamsCategories => 'Categories';

  @override
  String get l10nFixTeamsCategory => 'Category';

  @override
  String get l10nFixTeamsNoCategory => 'No category';

  @override
  String get l10nFixTeamsAddPlayer => 'Add player';

  @override
  String get l10nFixTeamsEditPlayer => 'Edit player';

  @override
  String get l10nFixTeamsPlayerName => 'Player name';

  @override
  String get l10nFixTeamsEnterName => 'Enter a name';

  @override
  String get l10nFixTeamsPlayerExists =>
      'A player with that name already exists';

  @override
  String get l10nFixTeamsJerseyLabel => 'Jersey number (0–99)';

  @override
  String get l10nFixTeamsJerseyRange =>
      'Enter a jersey number between 0 and 99';

  @override
  String get l10nFixTeamsJerseyTaken => 'That jersey number is already taken';

  @override
  String l10nFixTeamsJersey(int number) {
    return 'Jersey $number';
  }

  @override
  String get l10nFixTeamsDeletePlayer => 'Delete player';

  @override
  String l10nFixTeamsDeletePlayerConfirm(String name) {
    return 'Delete $name?';
  }

  @override
  String get l10nFixTeamsAddExercise => 'Add exercise';

  @override
  String get l10nFixTeamsEditExercise => 'Edit exercise';

  @override
  String get l10nFixTeamsExerciseName => 'Exercise name';

  @override
  String get l10nFixTeamsExerciseExists =>
      'An exercise with that name already exists';

  @override
  String get l10nFixTeamsDeleteExercise => 'Delete exercise';

  @override
  String l10nFixTeamsDeleteExerciseConfirm(String name) {
    return 'Remove \"$name\" from the catalogue?';
  }

  @override
  String get l10nFixTeamsTabPlayers => 'Players';

  @override
  String get l10nFixTeamsTabExercises => 'Exercises';

  @override
  String get l10nFixTeamsPlayer => 'Player';

  @override
  String get l10nFixTeamsExercise => 'Exercise';

  @override
  String l10nFixTeamsPlayersSummary(int total, int categorized) {
    return '$total players · $categorized categorised';
  }

  @override
  String get l10nFixTeamsPlayersEmpty =>
      'Add players and organise them by category.';

  @override
  String l10nFixTeamsPlayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players',
      one: '1 player',
    );
    return '$_temp0';
  }

  @override
  String get l10nFixTeamsNoPlayersInCategory => 'No players in this category';

  @override
  String get l10nFixTeamsExercisesNoTeam =>
      'Create a team to set up its exercise catalogue.';

  @override
  String l10nFixTeamsExercisesSummary(int count) {
    return '$count exercises in the catalogue';
  }

  @override
  String get l10nFixTeamsExercisesEmpty =>
      'The catalogue is empty. Add the first exercise.';

  @override
  String l10nFixTeamsExerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
    );
    return '$_temp0';
  }

  @override
  String get l10nFixTeamsNoExercisesInCategory =>
      'No exercises in this category';

  @override
  String get l10nFixYes => 'yes';

  @override
  String get l10nFixProfileTitle => 'Profile';

  @override
  String l10nFixProfileDriveNotConfigured(String error) {
    return 'Google Drive is not configured yet: $error';
  }

  @override
  String l10nFixProfilePhotoFailed(String error) {
    return 'Could not load the photo: $error';
  }

  @override
  String l10nFixProfileDriveConnectedAs(String email) {
    return 'Google Drive connected as $email.';
  }

  @override
  String l10nFixProfileDriveConnectFailed(String error) {
    return 'Could not connect to Google Drive: $error';
  }

  @override
  String get l10nFixProfileDriveDisconnected => 'Google Drive disconnected.';

  @override
  String l10nFixProfileDisconnectFailed(String error) {
    return 'Could not disconnect: $error';
  }

  @override
  String get l10nFixProfileDefaultFolder => 'Default target folder';

  @override
  String l10nFixProfileDriveOpenFailed(String error) {
    return 'Could not open Drive: $error';
  }

  @override
  String get l10nFixProfileIdentityTitle => 'Coach identity';

  @override
  String get l10nFixProfileFullName => 'Full name';

  @override
  String get l10nFixProfileStaffRole => 'Role on the coaching staff';

  @override
  String get l10nFixProfileChoosePhoto => 'Choose photo from gallery';

  @override
  String get l10nFixProfileUseInitials => 'Use initials';

  @override
  String l10nFixProfileCodeCopied(String code) {
    return 'Code $code copied.';
  }

  @override
  String get l10nFixProfileChangePhoto => 'Change profile photo';

  @override
  String get l10nFixProfileNoName => 'No name';

  @override
  String get l10nFixProfileCompleteIdentity => 'Complete your coach identity';

  @override
  String get l10nFixProfileIdentity => 'Identity';

  @override
  String get l10nFixProfileIdentityFooter =>
      'Your name and role are used as the default author of the sessions and tags you create.';

  @override
  String get l10nFixProfileUndefined => 'Not set';

  @override
  String get l10nFixProfileRole => 'Role';

  @override
  String get l10nFixProfileAnalystId => 'Analyst ID';

  @override
  String get l10nFixProfileShareCode => 'Share code';

  @override
  String get l10nFixProfileActivity => 'Activity';

  @override
  String get l10nFixProfileActivityFailed => 'Could not read the activity.';

  @override
  String get l10nFixProfileSessions => 'Sessions';

  @override
  String get l10nFixProfileClips => 'Clips';

  @override
  String get l10nFixProfilePlaylists => 'Playlists';

  @override
  String get l10nFixProfileAccountSync => 'Account and sync';

  @override
  String get l10nFixProfileDriveFooter =>
      'The Drive connection lets you upload videos and training sessions to the folder you choose.';

  @override
  String get l10nFixProfileDriveConnected => 'Google Drive connected';

  @override
  String get l10nFixProfileConnectToSync => 'Connect your account to sync';

  @override
  String get l10nFixProfilePermissions => 'Permissions';

  @override
  String get l10nFixProfileDriveGranted => 'Drive access granted';

  @override
  String get l10nFixProfileTargetFolder => 'Target folder';

  @override
  String get l10nFixProfileDisconnect => 'Disconnect';

  @override
  String get l10nFixProfileConnectGoogle => 'Connect with Google';

  @override
  String get l10nFixProfileDiagTitle => 'Google connection diagnostics';

  @override
  String l10nFixProfileDiagUnavailable(String value) {
    return 'Signing data is not available on this platform.\nGOOGLE_SERVER_CLIENT_ID included in this build: $value';
  }

  @override
  String get l10nFixProfileDiagHelp =>
      'If another person cannot connect, ask them to open this screen on THEIR phone and register THAT SHA-1 fingerprint in the Google Cloud \"Android\" OAuth client (with the indicated package).';

  @override
  String get l10nFixProfileDiagCopied => 'Diagnostics copied.';

  @override
  String get l10nFixProfileDiagCopy => 'Copy diagnostics';

  @override
  String get l10nFixConnectBackToMenu => 'Back to menu';

  @override
  String get l10nFixConnectScanHint => 'Point at the camera\'s QR';

  @override
  String get l10nFixConnectScanOrType =>
      'Scan the camera\'s QR or type its address.';

  @override
  String get l10nFixPermGranted => 'Granted';

  @override
  String get l10nFixPermLimited => 'Partial';

  @override
  String get l10nFixPermDenied => 'Denied';

  @override
  String get l10nFixPermPermanent => 'Permanent';

  @override
  String get l10nFixPermNotNeeded => 'Not needed';

  @override
  String get l10nFixPermUnknown => 'Not checked';

  @override
  String get l10nFixPermCameraTitle => 'Camera';

  @override
  String get l10nFixPermCameraWhy =>
      'Scan the QR code and record as the replay camera.';

  @override
  String get l10nFixPermCameraPath => 'Permissions › Camera';

  @override
  String get l10nFixPermMicTitle => 'Microphone';

  @override
  String get l10nFixPermMicWhy =>
      'Sound in the full recording and the live video.';

  @override
  String get l10nFixPermMicPath => 'Permissions › Microphone';

  @override
  String get l10nFixPermGalleryTitle => 'Storage / Gallery';

  @override
  String get l10nFixPermGalleryWhy =>
      'Save exported clips and pick intro videos or brand images.';

  @override
  String get l10nFixPermGalleryPathIos => 'Photos';

  @override
  String get l10nFixPermGalleryPath =>
      'Permissions › Photos and videos (or Storage)';

  @override
  String get l10nFixPermNotifTitle => 'Notifications / Background';

  @override
  String get l10nFixPermNotifWhy =>
      'Keep the camera connection alive with the screen off (persistent notice).';

  @override
  String get l10nFixPermNotifPath => 'Notifications';

  @override
  String get l10nFixPermLanTitle => 'Local network';

  @override
  String get l10nFixPermLanWhy =>
      'Find and connect to the replay camera on your Wi-Fi or hotspot.';

  @override
  String get l10nFixPermLanPath => 'Local network';

  @override
  String get l10nFixPermNoExtraNeeded =>
      'No additional permission is needed on this device for this feature.';

  @override
  String get l10nFixPermPanelTitle => 'System permissions';

  @override
  String get l10nFixPermPanelSubtitle =>
      'Tap a permission to request it again. If the system no longer allows it, we take you to the app settings.';

  @override
  String get l10nFixPermOpenAppSettings => 'Open app settings';

  @override
  String get l10nFixPermChecking => 'Checking permissions…';

  @override
  String get l10nFixPermAllReady => 'All set: the app has what it needs.';

  @override
  String l10nFixPermSomeReady(int done, int total) {
    return '$done of $total ready. Review the missing ones so you don\'t lose features during a match.';
  }

  @override
  String get l10nFixPermAsk => 'Ask';

  @override
  String get l10nFixPermSettings => 'Settings';

  @override
  String get l10nFixPermStep1 =>
      'Tap \"Open settings\" to go to the VincereHandball page.';

  @override
  String l10nFixPermStep2(String path) {
    return 'Go to \"$path\".';
  }

  @override
  String get l10nFixPermStep3Blocked =>
      'Change it to \"Allow\" and return to the app.';

  @override
  String get l10nFixPermStep3Free =>
      'Adjust the permission as you prefer and return to the app.';

  @override
  String get l10nFixPermBlockedBody =>
      'The system will no longer show the prompt for this permission, so it must be enabled manually.';

  @override
  String l10nFixPermCurrentState(String state) {
    return 'Current state: $state. Changes are made from the system settings.';
  }

  @override
  String get l10nFixPermOpenSettings => 'Open settings';

  @override
  String get l10nFixNone => 'None';

  @override
  String get l10nFixQuickTagTitle => 'Quick tagging';

  @override
  String l10nFixQuickTagTitleHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quick tagging · +$count hidden',
      one: 'Quick tagging · +1 hidden',
    );
    return '$_temp0';
  }

  @override
  String get l10nFixQuickTagVisiblePads => 'Visible button pads';

  @override
  String get l10nFixQuickTagConfigure => 'Configure button pad';

  @override
  String get l10nFixQuickTagNoButtons =>
      'No buttons. Tap the settings icon to add some.';

  @override
  String l10nFixQuickTagRatingSemantics(String rating) {
    return 'Rating: $rating';
  }

  @override
  String l10nFixQuickTagTeamTooltip(String name) {
    return 'Team: $name';
  }

  @override
  String l10nFixQuickTagPlayerSemantics(int number, String name) {
    return 'Player $number $name';
  }

  @override
  String get l10nFixQuickTagPinned => 'Player pinned: kept between clips';

  @override
  String get l10nFixQuickTagPin => 'Pin player between clips';

  @override
  String l10nFixQuickTagVisibleHint(int limit) {
    return 'This view shows up to $limit at a time (2 in Standard, 3 in Compact, 4 in Tagging only). The others stay enabled for larger views.';
  }

  @override
  String l10nFixQuickTagButtonCount(int count) {
    return '$count buttons';
  }

  @override
  String get l10nFixQuickTagHiddenInView => 'hidden in this view';

  @override
  String get l10nFixQuickTagMinOne =>
      'At least one button pad must stay active.';

  @override
  String l10nFixQuickTagMaxActive(int max) {
    return 'Maximum of $max active button pads.';
  }

  @override
  String get l10nFixQuickTagEditorTitle => 'Quick tagging button pads';

  @override
  String get l10nFixQuickTagEditorHint =>
      'Each button saves a clip with its duration and applies its tag.';

  @override
  String get l10nFixQuickTagAddButton => 'Add button';

  @override
  String get l10nFixQuickTagRating => 'Quick rating';

  @override
  String get l10nFixQuickTagRatingHint =>
      'Positive, Negative or Favorite for the next play';

  @override
  String get l10nFixQuickTagPlayers => 'Player row';

  @override
  String get l10nFixQuickTagPlayersHint =>
      'Pick a jersey number, then the action: the clip gets player and tag';

  @override
  String get l10nFixQuickTagKeyboard => 'Keyboard shortcuts';

  @override
  String get l10nFixQuickTagKeyboardHint =>
      'Physical keys on tablet or computer';

  @override
  String get l10nFixQuickTagDefaultKeyLabel => 'Regular \"Save\" key';

  @override
  String get l10nFixQuickTagKey => 'Key';

  @override
  String get l10nFixQuickTagSpace => 'Space';

  @override
  String get l10nFixQuickTagPadColor => 'Button pad colour';

  @override
  String l10nFixQuickTagDuration(int seconds) {
    return 'Duration: $seconds s';
  }

  @override
  String get l10nFixQuickTagTag => 'Tag';

  @override
  String get l10nFixQuickTagNoTag => 'No tag';

  @override
  String get l10nFixQuickTagTemplates => 'Templates by category';

  @override
  String get l10nFixQuickTagTemplatesHint =>
      'Tap a template to load it into \"My pad\" and edit it; save it with the same name to update it. To see several at once use the console\'s visible pads icon.';

  @override
  String get l10nFixQuickTagSaveAsTemplate => 'Save pad as template';

  @override
  String get l10nFixQuickTagSaveTemplate => 'Save template';

  @override
  String get l10nFixYtLiveTitle => 'YouTube live';

  @override
  String get l10nFixYtFinishedTitle => 'Finished YouTube video';

  @override
  String get l10nFixYtFinishedDefaultTitle => 'YouTube video';

  @override
  String get l10nFixYtSectionLiveDesc =>
      'Connect to a live stream and save plays while it is broadcast.';

  @override
  String get l10nFixYtSectionFinishedDesc =>
      'Enter a video URL, review it at different speeds and create tagged cuts.';

  @override
  String get l10nFixYtLiveInterrupted => 'The live stream was interrupted.';

  @override
  String get l10nFixYtInvalidLink => 'Paste a valid YouTube link.';

  @override
  String get l10nFixYtConnectFailed => 'Could not connect to the live stream.';

  @override
  String l10nFixYtClipSaved(String label) {
    return '$label saved to the library.';
  }

  @override
  String l10nFixYtClipSaveFailed(String error) {
    return 'Could not save the clip: $error';
  }

  @override
  String get l10nFixYtStopManualFirst => 'Stop the manual clip before leaving.';

  @override
  String get l10nFixYtWaitClipSaving =>
      'Wait until the clip has finished saving.';

  @override
  String get l10nFixYtEditTemplateTags => 'Edit template tags';

  @override
  String get l10nFixYtChangeSessionOrTemplate => 'Change session or template';

  @override
  String get l10nFixYtChangeSession => 'Change session';

  @override
  String l10nFixYtSecondsLabel(int seconds) {
    return '$seconds seconds';
  }

  @override
  String get l10nFixYtManualClip => 'Manual clip';

  @override
  String get l10nFixYtConnectIntro =>
      'Connect an AutomaticTV live stream to analyse and cut plays from VincereHandball.';

  @override
  String get l10nFixYtVideoSource => 'Video source';

  @override
  String get l10nFixYtLinkLabel => 'YouTube link';

  @override
  String get l10nFixYtCropZone => 'Image area you want to capture';

  @override
  String get l10nFixYtCropFull => 'Full image';

  @override
  String get l10nFixYtCropTopLeft => 'Left court (top left)';

  @override
  String get l10nFixYtCropTopRight => 'Right court (top right)';

  @override
  String get l10nFixYtCropBottom => 'Panoramic (bottom)';

  @override
  String get l10nFixYtCropHint =>
      'The chosen crop applies to the preview and to the video saved to the library.';

  @override
  String get l10nFixYtConnecting => 'Connecting to YouTube…';

  @override
  String get l10nFixYtConnectLive => 'Connect to live stream';

  @override
  String get l10nFixYtRecentLives => 'Recent live streams';

  @override
  String get l10nFixYtClearHistory => 'Clear history';

  @override
  String get l10nFixYtLiveNote =>
      'The tablet gets the video directly from YouTube. It does not need the AutomaticTV IP or an extra computer. Saved clips contain video without an audio track.';

  @override
  String get l10nFixYtInvalidUrl => 'Enter a valid YouTube URL.';

  @override
  String get l10nFixYtDownloadFailed => 'Could not download the video.';

  @override
  String get l10nFixYtMinSelection =>
      'Select a segment of at least 0.3 seconds.';

  @override
  String get l10nFixYtCutSaved => 'Cut saved to a new library session.';

  @override
  String l10nFixYtCutSaveFailed(String error) {
    return 'Could not save the cut: $error';
  }

  @override
  String get l10nFixYtWaitCutSaving =>
      'Wait until the cut has finished saving.';

  @override
  String get l10nFixYtPasteUrl =>
      'Paste the URL of a YouTube video that has already ended.';

  @override
  String get l10nFixYtVideoUrl => 'Video URL';

  @override
  String get l10nFixYtRecentVideos => 'Recent videos';

  @override
  String l10nFixYtDownloadProgress(String percent) {
    return 'Download $percent%';
  }

  @override
  String l10nFixYtDownloadEta(int seconds) {
    return ' · about ${seconds}s left';
  }

  @override
  String get l10nFixYtDownloading => 'Downloading video…';

  @override
  String get l10nFixYtLoadVideo => 'Load video';

  @override
  String get l10nFixYtDownloadNote =>
      'The video is downloaded temporarily to the device. Only the cuts you save are added to the library.';

  @override
  String l10nFixYtSession(String name) {
    return 'Session: $name';
  }

  @override
  String get l10nFixYtBack10 => 'Back 10 seconds';

  @override
  String get l10nFixYtForward10 => 'Forward 10 seconds';

  @override
  String get l10nFixYtSelectCut => 'Select the cut';

  @override
  String l10nFixYtStartAt(String time) {
    return 'Start $time';
  }

  @override
  String l10nFixYtEndAt(String time) {
    return 'End $time';
  }

  @override
  String get l10nFixYtMarkStart => 'Mark start here';

  @override
  String get l10nFixYtMarkEnd => 'Mark end here';

  @override
  String get l10nFixYtNoTeam => 'No team';

  @override
  String get l10nFixYtTagTemplate => 'Tag template';

  @override
  String get l10nFixYtSelectPreset => 'Select preset';

  @override
  String get l10nFixYtSavingCut => 'Saving cut…';

  @override
  String get l10nFixYtSaveCut => 'Save cut to the library';

  @override
  String get l10nFixYtLoadAnother => 'Load another video';

  @override
  String get viewerLayoutSave => 'Save';

  @override
  String get clubCloudBuffering => 'Loading video…';

  @override
  String get clubCloudReconnecting => 'Renewing the Google session…';

  @override
  String get clubCloudPlayerOffline =>
      'No connection. You need internet to watch this clip; save it to your library to watch it offline.';

  @override
  String get clubCloudSaveToLibrary => 'Save to my library';

  @override
  String clubCloudThumbnailOf(String title) {
    return 'Thumbnail of $title';
  }

  @override
  String get toolbarMore => 'More actions';

  @override
  String get toolbarClearSelection => 'Clear selection';

  @override
  String get toolbarExportData => 'Export data';

  @override
  String get toolbarSearchCollections => 'Search collections';

  @override
  String get clubTreeRoot => 'Club';

  @override
  String get clubTreeBack => 'Back';

  @override
  String get clubTreeLoose => 'Loose clips';

  @override
  String get clubTreeKindSession => 'Session';

  @override
  String get clubTreeKindCollection => 'Collection';

  @override
  String clubTreeLatest(String date) {
    return 'Latest: $date';
  }

  @override
  String clubTreeBy(String names) {
    return 'By $names';
  }

  @override
  String get clubTreeCloudOnly => 'Cloud only';

  @override
  String clubTreeSavedCount(int saved, int total) {
    return '$saved of $total saved';
  }

  @override
  String get clubTreeAllSaved => 'All saved';

  @override
  String get clubTreeSaveGroup => 'Save all to my library';

  @override
  String clubTreeSaveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save $count clips to your library?',
      one: 'Save 1 clip to your library?',
    );
    return '$_temp0';
  }

  @override
  String clubTreeSaveMessage(String size) {
    return 'Download size: $size. The clips are stored on this phone and you can watch them without a connection afterwards. Nothing is downloaded until you confirm.';
  }

  @override
  String get clubTreeSizeUnknown => 'unknown';

  @override
  String clubTreeSizeAtLeast(String size) {
    return 'at least $size';
  }

  @override
  String get clubTreeSaveConfirm => 'Save';

  @override
  String clubTreeSaving(int done, int total) {
    return 'Saving $done of $total…';
  }

  @override
  String get clubTreeStop => 'Stop';

  @override
  String clubTreeSaveDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips saved to your library',
      one: '1 clip saved to your library',
    );
    return '$_temp0';
  }

  @override
  String clubTreeSavePartial(int ok, int failed, String reason) {
    return 'Saved $ok; $failed failed. $reason';
  }

  @override
  String clubTreeSaveStopped(int ok) {
    return 'Stopped after saving $ok.';
  }

  @override
  String get clubTreeNothingToSave =>
      'Everything here is already in your library.';

  @override
  String get clubTreeOfflinePlay =>
      'No connection. This clip is only in the cloud: save it while online to watch it offline.';

  @override
  String get clubTreeOfflineCached => 'Showing what was last synced.';

  @override
  String clubTreeLastSync(String when) {
    return 'Last sync: $when';
  }

  @override
  String get clubTreeAgoNow => 'just now';

  @override
  String clubTreeAgoMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count min ago',
      one: '1 min ago',
    );
    return '$_temp0';
  }

  @override
  String clubTreeAgoHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String clubTreeAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get clubTreeSearch => 'Search club library';

  @override
  String get clubTreeResults => 'Results';

  @override
  String get clubTreeClearFilters => 'Clear filters';

  @override
  String get clubTreeLoadError => 'Could not load the club library';

  @override
  String get viewerAuditExporting =>
      'Exporting the clip… this can take a few minutes.';

  @override
  String get viewerAuditExportTimeout =>
      'The export took too long and was abandoned. Try a shorter trim or fewer effects.';

  @override
  String get viewerAuditLeaveTitle => 'Leave while exporting?';

  @override
  String get viewerAuditLeaveBody =>
      'The export cannot be cancelled: it will keep running in the background, but its result will be discarded and no clip will be saved.';

  @override
  String get viewerAuditLeaveStay => 'Keep waiting';

  @override
  String get viewerAuditLeaveExit => 'Leave and discard';

  @override
  String get viewerAuditNoSource =>
      'This clip has no local file that can be edited.';

  @override
  String get viewerExportPlayerReleased => 'Preview paused while exporting';

  @override
  String viewerExportRestoreFailed(String detail) {
    return 'Could not reopen the preview: $detail';
  }

  @override
  String get viewerExportRetry => 'Retry';

  @override
  String clubLayoutNoTeamAccess(String team) {
    return 'No access to $team. Ask the club administrator to share its Drive folder with you.';
  }

  @override
  String get clubLayoutNoTeamAccessGeneric => 'No access to this team';

  @override
  String get clubLayoutPrepare => 'Prepare structure';

  @override
  String clubLayoutPrepareDone(int count) {
    return 'Folders ready for $count teams';
  }

  @override
  String get clubScopeMine => 'My teams';

  @override
  String get clubScopeClub => 'Club';

  @override
  String get clubScopeResources => 'Resources';

  @override
  String get clubScopeCollections => 'Collections';

  @override
  String get clubScopeAllTeams => 'All teams';

  @override
  String get clubScopeTeamFilter => 'Team';

  @override
  String get clubScopeEmptyMine => 'Nothing shared for your teams yet';

  @override
  String get clubScopeEmptyClub => 'Nothing shared with the whole club yet';

  @override
  String get clubScopeEmptyResources => 'No general resources yet';

  @override
  String clubScopeEmptyTeam(String team) {
    return 'Nothing shared for $team yet';
  }

  @override
  String get clubScopeEmptyHint =>
      'Share a clip, a session or a collection and it will show up here.';

  @override
  String get clubScopeResourcesHelp =>
      'Add PDFs, Google Docs and images by placing them in the Recursos_y_Metodologia folder in Drive; the app only uploads videos.';

  @override
  String clubScopeItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get clubKindAll => 'All';

  @override
  String get clubKindVideo => 'Video';

  @override
  String get clubKindDocument => 'Document';

  @override
  String get clubKindImage => 'Image';

  @override
  String get clubDocsTitle => 'Documents';

  @override
  String get clubDocsLink => 'Link document';

  @override
  String get clubDocsUnlink => 'Unlink';

  @override
  String get clubDocsPickTitle => 'Choose a document';

  @override
  String get clubDocsSearch => 'Search documents';

  @override
  String get clubDocsNoMatches => 'No matching documents';

  @override
  String get clubDocsNone => 'No linked documents';

  @override
  String get clubDocsNoneAvailable =>
      'No documents left to link. Place the PDF or document in the club Drive folder and refresh the library.';

  @override
  String get clubDocsOpen => 'Open in Drive';

  @override
  String get clubDocsOpenFailed => 'Could not open the document';

  @override
  String get clubDocsLinked => 'Linked videos and sessions';

  @override
  String get clubDocsLinkedNone => 'No linked videos or sessions';

  @override
  String get clubDocsUnavailable => 'Not available on this device';

  @override
  String get clubDocsSessionNotPublished =>
      'Publish the session to link documents your club can see';

  @override
  String get clubDocsSession => 'Session';

  @override
  String get clubShareTitle => 'Share with';

  @override
  String clubShareMyTeam(String team) {
    return 'My team: $team';
  }

  @override
  String get clubShareOtherTeam => 'Another of my teams';

  @override
  String get clubShareWholeClub => 'Whole club';

  @override
  String get clubShareResources => 'General resources';

  @override
  String get clubShareCategory => 'Category (optional)';

  @override
  String get clubShareNoCategory => 'No category';

  @override
  String get clubShareVideosOnly =>
      'Only videos are shared. Real permissions depend on how each folder is shared in Drive.';

  @override
  String get clubImportCopyAction => 'Import a copy to edit';

  @override
  String get clubImportCopyProgress => 'Importing an editable copy…';

  @override
  String get clubImportCopyDone =>
      'Editable copy added to your library. The original is untouched.';

  @override
  String get clubImportCopyOpen => 'Open';

  @override
  String clubImportCopySession(String team) {
    return 'Editable copies · $team';
  }

  @override
  String clubImportCopyFailed(String reason) {
    return 'Could not import the copy. $reason';
  }

  @override
  String clubLayoutPreparing(int done, int total) {
    return 'Preparing folders: $done of $total';
  }

  @override
  String clubLayoutPreparePartial(int ok, String teams, String reason) {
    return '$ok teams ready; failed: $teams. $reason';
  }

  @override
  String clubLayoutNoAccessWarning(String teams) {
    return 'No access to: $teams. Ask the administrator to share those Drive folders.';
  }

  @override
  String get clubLayoutPermissionsNote =>
      'App permissions only shape the interface. To isolate teams, share each Drive folder only with the people who should see it.';

  @override
  String get webShellPendingTitle => 'Not available on the web yet';

  @override
  String get webShellLibraryPending =>
      'The library and collections are coming to the browser soon. For now, use them in the mobile app.';

  @override
  String get webShellYoutubePending =>
      'Marking YouTube videos in the browser is coming soon.';

  @override
  String get webShellYoutubeDescription => 'Mark moments of YouTube videos.';

  @override
  String get webShellCloudPending =>
      'Google sign-in is coming to the web soon.';

  @override
  String get webShellBackHome => 'Back to home';

  @override
  String get webConnectNav => 'Connect';

  @override
  String get webConnectTitle => 'Connect to a camera or session';

  @override
  String get webConnectDescription =>
      'Connect over the internet with the camera\'s code or link.';

  @override
  String get webConnectIntro =>
      'The browser connects over the internet. Turn on remote access on the camera, then enter its code.';

  @override
  String get webConnectCodeSubmit => 'Connect';

  @override
  String get webConnectOrLink => 'Or paste its link';

  @override
  String get webConnectLinkLabel => 'Camera link';

  @override
  String get webConnectLinkHint => 'Paste the link of the camera\'s QR code';

  @override
  String get webConnectLinkSubmit => 'Open link';

  @override
  String get webConnectLinkInvalid => 'That text is not a camera link.';

  @override
  String get webConnectLinkNoRemote =>
      'That link has no remote access. Turn it on in the camera and copy the link again.';

  @override
  String get webConnectNoRelay =>
      'This web version has no relay server configured, so the code alone cannot connect. Paste the camera\'s full link (with remote access on).';

  @override
  String get cloudAccountNotConfigured =>
      'This build does not include Google sign-in.';

  @override
  String get cloudAccountDriveAppFiles =>
      'Access to the files VincereHandball creates';

  @override
  String get cloudAccountDriveFull => 'Full Drive access (club and import)';

  @override
  String get cloudAccountNeedsPermission => 'Google Drive is not allowed yet';

  @override
  String get cloudAccountNeedsPermissionDetail =>
      'The app will only see the files it creates.';

  @override
  String get cloudAccountPaused => 'Sync paused';

  @override
  String get cloudAccountPausedDetail =>
      'Google needs you to confirm the permission again.';

  @override
  String get cloudAuthAllowDrive => 'Allow Drive';

  @override
  String get cloudAuthResume => 'Resume sync';

  @override
  String get cloudAuthAllowFullDrive => 'Allow full Drive access';

  @override
  String get cloudAuthFullDriveExplain =>
      'Browsing your folders needs full Drive access.';

  @override
  String get cloudAuthSignOut => 'Sign out';

  @override
  String get cloudAuthSignedOutDone => 'Signed out of Google.';

  @override
  String get cloudErrCanceled =>
      'You closed the Google window before finishing.';

  @override
  String get cloudErrPopupBlocked =>
      'The browser blocked the Google window. Allow pop-ups for this page and try again.';

  @override
  String get cloudErrAccessDenied =>
      'Google denied access. Check that your account is allowed to test the app.';

  @override
  String cloudErrAccountMismatch(String email) {
    return 'You picked $email. To switch accounts, sign out first.';
  }

  @override
  String get cloudErrUnavailable =>
      'Google could not be loaded. Check your internet connection.';

  @override
  String get cloudErrNotConfigured =>
      'Google sign-in is not configured in this build.';

  @override
  String cloudErrFailed(String detail) {
    return 'Google could not complete this. $detail';
  }

  @override
  String get webYtLinkLabel => 'YouTube link';

  @override
  String get webYtLoad => 'Open';

  @override
  String get webYtInvalidLink => 'That is not a YouTube video link.';

  @override
  String get webYtIntroTitle => 'Mark moments of a video';

  @override
  String get webYtIntroBody =>
      'Paste the link of a match or training session. Only the marks are saved: the video is not downloaded or cut.';

  @override
  String get webYtBefore => 'Before';

  @override
  String get webYtAfter => 'After';

  @override
  String webYtSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get webYtTagSet => 'Tag folder';

  @override
  String get webYtMark => 'Mark';

  @override
  String get webYtMarksTitle => 'Marks';

  @override
  String get webYtNoMarks => 'No marks on this video yet.';

  @override
  String get webYtDelete => 'Delete mark';

  @override
  String get webYtDeleted => 'Mark deleted';

  @override
  String get webYtUndo => 'Undo';

  @override
  String webYtSaved(String range) {
    return 'Mark saved $range';
  }

  @override
  String get webYtSaveFailed => 'The mark could not be saved.';

  @override
  String get webYtEmbedBlocked =>
      'The owner does not allow this video to play outside YouTube.';

  @override
  String get webYtNotFound => 'The video does not exist or is private.';

  @override
  String get webYtPlayerError =>
      'The YouTube player could not be loaded. Check your connection.';

  @override
  String get webYtOpenOnYoutube => 'Open on YouTube';

  @override
  String get webYtUnavailable => 'The YouTube player is not available here.';

  @override
  String get webYtLibraryUnavailable =>
      'Marks need the library, which is not available in this browser.';

  @override
  String webYtExportName(String videoId) {
    return 'YouTube $videoId';
  }

  @override
  String get webLibImportVideos => 'Import MP4';

  @override
  String get webLibImportOnlyMp4 => 'Choose MP4 files.';

  @override
  String webLibImporting(int current, int total) {
    return 'Importing video $current of $total…';
  }

  @override
  String webLibImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos imported',
      one: '1 video imported',
    );
    return '$_temp0';
  }

  @override
  String webLibImportSessionName(String date) {
    return 'Imported $date';
  }

  @override
  String get webLibImportFailed => 'The video could not be imported.';

  @override
  String get webLibNoSpace =>
      'The browser has no room left for this video. Delete clips and try again.';

  @override
  String webLibSpaceLow(int percent) {
    return 'Imported. Browser storage is $percent% full.';
  }

  @override
  String get webLibUnavailableHere => 'Not available on this device';

  @override
  String get webLibEditorUnavailable =>
      'The editor is only available in the app.';

  @override
  String get webLibExportUnavailable =>
      'Video export is only available in the app.';

  @override
  String get cloudSyncSynced => 'Synced';

  @override
  String get cloudSyncReady => 'Ready to sync';

  @override
  String get cloudSyncSyncing => 'Syncing…';

  @override
  String cloudSyncLast(String time) {
    return 'Last sync $time';
  }

  @override
  String cloudSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending changes',
      one: '1 pending change',
    );
    return '$_temp0';
  }

  @override
  String get cloudSyncNow => 'Sync now';

  @override
  String get cloudSyncOffline => 'Offline';

  @override
  String get cloudSyncOfflineHint =>
      'Your changes are kept here until the connection is back.';

  @override
  String get cloudSyncResume => 'Resume sync';

  @override
  String get cloudSyncResumeHint => 'Google needs your permission again.';

  @override
  String get cloudSyncResumeFailed =>
      'Google did not give the permission. Try again.';

  @override
  String get cloudSyncAccountTitle => 'You changed accounts';

  @override
  String get cloudSyncAccountHint => 'Choose what to do with your data.';

  @override
  String get cloudSyncAccountBody =>
      'The data on this device was synced with another Google account.';

  @override
  String get cloudSyncAccountUpload => 'Upload my data to this account';

  @override
  String get cloudSyncAccountReplace =>
      'Replace with the account\'s data (a copy is kept)';

  @override
  String get cloudSyncAccountCancel => 'Cancel and sign out';

  @override
  String get cloudSyncFirstTitle => 'Review first sync';

  @override
  String cloudSyncFirstHint(int local, int remote) {
    return '$local here · $remote in your account';
  }

  @override
  String cloudSyncFirstBody(int local, int remote) {
    return 'This device has $local items and your account has $remote. They will be combined without deleting anything, after saving a copy of what is here.';
  }

  @override
  String get cloudSyncFirstConfirm => 'Combine and sync';

  @override
  String get cloudSyncFirstLater => 'Not now';

  @override
  String get cloudSyncError => 'Sync failed';

  @override
  String get cloudSyncErrorRetry => 'Tap to try again.';

  @override
  String get cloudSyncErrorDriveFull =>
      'Your Google Drive is full. Free some space and tap to try again.';

  @override
  String get cloudSyncErrorThrottled =>
      'Google is busy. It will retry shortly.';

  @override
  String get cloudSyncErrorUpdateApp =>
      'Your data was saved by a newer version. Update the app.';

  @override
  String get cloudSyncErrorCorrupt =>
      'A sync file in Drive is damaged. Nothing was changed.';

  @override
  String get cloudSyncConnect => 'Connect';

  @override
  String get cloudSyncConnectHint => 'Connect Google Drive again to sync.';

  @override
  String get cloudSyncReplaceTitle => 'Replace what is here';

  @override
  String cloudSyncReplaceBody(int sessions, int clips, int teams, int others) {
    return 'This device will lose: sessions $sessions, clips $clips, teams $teams and other items $others. Videos are not deleted. A copy is saved first, and you can restore it from Profile.';
  }

  @override
  String get cloudSyncReplaceIncomplete =>
      'The account is empty or is missing a sync file, so nothing here will be deleted: what the account holds is added.';

  @override
  String get cloudSyncReplaceNothing =>
      'Nothing on this device will be deleted: the account data is only added and updated.';

  @override
  String get cloudSyncReplaceConfirm => 'Replace';

  @override
  String cloudSyncRestore(String time) {
    return 'Restore last copy ($time)';
  }

  @override
  String get cloudSyncRestoreTitle => 'Restore copy';

  @override
  String cloudSyncRestoreBody(String time) {
    return 'The data of the copy from $time comes back: deleted items return and later changes revert to their earlier value. Nothing is deleted, and it will sync to the current account.';
  }

  @override
  String get cloudSyncRestoreConfirm => 'Restore';

  @override
  String get cloudSyncRestoreDone => 'Copy restored';

  @override
  String get cloudSyncRestoreFailed => 'The copy could not be restored';

  @override
  String get ytpContinueTitle => 'Continue a saved project';

  @override
  String get ytpAllTitle => 'Saved projects';

  @override
  String get ytpSeeAll => 'See all';

  @override
  String get ytpSeeLess => 'See fewer';

  @override
  String get ytpNoProjects => 'No saved projects yet.';

  @override
  String get ytpOpenProject => 'Open project';

  @override
  String ytpMarkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks',
      one: '1 mark',
      zero: 'No marks',
    );
    return '$_temp0';
  }

  @override
  String get ytpNoTeam => 'No team';

  @override
  String get ytpKindYoutube => 'YouTube';

  @override
  String get ytpKindLive => 'Live match';

  @override
  String get ytpSectionMarkTitle => 'Mark a video';

  @override
  String get ytpSectionMarkDesc =>
      'Watch the video here and save marks in a project.';

  @override
  String get ytpSave => 'Save project';

  @override
  String get ytpSaved => 'Project saved';

  @override
  String get ytpAutosaved => 'Saved automatically';

  @override
  String get ytpSaveFailed => 'The project could not be saved.';

  @override
  String get ytpAlreadyExists =>
      'This video already had a project: it has been opened.';

  @override
  String get ytpNameLabel => 'Project title';

  @override
  String ytpDefaultTitle(String videoId) {
    return 'YouTube $videoId';
  }

  @override
  String get ytpRename => 'Rename';

  @override
  String get ytpTeamLabel => 'Team';

  @override
  String get ytpOpponentLabel => 'Opponent';

  @override
  String get ytpDetails => 'Project details';

  @override
  String get ytpDelete => 'Delete project';

  @override
  String get ytpDeleteTitle => 'Delete this project?';

  @override
  String ytpDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The project and its $count marks will be deleted. Clips already exported are kept.',
      one:
          'The project and its mark will be deleted. Clips already exported are kept.',
      zero: 'The project will be deleted.',
    );
    return '$_temp0';
  }

  @override
  String get ytpDeleteConfirm => 'Delete';

  @override
  String get ytpCancel => 'Cancel';

  @override
  String get ytpDeleted => 'Project deleted';

  @override
  String get ytpNotFound => 'This project no longer exists.';

  @override
  String get ytpVideoUnavailable =>
      'This video is private or cannot be played here. Your marks are still available to review and export.';

  @override
  String get ytpNoVideo => 'No video linked yet.';

  @override
  String ytpResumedAt(String time) {
    return 'Resumed at $time';
  }

  @override
  String get ytpPlayerUnsupported =>
      'The embedded player is not available on this device.';

  @override
  String get ytpOpenOnYoutube => 'Open on YouTube';

  @override
  String get ytpExportData => 'Export data';

  @override
  String get ytpLibraryUnavailable =>
      'Projects need the library, which is not available here.';

  @override
  String get ytxButton => 'Export clips to Library';

  @override
  String get ytxTitle => 'Export clips';

  @override
  String get ytxOwnVideosWarning =>
      'Only use your own videos or videos you have permission to use.';

  @override
  String get ytxSelectAll => 'Select all';

  @override
  String get ytxSelectNone => 'Select none';

  @override
  String ytxSelected(int count, int total) {
    return '$count of $total selected';
  }

  @override
  String get ytxFilterTags => 'Tags';

  @override
  String get ytxFilterPlayers => 'Players';

  @override
  String get ytxFilterRating => 'Rating';

  @override
  String get ytxFilterPeriod => 'Half';

  @override
  String get ytxFilterAll => 'All';

  @override
  String get ytxNoMatches => 'No mark matches these filters.';

  @override
  String get ytxNoMarks => 'There are no marks to export.';

  @override
  String get ytxNext => 'Next';

  @override
  String get ytxBack => 'Back';

  @override
  String get ytxNameLabel => 'Session name';

  @override
  String get ytxNameRequired => 'Give the session a name.';

  @override
  String get ytxTeamLabel => 'Team';

  @override
  String get ytxTemplateLabel => 'Tag folder';

  @override
  String ytxStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count clips',
      one: 'Export 1 clip',
    );
    return '$_temp0';
  }

  @override
  String ytxDownloading(int percent) {
    return 'Downloading the video… $percent%';
  }

  @override
  String get ytxPreparing => 'Preparing the download…';

  @override
  String ytxEta(String time) {
    return 'About $time left';
  }

  @override
  String ytxCutting(int done, int total) {
    return 'Cutting $done of $total';
  }

  @override
  String get ytxKeepOpen => 'Keep the app open until it finishes.';

  @override
  String get ytxCancel => 'Cancel';

  @override
  String get ytxCancelTitle => 'Cancel the export?';

  @override
  String get ytxCancelBody => 'Clips already created are kept.';

  @override
  String get ytxCancelKeep => 'Keep exporting';

  @override
  String get ytxCancelConfirm => 'Cancel export';

  @override
  String get ytxCancelled => 'Export cancelled';

  @override
  String get ytxDone => 'Export finished';

  @override
  String ytxDoneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips saved in the Library.',
      one: '1 clip saved in the Library.',
      zero: 'No clip was saved.',
    );
    return '$_temp0';
  }

  @override
  String ytxFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips failed',
      one: '1 clip failed',
    );
    return '$_temp0';
  }

  @override
  String ytxSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks left out',
      one: '1 mark left out',
    );
    return '$_temp0';
  }

  @override
  String get ytxSkippedOutOfRange => 'Outside the video';

  @override
  String get ytxSkippedTooShort => 'Shorter than 0.3 s';

  @override
  String get ytxOpenSession => 'Open session';

  @override
  String get ytxRetryFailed => 'Retry failed';

  @override
  String get ytxRetry => 'Try again';

  @override
  String get ytxClose => 'Close';

  @override
  String get ytxErrorInvalidUrl => 'The video link is not valid.';

  @override
  String get ytxErrorDownload =>
      'The video could not be downloaded. Check the connection and that it is public.';

  @override
  String get ytxErrorDiskFull =>
      'There is no space left on the device. Free some and try again.';

  @override
  String get ytxErrorCachePurged =>
      'The system removed the downloaded video. Try again.';

  @override
  String get ytxErrorCut => 'This clip could not be cut.';

  @override
  String get ytxErrorSave => 'The clip could not be saved in the Library.';

  @override
  String get ytxErrorGeneric => 'The export could not be completed.';

  @override
  String get ytxBlockedCapture =>
      'A live stream or a capture is running. Finish it before exporting.';

  @override
  String get ytxBlockedBusy => 'Another download is already running.';

  @override
  String get ytxBlockedNotSynced =>
      'Synchronize the project with its video first.';

  @override
  String get ytxAndroidOnlyBody =>
      'Downloading and cutting clips is only available in the Android app. Here you can export the marks as CSV or XML.';

  @override
  String ytxNotesPlayers(String players) {
    return 'Players: $players';
  }

  @override
  String get ytsyncLink => 'Link video';

  @override
  String get ytsyncLinkHint => 'Paste the YouTube link of the match.';

  @override
  String get ytsyncLinkButton => 'Link';

  @override
  String get ytsyncChangeVideo => 'Change video';

  @override
  String get ytsyncChangeVideoBody =>
      'Your marks are kept. You will have to set the opening whistle again.';

  @override
  String get ytsyncSeekHint => 'Move the video to the opening whistle.';

  @override
  String get ytsyncInstruction =>
      'Find the opening whistle in the video and press Sync start here';

  @override
  String get ytsyncStartHere => 'Sync start here';

  @override
  String get ytsyncSecondHalfHere => 'Sync 2nd half here';

  @override
  String get ytsyncSecondHalfHint =>
      'Optional: find the start of the 2nd half to line it up better.';

  @override
  String get ytsyncSecondHalfMissing =>
      'No 2nd half point yet: the opening whistle is used and the marks may drift.';

  @override
  String get ytsyncDone => 'Marks synchronized';

  @override
  String get ytsyncPending => 'Not synchronized';

  @override
  String ytsyncStartAt(String time) {
    return 'Opening whistle at $time';
  }

  @override
  String ytsyncSecondAt(String time) {
    return '2nd half at $time';
  }

  @override
  String get ytsyncResync => 'Synchronize again';

  @override
  String get ytsyncResyncBody =>
      'The marks are placed again from their instant. Keep your fine tuning?';

  @override
  String get ytsyncResyncKeep => 'Keep adjustments';

  @override
  String get ytsyncResyncReset => 'Clear adjustments';

  @override
  String get ytsyncHereIs => 'It is here';

  @override
  String get ytsyncHereIsHint =>
      'The video is showing this mark: place every mark from here.';

  @override
  String get ytsyncReview => 'Check the marks';

  @override
  String get ytsyncFineTune => 'Fine tuning';

  @override
  String ytsyncBack(int seconds) {
    return '−$seconds s';
  }

  @override
  String ytsyncForward(int seconds) {
    return '+$seconds s';
  }

  @override
  String get ytsyncUseCurrent => 'Use current position';

  @override
  String get ytsyncSetStart => 'Start here';

  @override
  String get ytsyncSetEnd => 'End here';

  @override
  String ytsyncClipRange(String start, String end) {
    return 'Clip from $start to $end';
  }

  @override
  String get ytsyncOutOfRange => 'Outside the video: it will not be exported';

  @override
  String ytsyncOutOfRangeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks fall outside the video',
      one: '1 mark falls outside the video',
    );
    return '$_temp0';
  }

  @override
  String get ytsyncLiveStream =>
      'The video is still live: its length is not checked yet.';

  @override
  String get ytsyncPlayerNotReady => 'Wait for the video to load.';

  @override
  String get livetagTitle => 'Live match';

  @override
  String get livetagNav => 'Live tagging';

  @override
  String get livetagNavDescription =>
      'Mark a match as it is played and link the video later.';

  @override
  String get livetagIntro =>
      'Mark the plays while the match is on, without video. You can link the YouTube one afterwards.';

  @override
  String get livetagNewTitle => 'New match';

  @override
  String get livetagNameLabel => 'Title';

  @override
  String livetagDefaultTitle(String date) {
    return 'Match $date';
  }

  @override
  String get livetagTeamLabel => 'Team';

  @override
  String get livetagNoTeam => 'No team';

  @override
  String get livetagOpponentLabel => 'Opponent';

  @override
  String get livetagHalfLabel => 'Length of each half';

  @override
  String livetagMinutes(int count) {
    return '$count min';
  }

  @override
  String get livetagCreate => 'Create match';

  @override
  String get livetagCreateFailed => 'The match could not be created.';

  @override
  String get livetagRecent => 'Previous matches';

  @override
  String get livetagNoMatches => 'No matches yet.';

  @override
  String livetagMarkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks',
      one: '1 mark',
      zero: 'No marks',
    );
    return '$_temp0';
  }

  @override
  String get livetagDelete => 'Delete match';

  @override
  String get livetagDeleteTitle => 'Delete this match?';

  @override
  String livetagDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The match and its $count marks will be deleted.',
      one: 'The match and its mark will be deleted.',
      zero: 'The match will be deleted.',
    );
    return '$_temp0';
  }

  @override
  String get livetagDeleteConfirm => 'Delete';

  @override
  String get livetagCancel => 'Cancel';

  @override
  String get livetagNotFound => 'This match no longer exists.';

  @override
  String get livetagLibraryUnavailable =>
      'Live tagging needs the library, which is not available here.';

  @override
  String get livetagKickoff => 'Opening whistle';

  @override
  String get livetagKickoffHint => 'Press it exactly when the referee blows.';

  @override
  String get livetagHalftime => 'Half-time';

  @override
  String get livetagSecondHalf => 'Start 2nd half';

  @override
  String get livetagFinish => 'End match';

  @override
  String get livetagFinishTitle => 'End the match?';

  @override
  String livetagFinishBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks have been saved.',
      one: '1 mark has been saved.',
      zero: 'No marks have been saved.',
    );
    return '$_temp0';
  }

  @override
  String get livetagFinishConfirm => 'End';

  @override
  String get livetagPhaseNotStarted => 'Not started';

  @override
  String get livetagPhaseFirst => '1st half';

  @override
  String get livetagPhaseHalftime => 'Half-time';

  @override
  String get livetagPhaseSecond => '2nd half';

  @override
  String get livetagPhaseFinished => 'Finished';

  @override
  String get livetagNoTimeouts => 'The clock does not stop for time-outs.';

  @override
  String get livetagMarkDisabled => 'Press Opening whistle to start marking.';

  @override
  String livetagMarkSaved(String time) {
    return 'Mark saved at $time';
  }

  @override
  String get livetagUndo => 'Undo';

  @override
  String get livetagMarkDeleted => 'Mark deleted';

  @override
  String get livetagSaveFailed =>
      'It could not be saved to the library. It stays in the safety copy.';

  @override
  String get livetagJournalFailed =>
      'Storage is full: the safety copy of the marks could not be written.';

  @override
  String get livetagStorageWarning =>
      'The browser may delete data when space runs out. Export the match when it ends.';

  @override
  String get livetagSummaryTitle => 'Match summary';

  @override
  String get livetagSummaryByTag => 'By tag';

  @override
  String get livetagSyncYoutube => 'Sync with YouTube';

  @override
  String get livetagSyncUnavailable =>
      'Synchronizing with YouTube is not available on this device.';

  @override
  String get livetagExport => 'Export data';

  @override
  String get livetagReopen => 'Reopen match';

  @override
  String get livetagReopenTitle => 'Reopen the match?';

  @override
  String get livetagReopenBody =>
      'The clock keeps counting from the opening whistle.';

  @override
  String livetagResumeBanner(String title) {
    return 'Match in progress: $title';
  }

  @override
  String get livetagResume => 'Resume';

  @override
  String get livetagRecovered => 'Your marks have been recovered.';

  @override
  String get livetagOtherDevice =>
      'This match is being marked on another device: read only.';

  @override
  String get livetagOneActive =>
      'There is already a match in progress. End it before starting another.';

  @override
  String get livetagClockJumpTitle => 'The device clock changed';

  @override
  String livetagClockJumpBody(int seconds) {
    return 'It moved $seconds s away from the stopwatch. Correct the opening whistle?';
  }

  @override
  String get livetagClockJumpFix => 'Correct';

  @override
  String get livetagClockJumpIgnore => 'Leave it';

  @override
  String get livetagClockOddTitle => 'Check the match clock';

  @override
  String livetagClockLongBody(String time) {
    return 'The match has been running for $time. Is it still on?';
  }

  @override
  String get livetagClockNegativeBody =>
      'The device clock is earlier than the opening whistle. Check the date and time.';

  @override
  String get livetagKeepPlaying => 'Still playing';

  @override
  String get livetagTakeControl => 'Take control';

  @override
  String get livetagTakeControlTitle => 'Take control of the match?';

  @override
  String get livetagTakeControlBody =>
      'This device will run the clock and be able to mark and end the match; the other one becomes read only once it syncs. Only do this if nobody is marking it there.';

  @override
  String get livetagOpen => 'Open';

  @override
  String livetagOtherActiveBanner(String title) {
    return 'In progress on another device: $title';
  }

  @override
  String get livetagOtherActiveTitle =>
      'A match is in progress on another device';

  @override
  String livetagOtherActiveBody(String title) {
    return '\"$title\" is still in progress. Create another match anyway?';
  }

  @override
  String get livetagCreateAnyway => 'Create anyway';

  @override
  String livetagClockBackBody(String gap, String time) {
    return 'The device time is $gap behind the last one recorded. If you adjust the opening whistle, the clock carries on from $time.';
  }

  @override
  String livetagClockAwayBody(String gap, String time) {
    return 'The match had not been updated for $gap. If the device time changed, adjust the opening whistle to carry on from $time.';
  }

  @override
  String get livetagClockAdjust => 'Adjust whistle';

  @override
  String get livetagPadMark => 'Mark';

  @override
  String get livetagPadTags => 'Tags';

  @override
  String get livetagPadTagSet => 'Tag folder';

  @override
  String get livetagPadTemplate => 'Button template';

  @override
  String get livetagPadNoTemplate => 'No template';

  @override
  String get livetagPadPlayers => 'Players';

  @override
  String get livetagPadNoTeam => 'Choose a team to mark shirt numbers.';

  @override
  String get livetagPadNoPlayers => 'This team has no players.';

  @override
  String get livetagPadClearPlayers => 'Clear players';

  @override
  String get livetagPadRating => 'Rating';

  @override
  String get livetagRatingPositive => 'Positive';

  @override
  String get livetagRatingNegative => 'Negative';

  @override
  String get livetagRatingFavorite => 'Favourite';

  @override
  String get livetagRatingNone => 'Not rated';

  @override
  String get livetagPadMargins => 'Clip margins';

  @override
  String get livetagPadMarginsHint =>
      'Seconds each clip includes before and after the tap.';

  @override
  String get livetagPadBefore => 'Before';

  @override
  String get livetagPadAfter => 'After';

  @override
  String livetagSeconds(int count) {
    return '$count s';
  }

  @override
  String get livetagPadShortcutsHint =>
      'On a keyboard, press the key of a button to mark.';

  @override
  String get livetagHistoryTitle => 'Marks';

  @override
  String get livetagHistoryEmpty => 'No marks yet.';

  @override
  String get livetagEditorTitle => 'Edit mark';

  @override
  String get livetagEditorName => 'Title';

  @override
  String get livetagEditorNote => 'Note';

  @override
  String livetagEditorInstant(String time) {
    return 'Moment $time';
  }

  @override
  String get livetagEditorExtraPlayers =>
      'The clip takes the first player; the others go in the notes.';

  @override
  String get livetagEditorSave => 'Save';

  @override
  String get livetagEditorDelete => 'Delete mark';

  @override
  String get livetagEditorSaveFailed => 'The mark could not be saved.';
}
