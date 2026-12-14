import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'VincereHandball'**
  String get appTitle;

  /// No description provided for @brandTagline.
  ///
  /// In en, this message translates to:
  /// **'INSTANT REPLAY FOR HANDBALL'**
  String get brandTagline;

  /// No description provided for @roleGateTitle.
  ///
  /// In en, this message translates to:
  /// **'How would you like to use it?'**
  String get roleGateTitle;

  /// No description provided for @roleGateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose whether this device will record the match or review the plays.'**
  String get roleGateSubtitle;

  /// No description provided for @roleCamera.
  ///
  /// In en, this message translates to:
  /// **'Add camera'**
  String get roleCamera;

  /// No description provided for @roleCameraDescription.
  ///
  /// In en, this message translates to:
  /// **'Records the game and keeps the replay buffer.'**
  String get roleCameraDescription;

  /// No description provided for @roleViewer.
  ///
  /// In en, this message translates to:
  /// **'Connect to camera'**
  String get roleViewer;

  /// No description provided for @roleViewerDescription.
  ///
  /// In en, this message translates to:
  /// **'Connects to a camera to watch live and save plays.'**
  String get roleViewerDescription;

  /// No description provided for @roleLibrary.
  ///
  /// In en, this message translates to:
  /// **'Clip library'**
  String get roleLibrary;

  /// No description provided for @labEntry.
  ///
  /// In en, this message translates to:
  /// **'Lab (Phase 0 harness)'**
  String get labEntry;

  /// No description provided for @labUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The lab is only available on Android.'**
  String get labUnavailable;

  /// No description provided for @switchRole.
  ///
  /// In en, this message translates to:
  /// **'Switch role'**
  String get switchRole;

  /// No description provided for @cameraStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting the camera…'**
  String get cameraStarting;

  /// No description provided for @cameraPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'VincereHandball needs camera and storage permissions to record. On Android 8.1 and 9, also allow storage access.'**
  String get cameraPermissionDenied;

  /// No description provided for @cameraNoProfiles.
  ///
  /// In en, this message translates to:
  /// **'This device has no supported recording quality.'**
  String get cameraNoProfiles;

  /// No description provided for @cameraStartFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera could not start: {error}'**
  String cameraStartFailed(String error);

  /// No description provided for @cameraRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cameraRetry;

  /// No description provided for @cameraProfile.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get cameraProfile;

  /// No description provided for @cameraStartOperating.
  ///
  /// In en, this message translates to:
  /// **'Turn on power-saving mode'**
  String get cameraStartOperating;

  /// No description provided for @cameraOperatingHint.
  ///
  /// In en, this message translates to:
  /// **'Power-saving mode: tap the screen to light it up again'**
  String get cameraOperatingHint;

  /// No description provided for @cameraOperatingStatus.
  ///
  /// In en, this message translates to:
  /// **'REC · buffer {seconds} s · outbox {clips} · {temperature}'**
  String cameraOperatingStatus(int seconds, int clips, String temperature);

  /// No description provided for @cameraWaitingForStats.
  ///
  /// In en, this message translates to:
  /// **'Waiting for statistics…'**
  String get cameraWaitingForStats;

  /// No description provided for @cameraStatCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraStatCamera;

  /// No description provided for @cameraStateStreaming.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get cameraStateStreaming;

  /// No description provided for @cameraStatFps.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get cameraStatFps;

  /// No description provided for @cameraFpsValue.
  ///
  /// In en, this message translates to:
  /// **'{fps} fps'**
  String cameraFpsValue(String fps);

  /// No description provided for @cameraStatGaps.
  ///
  /// In en, this message translates to:
  /// **'Frame gaps'**
  String get cameraStatGaps;

  /// No description provided for @cameraGapsValue.
  ///
  /// In en, this message translates to:
  /// **'{total} (camera {camera}, GL {gl})'**
  String cameraGapsValue(int total, int camera, int gl);

  /// No description provided for @cameraStatBuffer.
  ///
  /// In en, this message translates to:
  /// **'Buffer'**
  String get cameraStatBuffer;

  /// No description provided for @cameraBufferValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s · {megabytes} MB'**
  String cameraBufferValue(int seconds, String megabytes);

  /// No description provided for @cameraStatOutbox.
  ///
  /// In en, this message translates to:
  /// **'Outbox'**
  String get cameraStatOutbox;

  /// No description provided for @cameraOutboxValue.
  ///
  /// In en, this message translates to:
  /// **'{clips, plural, =1{1 clip} other{{clips} clips}} · {megabytes} MB'**
  String cameraOutboxValue(int clips, String megabytes);

  /// No description provided for @cameraStatThermal.
  ///
  /// In en, this message translates to:
  /// **'Thermal status'**
  String get cameraStatThermal;

  /// No description provided for @cameraStatBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get cameraStatBattery;

  /// No description provided for @cameraBatteryValue.
  ///
  /// In en, this message translates to:
  /// **'{temperature} · {percent} · {power}'**
  String cameraBatteryValue(String temperature, String percent, String power);

  /// No description provided for @cameraCharging.
  ///
  /// In en, this message translates to:
  /// **'charging'**
  String get cameraCharging;

  /// No description provided for @cameraNotCharging.
  ///
  /// In en, this message translates to:
  /// **'not charging'**
  String get cameraNotCharging;

  /// No description provided for @cameraNotChargingWarning.
  ///
  /// In en, this message translates to:
  /// **'Not charging. Connect power for long sessions.'**
  String get cameraNotChargingWarning;

  /// No description provided for @cameraNotificationsDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off, so Android will not show the recording notice. Recording still works.'**
  String get cameraNotificationsDenied;

  /// No description provided for @cameraErrorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera errors'**
  String get cameraErrorsTitle;

  /// No description provided for @cameraDismissErrors.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get cameraDismissErrors;

  /// No description provided for @cameraSaveTestClip.
  ///
  /// In en, this message translates to:
  /// **'Save test clip (last 20 s)'**
  String get cameraSaveTestClip;

  /// No description provided for @cameraTestClipSaved.
  ///
  /// In en, this message translates to:
  /// **'Test clip saved: {seconds} s, {megabytes} MB'**
  String cameraTestClipSaved(String seconds, String megabytes);

  /// No description provided for @cameraTestClipFailed.
  ///
  /// In en, this message translates to:
  /// **'Test clip failed: {error}'**
  String cameraTestClipFailed(String error);

  /// No description provided for @thermalNone.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get thermalNone;

  /// No description provided for @thermalLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get thermalLight;

  /// No description provided for @thermalModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get thermalModerate;

  /// No description provided for @thermalSevere.
  ///
  /// In en, this message translates to:
  /// **'Severe'**
  String get thermalSevere;

  /// No description provided for @thermalCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get thermalCritical;

  /// No description provided for @thermalEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get thermalEmergency;

  /// No description provided for @thermalShutdown.
  ///
  /// In en, this message translates to:
  /// **'Shutdown'**
  String get thermalShutdown;

  /// No description provided for @viewerConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to the camera'**
  String get viewerConnectTitle;

  /// No description provided for @viewerAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Camera address'**
  String get viewerAddressLabel;

  /// No description provided for @viewerAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an address like http://192.168.1.20:8080'**
  String get viewerAddressInvalid;

  /// No description provided for @viewerAddressSubmit.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get viewerAddressSubmit;

  /// No description provided for @viewerScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR'**
  String get viewerScanQr;

  /// No description provided for @viewerScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point at the QR shown on the camera'**
  String get viewerScanHint;

  /// No description provided for @viewerScanNotCamera.
  ///
  /// In en, this message translates to:
  /// **'This QR is not from a VincereHandball camera. Keep pointing at the camera\'s QR.'**
  String get viewerScanNotCamera;

  /// No description provided for @viewerScanPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'No camera permission. Type the address, or allow the camera in Settings.'**
  String get viewerScanPermissionDenied;

  /// No description provided for @viewerCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code shown on the camera'**
  String get viewerCodeTitle;

  /// No description provided for @viewerCameraAt.
  ///
  /// In en, this message translates to:
  /// **'Camera at {address}'**
  String viewerCameraAt(String address);

  /// No description provided for @viewerCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get viewerCodeLabel;

  /// No description provided for @viewerCodeSubmit.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get viewerCodeSubmit;

  /// No description provided for @viewerCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong code. Check the camera screen and try again.'**
  String get viewerCodeWrong;

  /// No description provided for @viewerCodeTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a minute and try again.'**
  String get viewerCodeTooManyAttempts;

  /// No description provided for @viewerCameraUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the camera. Check that both devices are on the same Wi-Fi, or use the internet code option.'**
  String get viewerCameraUnreachable;

  /// No description provided for @viewerSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'The camera started a new session. Enter its new code.'**
  String get viewerSessionExpired;

  /// No description provided for @viewerChangeCamera.
  ///
  /// In en, this message translates to:
  /// **'Change camera'**
  String get viewerChangeCamera;

  /// No description provided for @viewerLinkConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get viewerLinkConnecting;

  /// No description provided for @viewerLinkReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get viewerLinkReconnecting;

  /// No description provided for @viewerLinkIncompatible.
  ///
  /// In en, this message translates to:
  /// **'This camera runs another version of VincereHandball. Update both devices.'**
  String get viewerLinkIncompatible;

  /// No description provided for @viewerLiveStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting live view…'**
  String get viewerLiveStarting;

  /// No description provided for @viewerLiveInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Live view interrupted. Restarting…'**
  String get viewerLiveInterrupted;

  /// No description provided for @viewerLiveRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart live view'**
  String get viewerLiveRestart;

  /// No description provided for @viewerStatusRec.
  ///
  /// In en, this message translates to:
  /// **'REC'**
  String get viewerStatusRec;

  /// No description provided for @viewerStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Not recording'**
  String get viewerStatusIdle;

  /// No description provided for @viewerStatusFps.
  ///
  /// In en, this message translates to:
  /// **'{fps} fps'**
  String viewerStatusFps(int fps);

  /// No description provided for @viewerStatusTemperature.
  ///
  /// In en, this message translates to:
  /// **'{celsius} °C'**
  String viewerStatusTemperature(String celsius);

  /// No description provided for @viewerSave.
  ///
  /// In en, this message translates to:
  /// **'SAVE {seconds} s'**
  String viewerSave(int seconds);

  /// No description provided for @viewerSaveQuick.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String viewerSaveQuick(int seconds);

  /// No description provided for @viewerSaveHint.
  ///
  /// In en, this message translates to:
  /// **'Saves the last seconds plus {seconds} s after the tap.'**
  String viewerSaveHint(int seconds);

  /// No description provided for @viewerSessionOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'Clips stay in this browser tab only. Download the ones you want to keep.'**
  String get viewerSessionOnlyNotice;

  /// No description provided for @viewerClipsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Saved clips appear here.'**
  String get viewerClipsEmpty;

  /// No description provided for @viewerClipRequesting.
  ///
  /// In en, this message translates to:
  /// **'Requesting…'**
  String get viewerClipRequesting;

  /// No description provided for @viewerClipRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get viewerClipRecording;

  /// No description provided for @viewerClipDownloadingStarted.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get viewerClipDownloadingStarted;

  /// No description provided for @viewerClipDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String viewerClipDownloading(int percent);

  /// No description provided for @viewerClipReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get viewerClipReady;

  /// No description provided for @viewerClipFailedRequest.
  ///
  /// In en, this message translates to:
  /// **'The camera did not answer'**
  String get viewerClipFailedRequest;

  /// No description provided for @viewerClipFailedDownload.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get viewerClipFailedDownload;

  /// No description provided for @viewerClipFailedChecksum.
  ///
  /// In en, this message translates to:
  /// **'The download was corrupted'**
  String get viewerClipFailedChecksum;

  /// No description provided for @viewerClipExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired on the camera'**
  String get viewerClipExpired;

  /// No description provided for @viewerClipRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get viewerClipRetry;

  /// No description provided for @viewerClipDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get viewerClipDownload;

  /// No description provided for @viewerReviewPrevFrame.
  ///
  /// In en, this message translates to:
  /// **'Previous frame'**
  String get viewerReviewPrevFrame;

  /// No description provided for @viewerReviewNextFrame.
  ///
  /// In en, this message translates to:
  /// **'Next frame'**
  String get viewerReviewNextFrame;

  /// No description provided for @viewerReviewBackFrames.
  ///
  /// In en, this message translates to:
  /// **'Go back {count} frames'**
  String viewerReviewBackFrames(int count);

  /// No description provided for @viewerReviewForwardFrames.
  ///
  /// In en, this message translates to:
  /// **'Advance {count} frames'**
  String viewerReviewForwardFrames(int count);

  /// No description provided for @viewerReviewFrameCounter.
  ///
  /// In en, this message translates to:
  /// **'Frame {current} of {total}'**
  String viewerReviewFrameCounter(int current, int total);

  /// No description provided for @viewerDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get viewerDraw;

  /// No description provided for @viewerDrawColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get viewerDrawColor;

  /// No description provided for @viewerDrawUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get viewerDrawUndo;

  /// No description provided for @viewerDrawClear.
  ///
  /// In en, this message translates to:
  /// **'Clear drawing'**
  String get viewerDrawClear;

  /// No description provided for @viewerDrawDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get viewerDrawDone;

  /// No description provided for @viewerDrawRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get viewerDrawRedo;

  /// No description provided for @viewerDrawFold.
  ///
  /// In en, this message translates to:
  /// **'Collapse tools'**
  String get viewerDrawFold;

  /// No description provided for @viewerDrawExpand.
  ///
  /// In en, this message translates to:
  /// **'Show tools'**
  String get viewerDrawExpand;

  /// No description provided for @viewerDrawCustomColor.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get viewerDrawCustomColor;

  /// No description provided for @viewerDrawHex.
  ///
  /// In en, this message translates to:
  /// **'Hex'**
  String get viewerDrawHex;

  /// No description provided for @viewerDrawApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get viewerDrawApply;

  /// No description provided for @viewerDrawWidth.
  ///
  /// In en, this message translates to:
  /// **'Thickness'**
  String get viewerDrawWidth;

  /// No description provided for @viewerDrawToolEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get viewerDrawToolEraser;

  /// No description provided for @viewerDrawHintEraser.
  ///
  /// In en, this message translates to:
  /// **'Tap or swipe over a stroke, zone, spotlight or arrow to erase it.'**
  String get viewerDrawHintEraser;

  /// No description provided for @viewerDrawOpacityValue.
  ///
  /// In en, this message translates to:
  /// **'Opacity {percent}%'**
  String viewerDrawOpacityValue(int percent);

  /// No description provided for @viewerDrawFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow motion (0.5x)'**
  String get viewerDrawFollow;

  /// No description provided for @viewerDrawFollowHint.
  ///
  /// In en, this message translates to:
  /// **'Select a spotlight or an arrow, press Play and drag your finger while the video runs.'**
  String get viewerDrawFollowHint;

  /// No description provided for @viewerDrawRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get viewerDrawRecording;

  /// No description provided for @viewerDrawFollowPlay.
  ///
  /// In en, this message translates to:
  /// **'Play at 0.5x'**
  String get viewerDrawFollowPlay;

  /// No description provided for @viewerDrawFollowPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get viewerDrawFollowPause;

  /// No description provided for @viewerDrawFollowRestart.
  ///
  /// In en, this message translates to:
  /// **'Back to the start of the drawing'**
  String get viewerDrawFollowRestart;

  /// No description provided for @viewerDrawOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get viewerDrawOpacity;

  /// No description provided for @viewerDrawArrowStraight.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get viewerDrawArrowStraight;

  /// No description provided for @viewerDrawArrowCurved.
  ///
  /// In en, this message translates to:
  /// **'Curved'**
  String get viewerDrawArrowCurved;

  /// No description provided for @viewerDrawArrowDashed.
  ///
  /// In en, this message translates to:
  /// **'Dashed'**
  String get viewerDrawArrowDashed;

  /// No description provided for @viewerDrawCurveFlip.
  ///
  /// In en, this message translates to:
  /// **'Bend the other way'**
  String get viewerDrawCurveFlip;

  /// No description provided for @viewerDrawToolPen.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get viewerDrawToolPen;

  /// No description provided for @viewerDrawToolArrow.
  ///
  /// In en, this message translates to:
  /// **'Arrow'**
  String get viewerDrawToolArrow;

  /// No description provided for @viewerDrawToolZone.
  ///
  /// In en, this message translates to:
  /// **'Shaded zone'**
  String get viewerDrawToolZone;

  /// No description provided for @viewerDrawToolSpotlight.
  ///
  /// In en, this message translates to:
  /// **'Spotlight'**
  String get viewerDrawToolSpotlight;

  /// No description provided for @viewerDrawToolCourt.
  ///
  /// In en, this message translates to:
  /// **'Court'**
  String get viewerDrawToolCourt;

  /// No description provided for @viewerDrawHintPen.
  ///
  /// In en, this message translates to:
  /// **'Draw freehand.'**
  String get viewerDrawHintPen;

  /// No description provided for @viewerDrawHintArrow.
  ///
  /// In en, this message translates to:
  /// **'Drag from start to end.'**
  String get viewerDrawHintArrow;

  /// No description provided for @viewerDrawHintZone.
  ///
  /// In en, this message translates to:
  /// **'Drag to create the zone. Tap a side to add a vertex; long-press a vertex to delete it.'**
  String get viewerDrawHintZone;

  /// No description provided for @viewerDrawHintSpotlight.
  ///
  /// In en, this message translates to:
  /// **'Tap to place a spotlight; drag it to move it.'**
  String get viewerDrawHintSpotlight;

  /// No description provided for @viewerDrawHintCourt.
  ///
  /// In en, this message translates to:
  /// **'Drag from one corner of the visible court to the other.'**
  String get viewerDrawHintCourt;

  /// No description provided for @clipEditModeTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get clipEditModeTrim;

  /// No description provided for @clipEditModePaint.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get clipEditModePaint;

  /// No description provided for @clipEditModeSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get clipEditModeSpeed;

  /// No description provided for @clipEditTrimHint.
  ///
  /// In en, this message translates to:
  /// **'Select the part you want to keep'**
  String get clipEditTrimHint;

  /// No description provided for @clipEditDrawingsNote.
  ///
  /// In en, this message translates to:
  /// **'Drawings are applied to every frame of the saved clip.'**
  String get clipEditDrawingsNote;

  /// No description provided for @clipEditSpeedAdd.
  ///
  /// In en, this message translates to:
  /// **'New segment'**
  String get clipEditSpeedAdd;

  /// No description provided for @clipEditFreezeAdd.
  ///
  /// In en, this message translates to:
  /// **'Freeze here'**
  String get clipEditFreezeAdd;

  /// No description provided for @clipEditSpeedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add a segment to change the speed, or freeze the picture at the current moment.'**
  String get clipEditSpeedEmpty;

  /// No description provided for @clipEditSpeedPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'Speed and freezes are previewed here; they will be applied to the exported video in a future version.'**
  String get clipEditSpeedPreviewNote;

  /// No description provided for @viewerReviewPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get viewerReviewPlay;

  /// No description provided for @viewerReviewPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get viewerReviewPause;

  /// No description provided for @viewerReviewSpeed.
  ///
  /// In en, this message translates to:
  /// **'{speed}×'**
  String viewerReviewSpeed(double speed);

  /// No description provided for @viewerReviewError.
  ///
  /// In en, this message translates to:
  /// **'This clip cannot be played here.'**
  String get viewerReviewError;

  /// No description provided for @cameraPairingTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect a viewer'**
  String get cameraPairingTitle;

  /// No description provided for @cameraPairingCode.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get cameraPairingCode;

  /// No description provided for @cameraPairingScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code, or open this address in a browser on the same Wi-Fi:'**
  String get cameraPairingScanHint;

  /// No description provided for @cameraPairingNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'No Wi-Fi or hotspot found. Turn on the hotspot or join a Wi-Fi network.'**
  String get cameraPairingNoNetwork;

  /// No description provided for @cameraViewersConnected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No viewers connected} =1{1 viewer connected} other{{count} viewers connected}}'**
  String cameraViewersConnected(int count);

  /// No description provided for @cameraOperatingViewers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 viewer} other{{count} viewers}}'**
  String cameraOperatingViewers(int count);

  /// No description provided for @serverStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting the viewer server…'**
  String get serverStarting;

  /// No description provided for @serverStartFailed.
  ///
  /// In en, this message translates to:
  /// **'The viewer server could not start: {error}'**
  String serverStartFailed(String error);

  /// No description provided for @viewerStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera status'**
  String get viewerStatusTitle;

  /// No description provided for @viewerStatusRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get viewerStatusRecording;

  /// No description provided for @viewerStatusFpsLabel.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get viewerStatusFpsLabel;

  /// No description provided for @viewerStatusBufferLabel.
  ///
  /// In en, this message translates to:
  /// **'Replay buffer'**
  String get viewerStatusBufferLabel;

  /// No description provided for @viewerStatusSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String viewerStatusSeconds(int seconds);

  /// No description provided for @viewerStatusPendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Clips pending on the camera'**
  String get viewerStatusPendingLabel;

  /// No description provided for @viewerStatusTemperatureLabel.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get viewerStatusTemperatureLabel;

  /// No description provided for @viewerStatusBatteryLabel.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get viewerStatusBatteryLabel;

  /// No description provided for @viewerStatusBatteryPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String viewerStatusBatteryPercent(int percent);

  /// No description provided for @viewerStatusCharging.
  ///
  /// In en, this message translates to:
  /// **'charging'**
  String get viewerStatusCharging;

  /// No description provided for @viewerStatusNotCharging.
  ///
  /// In en, this message translates to:
  /// **'not charging'**
  String get viewerStatusNotCharging;

  /// No description provided for @viewerProblemDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get viewerProblemDisconnected;

  /// No description provided for @viewerProblemHot.
  ///
  /// In en, this message translates to:
  /// **'Overheating'**
  String get viewerProblemHot;

  /// No description provided for @viewerProblemBatteryLow.
  ///
  /// In en, this message translates to:
  /// **'Battery {percent}%'**
  String viewerProblemBatteryLow(int percent);

  /// No description provided for @viewerClipName.
  ///
  /// In en, this message translates to:
  /// **'{tag} · {time}'**
  String viewerClipName(String tag, String time);

  /// No description provided for @viewerClipUntagged.
  ///
  /// In en, this message translates to:
  /// **'Clip · {time}'**
  String viewerClipUntagged(String time);

  /// No description provided for @viewerClipDuration.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String viewerClipDuration(int seconds);

  /// No description provided for @viewerClipChangeTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get viewerClipChangeTag;

  /// No description provided for @viewerClipNoTag.
  ///
  /// In en, this message translates to:
  /// **'No tag'**
  String get viewerClipNoTag;

  /// No description provided for @viewerFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get viewerFilterAll;

  /// No description provided for @viewerTagDefaultGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get viewerTagDefaultGood;

  /// No description provided for @viewerTagDefaultBad.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get viewerTagDefaultBad;

  /// No description provided for @viewerTagDefaultOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get viewerTagDefaultOther;

  /// No description provided for @viewerTagsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get viewerTagsEdit;

  /// No description provided for @viewerTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get viewerTagsTitle;

  /// No description provided for @viewerTagsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get viewerTagsAdd;

  /// No description provided for @viewerTagsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags. Add one to label your clips.'**
  String get viewerTagsEmpty;

  /// No description provided for @viewerTagEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit tag'**
  String get viewerTagEdit;

  /// No description provided for @viewerTagName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get viewerTagName;

  /// No description provided for @viewerTagColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get viewerTagColor;

  /// No description provided for @viewerTagDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tag'**
  String get viewerTagDelete;

  /// No description provided for @viewerTagCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get viewerTagCancel;

  /// No description provided for @viewerTagOk.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get viewerTagOk;

  /// No description provided for @cameraAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get cameraAdvanced;

  /// No description provided for @cameraHotWarning.
  ///
  /// In en, this message translates to:
  /// **'The phone is hot ({level}). Shade it or lower the quality.'**
  String cameraHotWarning(String level);

  /// No description provided for @viewerTagDeleted.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" deleted'**
  String viewerTagDeleted(String name);

  /// No description provided for @viewerTagUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get viewerTagUndo;

  /// No description provided for @recTitle.
  ///
  /// In en, this message translates to:
  /// **'Full recording'**
  String get recTitle;

  /// No description provided for @recRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get recRecord;

  /// No description provided for @recResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get recResume;

  /// No description provided for @recPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get recPause;

  /// No description provided for @recFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get recFinish;

  /// No description provided for @recOptions.
  ///
  /// In en, this message translates to:
  /// **'Recording options'**
  String get recOptions;

  /// No description provided for @recFromNow.
  ///
  /// In en, this message translates to:
  /// **'Record from now'**
  String get recFromNow;

  /// No description provided for @recResumeFromNow.
  ///
  /// In en, this message translates to:
  /// **'Resume from now'**
  String get recResumeFromNow;

  /// No description provided for @recIncludeLast.
  ///
  /// In en, this message translates to:
  /// **'Record including the last {seconds} s'**
  String recIncludeLast(int seconds);

  /// No description provided for @recResumeIncludeLast.
  ///
  /// In en, this message translates to:
  /// **'Resume including the last {seconds} s'**
  String recResumeIncludeLast(int seconds);

  /// No description provided for @recIdle.
  ///
  /// In en, this message translates to:
  /// **'Not recording'**
  String get recIdle;

  /// No description provided for @recPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused · {elapsed}'**
  String recPaused(String elapsed);

  /// No description provided for @recPart.
  ///
  /// In en, this message translates to:
  /// **'part {part}'**
  String recPart(int part);

  /// No description provided for @recRemaining.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String recRemaining(String time);

  /// No description provided for @recLowSpace.
  ///
  /// In en, this message translates to:
  /// **'Low space: {time} left'**
  String recLowSpace(String time);

  /// No description provided for @recLowSpaceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Low space on the camera'**
  String get recLowSpaceUnknown;

  /// No description provided for @recFree.
  ///
  /// In en, this message translates to:
  /// **'{gigabytes} GB free'**
  String recFree(String gigabytes);

  /// No description provided for @recFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish the recording?'**
  String get recFinishTitle;

  /// No description provided for @recFinishBody.
  ///
  /// In en, this message translates to:
  /// **'The {elapsed} recorded will be saved to the camera\'s gallery (Movies/VincereHandball).'**
  String recFinishBody(String elapsed);

  /// No description provided for @recFinishKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep recording'**
  String get recFinishKeep;

  /// No description provided for @recSaved.
  ///
  /// In en, this message translates to:
  /// **'{parts, plural, =1{Recording saved to the camera\'s gallery ({duration})} other{Recording saved to the camera\'s gallery ({duration}, {parts} parts)}}'**
  String recSaved(int parts, String duration);

  /// No description provided for @recSavedLowSpace.
  ///
  /// In en, this message translates to:
  /// **'The camera ran out of space: the recording stopped and was saved ({duration})'**
  String recSavedLowSpace(String duration);

  /// No description provided for @recSavedError.
  ///
  /// In en, this message translates to:
  /// **'The recording stopped because of an error; what was recorded is saved ({duration})'**
  String recSavedError(String duration);

  /// No description provided for @recRecovered.
  ///
  /// In en, this message translates to:
  /// **'Recovered a {duration} recording'**
  String recRecovered(String duration);

  /// No description provided for @recRecoveredHint.
  ///
  /// In en, this message translates to:
  /// **'It was left open when the app closed. It is in the gallery (Movies/VincereHandball).'**
  String get recRecoveredHint;

  /// No description provided for @recNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough space on the camera to record (it needs 1 GB free)'**
  String get recNoSpace;

  /// No description provided for @recFailed.
  ///
  /// In en, this message translates to:
  /// **'Recording failed: {message}'**
  String recFailed(String message);

  /// No description provided for @viewerClipSaveToGallery.
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get viewerClipSaveToGallery;

  /// No description provided for @viewerClipShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get viewerClipShare;

  /// No description provided for @viewerClipSavedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saved to the gallery'**
  String get viewerClipSavedToGallery;

  /// No description provided for @viewerClipGalleryDenied.
  ///
  /// In en, this message translates to:
  /// **'No permission to save to the gallery'**
  String get viewerClipGalleryDenied;

  /// No description provided for @viewerClipExportNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough space on the phone'**
  String get viewerClipExportNoSpace;

  /// No description provided for @viewerClipExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t export the clip'**
  String get viewerClipExportFailed;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// No description provided for @libraryChangeSession.
  ///
  /// In en, this message translates to:
  /// **'Change session'**
  String get libraryChangeSession;

  /// No description provided for @librarySessionLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest session'**
  String get librarySessionLatest;

  /// No description provided for @librarySessionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get librarySessionContinue;

  /// No description provided for @librarySessionNew.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get librarySessionNew;

  /// No description provided for @librarySessionName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get librarySessionName;

  /// No description provided for @librarySessionDefaultName.
  ///
  /// In en, this message translates to:
  /// **'{type} {date}'**
  String librarySessionDefaultName(String type, String date);

  /// No description provided for @librarySessionTemplate.
  ///
  /// In en, this message translates to:
  /// **'Tag template'**
  String get librarySessionTemplate;

  /// No description provided for @librarySessionStart.
  ///
  /// In en, this message translates to:
  /// **'Start session'**
  String get librarySessionStart;

  /// No description provided for @librarySessionTypeMatch.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get librarySessionTypeMatch;

  /// No description provided for @librarySessionTypeTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get librarySessionTypeTraining;

  /// No description provided for @librarySessionTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get librarySessionTypeOther;

  /// No description provided for @librarySessionClips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no clips} =1{1 clip} other{{count} clips}}'**
  String librarySessionClips(int count);

  /// No description provided for @librarySessionClipsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No clips in this session.'**
  String get librarySessionClipsEmpty;

  /// No description provided for @libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sessions yet.'**
  String get libraryEmpty;

  /// No description provided for @librarySelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String librarySelected(int count);

  /// No description provided for @librarySelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get librarySelectAll;

  /// No description provided for @libraryExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get libraryExport;

  /// No description provided for @libraryExportJoinedGallery.
  ///
  /// In en, this message translates to:
  /// **'One video → gallery'**
  String get libraryExportJoinedGallery;

  /// No description provided for @libraryExportJoinedShare.
  ///
  /// In en, this message translates to:
  /// **'One video → share'**
  String get libraryExportJoinedShare;

  /// No description provided for @libraryExportZip.
  ///
  /// In en, this message translates to:
  /// **'ZIP with separate videos'**
  String get libraryExportZip;

  /// No description provided for @libraryExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get libraryExporting;

  /// No description provided for @libraryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get libraryDelete;

  /// No description provided for @libraryDeleteClipsConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 clip? This can\'t be undone.} other{Delete {count} clips? This can\'t be undone.}}'**
  String libraryDeleteClipsConfirm(int count);

  /// No description provided for @libraryDeleteSession.
  ///
  /// In en, this message translates to:
  /// **'Delete session'**
  String get libraryDeleteSession;

  /// No description provided for @libraryDeleteSessionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" and all its clips? This can\'t be undone.'**
  String libraryDeleteSessionConfirm(String name);

  /// No description provided for @libraryTemplatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag templates'**
  String get libraryTemplatesTitle;

  /// No description provided for @libraryTemplateBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get libraryTemplateBuiltIn;

  /// No description provided for @libraryTemplateExport.
  ///
  /// In en, this message translates to:
  /// **'Copy as JSON'**
  String get libraryTemplateExport;

  /// No description provided for @libraryTemplateExported.
  ///
  /// In en, this message translates to:
  /// **'Template copied to the clipboard'**
  String get libraryTemplateExported;

  /// No description provided for @libraryTemplateImport.
  ///
  /// In en, this message translates to:
  /// **'Import JSON'**
  String get libraryTemplateImport;

  /// No description provided for @libraryTemplateImportHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a template exported from VincereHandball'**
  String get libraryTemplateImportHint;

  /// No description provided for @libraryTemplateImported.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" imported'**
  String libraryTemplateImported(String name);

  /// No description provided for @libraryTemplateImportError.
  ///
  /// In en, this message translates to:
  /// **'Not a valid template: {reason}'**
  String libraryTemplateImportError(String reason);

  /// No description provided for @libraryTemplateDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get libraryTemplateDelete;

  /// No description provided for @libraryTemplateFootball.
  ///
  /// In en, this message translates to:
  /// **'Football'**
  String get libraryTemplateFootball;

  /// No description provided for @libraryTemplateBasketball.
  ///
  /// In en, this message translates to:
  /// **'Basketball'**
  String get libraryTemplateBasketball;

  /// No description provided for @libraryTemplateHandball.
  ///
  /// In en, this message translates to:
  /// **'Handball'**
  String get libraryTemplateHandball;

  /// No description provided for @libraryTemplateHockey.
  ///
  /// In en, this message translates to:
  /// **'Hockey'**
  String get libraryTemplateHockey;

  /// No description provided for @libraryTemplateGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generic'**
  String get libraryTemplateGeneric;

  /// No description provided for @libraryTemplateMigrated.
  ///
  /// In en, this message translates to:
  /// **'My tags'**
  String get libraryTemplateMigrated;

  /// No description provided for @libraryTagAttack.
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get libraryTagAttack;

  /// No description provided for @libraryTagDefense.
  ///
  /// In en, this message translates to:
  /// **'Defence'**
  String get libraryTagDefense;

  /// No description provided for @libraryTagTransition.
  ///
  /// In en, this message translates to:
  /// **'Transition'**
  String get libraryTagTransition;

  /// No description provided for @libraryTagSetPiece.
  ///
  /// In en, this message translates to:
  /// **'Set piece'**
  String get libraryTagSetPiece;

  /// No description provided for @libraryTagGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get libraryTagGoal;

  /// No description provided for @libraryTagShot.
  ///
  /// In en, this message translates to:
  /// **'Shot'**
  String get libraryTagShot;

  /// No description provided for @libraryTagFoul.
  ///
  /// In en, this message translates to:
  /// **'Foul'**
  String get libraryTagFoul;

  /// No description provided for @libraryTagCorner.
  ///
  /// In en, this message translates to:
  /// **'Corner'**
  String get libraryTagCorner;

  /// No description provided for @libraryTagFreeKick.
  ///
  /// In en, this message translates to:
  /// **'Free kick'**
  String get libraryTagFreeKick;

  /// No description provided for @libraryTagTurnover.
  ///
  /// In en, this message translates to:
  /// **'Turnover'**
  String get libraryTagTurnover;

  /// No description provided for @libraryTagBasket.
  ///
  /// In en, this message translates to:
  /// **'Basket'**
  String get libraryTagBasket;

  /// No description provided for @libraryTagThreePointer.
  ///
  /// In en, this message translates to:
  /// **'3-pointer'**
  String get libraryTagThreePointer;

  /// No description provided for @libraryTagRebound.
  ///
  /// In en, this message translates to:
  /// **'Rebound'**
  String get libraryTagRebound;

  /// No description provided for @libraryTagSteal.
  ///
  /// In en, this message translates to:
  /// **'Steal'**
  String get libraryTagSteal;

  /// No description provided for @libraryTagSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get libraryTagSave;

  /// No description provided for @libraryTagSevenMeters.
  ///
  /// In en, this message translates to:
  /// **'7 m throw'**
  String get libraryTagSevenMeters;

  /// No description provided for @libraryTagPenalty.
  ///
  /// In en, this message translates to:
  /// **'Penalty'**
  String get libraryTagPenalty;

  /// No description provided for @viewerNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Cameras on this network'**
  String get viewerNearbyTitle;

  /// No description provided for @viewerNearbySearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for cameras…'**
  String get viewerNearbySearching;

  /// No description provided for @viewerNearbyIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Different VincereHandball version'**
  String get viewerNearbyIncompatible;

  /// No description provided for @viewerNearbyOther.
  ///
  /// In en, this message translates to:
  /// **'Or connect another way'**
  String get viewerNearbyOther;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSaveSection.
  ///
  /// In en, this message translates to:
  /// **'Save button'**
  String get settingsSaveSection;

  /// No description provided for @settingsDefaultDuration.
  ///
  /// In en, this message translates to:
  /// **'Default duration'**
  String get settingsDefaultDuration;

  /// No description provided for @settingsQuickPresets.
  ///
  /// In en, this message translates to:
  /// **'Quick buttons'**
  String get settingsQuickPresets;

  /// No description provided for @settingsQuickPresetsHint.
  ///
  /// In en, this message translates to:
  /// **'Choose up to {max}. Each one saves at once with its own duration.'**
  String settingsQuickPresetsHint(int max);

  /// No description provided for @settingsPostRoll.
  ///
  /// In en, this message translates to:
  /// **'Post-roll: {seconds} s'**
  String settingsPostRoll(int seconds);

  /// No description provided for @settingsPostRollHint.
  ///
  /// In en, this message translates to:
  /// **'Seconds still recorded after you tap Save.'**
  String get settingsPostRollHint;

  /// No description provided for @settingsDisplaySection.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get settingsDisplaySection;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsSystem;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsStorageSection.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorageSection;

  /// No description provided for @settingsStorageClips.
  ///
  /// In en, this message translates to:
  /// **'Saved clips'**
  String get settingsStorageClips;

  /// No description provided for @settingsStorageUsage.
  ///
  /// In en, this message translates to:
  /// **'{size} in {count, plural, =1{1 clip} other{{count} clips}}'**
  String settingsStorageUsage(String size, int count);

  /// No description provided for @settingsStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not read the storage used.'**
  String get settingsStorageUnavailable;

  /// SnackBar after swiping a clip away; name is the clip name, e.g. 'Good · 12:41'.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String viewerClipDeleted(String name);

  /// No description provided for @viewerClipUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get viewerClipUndo;

  /// No description provided for @viewerTagPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag this play'**
  String get viewerTagPanelTitle;

  /// No description provided for @viewerTagPanelClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get viewerTagPanelClose;

  /// No description provided for @labCameraPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera or storage permission denied.'**
  String get labCameraPermissionDenied;

  /// No description provided for @labLogError.
  ///
  /// In en, this message translates to:
  /// **'ERROR: {message}'**
  String labLogError(Object message);

  /// No description provided for @labLogCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera: {state}'**
  String labLogCamera(Object state);

  /// No description provided for @labLogThermal.
  ///
  /// In en, this message translates to:
  /// **'Thermal: status {status} · action {action}'**
  String labLogThermal(Object action, Object status);

  /// No description provided for @labLogStarted.
  ///
  /// In en, this message translates to:
  /// **'Started with {profile} · encoder {encoder} · high profile {high} · orientation {orientation}°'**
  String labLogStarted(
    Object encoder,
    Object high,
    Object orientation,
    Object profile,
  );

  /// No description provided for @labLogStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start: {error}'**
  String labLogStartFailed(Object error);

  /// No description provided for @labLogSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved clip {id}: {duration} s, {megabytes} MB · assembly {assembly} ms · total {total} ms'**
  String labLogSaved(
    Object assembly,
    Object duration,
    Object id,
    Object megabytes,
    Object total,
  );

  /// No description provided for @labLogSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save clip: {error}'**
  String labLogSaveFailed(Object error);

  /// No description provided for @labServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server: {url}'**
  String labServerLabel(Object url);

  /// No description provided for @labStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get labStart;

  /// No description provided for @labStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get labStop;

  /// No description provided for @labSaveSeconds.
  ///
  /// In en, this message translates to:
  /// **'Save {seconds} s'**
  String labSaveSeconds(Object seconds);

  /// No description provided for @labProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get labProfileLabel;

  /// No description provided for @labFpsLabel.
  ///
  /// In en, this message translates to:
  /// **'Frames per second'**
  String get labFpsLabel;

  /// No description provided for @labEncodedFrames.
  ///
  /// In en, this message translates to:
  /// **'Encoded frames'**
  String get labEncodedFrames;

  /// No description provided for @labFrameGaps.
  ///
  /// In en, this message translates to:
  /// **'Frame gaps'**
  String get labFrameGaps;

  /// No description provided for @labPlugged.
  ///
  /// In en, this message translates to:
  /// **'plugged in'**
  String get labPlugged;

  /// No description provided for @labUnplugged.
  ///
  /// In en, this message translates to:
  /// **'not plugged in'**
  String get labUnplugged;

  /// No description provided for @labThermalActionNone.
  ///
  /// In en, this message translates to:
  /// **'no change'**
  String get labThermalActionNone;

  /// No description provided for @labThermalActionPreviewOff.
  ///
  /// In en, this message translates to:
  /// **'turn off preview'**
  String get labThermalActionPreviewOff;

  /// No description provided for @labThermalActionReduceLiveBitrate.
  ///
  /// In en, this message translates to:
  /// **'reduce live-stream bitrate'**
  String get labThermalActionReduceLiveBitrate;

  /// No description provided for @labThermalActionReduceFps.
  ///
  /// In en, this message translates to:
  /// **'reduce frame rate'**
  String get labThermalActionReduceFps;

  /// No description provided for @labThermalActionReduceResolution.
  ///
  /// In en, this message translates to:
  /// **'reduce resolution'**
  String get labThermalActionReduceResolution;

  /// No description provided for @labThermalActionStopLive.
  ///
  /// In en, this message translates to:
  /// **'stop live stream'**
  String get labThermalActionStopLive;

  /// No description provided for @labThermalLabel.
  ///
  /// In en, this message translates to:
  /// **'Thermal status'**
  String get labThermalLabel;

  /// No description provided for @labHeadroomLabel.
  ///
  /// In en, this message translates to:
  /// **'headroom'**
  String get labHeadroomLabel;

  /// No description provided for @libraryLoadError.
  ///
  /// In en, this message translates to:
  /// **'The library could not be loaded.'**
  String get libraryLoadError;

  /// No description provided for @labYes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get labYes;

  /// No description provided for @labNo.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get labNo;

  /// No description provided for @librarySearch.
  ///
  /// In en, this message translates to:
  /// **'Search clips'**
  String get librarySearch;

  /// No description provided for @librarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Title, notes or tag'**
  String get librarySearchHint;

  /// No description provided for @libraryViewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get libraryViewGrid;

  /// No description provided for @libraryViewList.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get libraryViewList;

  /// No description provided for @librarySort.
  ///
  /// In en, this message translates to:
  /// **'Sort clips'**
  String get librarySort;

  /// No description provided for @librarySortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get librarySortNewest;

  /// No description provided for @librarySortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get librarySortOldest;

  /// No description provided for @librarySortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get librarySortTitle;

  /// No description provided for @libraryDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the selected video files. The clips are still listed.'**
  String get libraryDeleteFailed;

  /// No description provided for @libraryNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No clips match the search.'**
  String get libraryNoMatches;

  /// No description provided for @viewerRelayMissing.
  ///
  /// In en, this message translates to:
  /// **'No relay server is set. Scan the camera\'s QR (with remote access on) or enter the relay address in Settings.'**
  String get viewerRelayMissing;

  /// No description provided for @viewerCameraNotFound.
  ///
  /// In en, this message translates to:
  /// **'No online camera uses that code. Check the code and that the camera has remote access on.'**
  String get viewerCameraNotFound;

  /// No description provided for @viewerRemoteCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Connect over the internet with a code'**
  String get viewerRemoteCodeButton;

  /// No description provided for @dossierPickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Clip, notes, player or number'**
  String get dossierPickerSearchHint;

  /// No description provided for @dossierFilterTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get dossierFilterTeam;

  /// No description provided for @dossierFilterSession.
  ///
  /// In en, this message translates to:
  /// **'Session / match'**
  String get dossierFilterSession;

  /// No description provided for @dossierFilterFolder.
  ///
  /// In en, this message translates to:
  /// **'Tag folder'**
  String get dossierFilterFolder;

  /// No description provided for @dossierFilterRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get dossierFilterRating;

  /// No description provided for @dossierFilterPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get dossierFilterPlayer;

  /// No description provided for @dossierFilterTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get dossierFilterTags;

  /// No description provided for @dossierFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get dossierFilterClear;

  /// No description provided for @dossierFilterDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get dossierFilterDone;

  /// No description provided for @dataExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export data (CSV)'**
  String get dataExportCsv;

  /// No description provided for @dataExportXml.
  ///
  /// In en, this message translates to:
  /// **'Export XML (Sportscode)'**
  String get dataExportXml;

  /// No description provided for @dataExportPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing export…'**
  String get dataExportPreparing;

  /// No description provided for @dataExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the data.'**
  String get dataExportFailed;

  /// No description provided for @dataExportUntagged.
  ///
  /// In en, this message translates to:
  /// **'Untagged'**
  String get dataExportUntagged;

  /// No description provided for @dataExportGroupPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get dataExportGroupPlayer;

  /// No description provided for @dataExportGroupRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get dataExportGroupRating;

  /// No description provided for @dataExportGroupNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get dataExportGroupNote;

  /// No description provided for @dataExportGroupSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get dataExportGroupSession;

  /// No description provided for @dataExportGroupTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get dataExportGroupTeam;

  /// No description provided for @presentationAction.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get presentationAction;

  /// No description provided for @presentationPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get presentationPause;

  /// No description provided for @presentationPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get presentationPlay;

  /// No description provided for @presentationDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get presentationDraw;

  /// No description provided for @presentationDrawDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get presentationDrawDone;

  /// No description provided for @presentationPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous clip'**
  String get presentationPrevious;

  /// No description provided for @presentationNext.
  ///
  /// In en, this message translates to:
  /// **'Next clip'**
  String get presentationNext;

  /// No description provided for @presentationClose.
  ///
  /// In en, this message translates to:
  /// **'Close presentation'**
  String get presentationClose;

  /// No description provided for @presentationSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow speed 0.5x'**
  String get presentationSlow;

  /// No description provided for @presentationNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal speed 1x'**
  String get presentationNormal;

  /// No description provided for @presentationSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped {count} clips no longer in the library.'**
  String presentationSkipped(int count);

  /// No description provided for @presentationEmpty.
  ///
  /// In en, this message translates to:
  /// **'No clips to present.'**
  String get presentationEmpty;

  /// No description provided for @presentationError.
  ///
  /// In en, this message translates to:
  /// **'This clip could not be played.'**
  String get presentationError;

  /// No description provided for @clubRoleClubAdmin.
  ///
  /// In en, this message translates to:
  /// **'Club admin'**
  String get clubRoleClubAdmin;

  /// No description provided for @clubRoleHeadCoach.
  ///
  /// In en, this message translates to:
  /// **'Head coach'**
  String get clubRoleHeadCoach;

  /// No description provided for @clubRoleAssistantCoach.
  ///
  /// In en, this message translates to:
  /// **'Assistant coach'**
  String get clubRoleAssistantCoach;

  /// No description provided for @clubRoleAnalyst.
  ///
  /// In en, this message translates to:
  /// **'Staff / Analyst'**
  String get clubRoleAnalyst;

  /// No description provided for @clubRoleGoalkeeperCoach.
  ///
  /// In en, this message translates to:
  /// **'Goalkeeper coach'**
  String get clubRoleGoalkeeperCoach;

  /// No description provided for @clubRoleMonitor.
  ///
  /// In en, this message translates to:
  /// **'Monitor'**
  String get clubRoleMonitor;

  /// No description provided for @clubGenderLabel.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get clubGenderLabel;

  /// No description provided for @clubGenderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get clubGenderMale;

  /// No description provided for @clubGenderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get clubGenderFemale;

  /// No description provided for @clubGenderMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get clubGenderMixed;

  /// No description provided for @clubGenderNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get clubGenderNone;

  /// No description provided for @clubTeamsMine.
  ///
  /// In en, this message translates to:
  /// **'My teams'**
  String get clubTeamsMine;

  /// No description provided for @clubTeamsAll.
  ///
  /// In en, this message translates to:
  /// **'All teams'**
  String get clubTeamsAll;

  /// No description provided for @clubTeamsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search teams'**
  String get clubTeamsSearch;

  /// No description provided for @clubTeamsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No teams match your search.'**
  String get clubTeamsNoResults;

  /// No description provided for @clubTeamsNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get clubTeamsNoCategory;

  /// No description provided for @clubTeamsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 team} other{{count} teams}}'**
  String clubTeamsCount(int count);

  /// No description provided for @clubTeamSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch team'**
  String get clubTeamSwitchTitle;

  /// No description provided for @clubTeamSwitchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change active team'**
  String get clubTeamSwitchTooltip;

  /// No description provided for @clubTeamSwitchNone.
  ///
  /// In en, this message translates to:
  /// **'No team'**
  String get clubTeamSwitchNone;

  /// No description provided for @clubAssignPickTeams.
  ///
  /// In en, this message translates to:
  /// **'Teams (one or more)'**
  String get clubAssignPickTeams;

  /// No description provided for @clubAssignSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Assign to 1 team} other{Assign to {count} teams}}'**
  String clubAssignSelectedCount(int count);

  /// No description provided for @clubSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'Club'**
  String get clubSectionHeader;

  /// No description provided for @clubSectionFooter.
  ///
  /// In en, this message translates to:
  /// **'Sets which teams, sessions and clips you see on this device. This is interface visibility, not security.'**
  String get clubSectionFooter;

  /// No description provided for @clubNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Club name'**
  String get clubNameLabel;

  /// No description provided for @clubNameDefault.
  ///
  /// In en, this message translates to:
  /// **'My club'**
  String get clubNameDefault;

  /// No description provided for @clubActiveProfile.
  ///
  /// In en, this message translates to:
  /// **'Active profile'**
  String get clubActiveProfile;

  /// No description provided for @clubActiveProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Who is using the app?'**
  String get clubActiveProfileTitle;

  /// No description provided for @clubMyTeams.
  ///
  /// In en, this message translates to:
  /// **'My teams and roles'**
  String get clubMyTeams;

  /// No description provided for @clubNoAssignments.
  ///
  /// In en, this message translates to:
  /// **'No teams assigned'**
  String get clubNoAssignments;

  /// No description provided for @clubManage.
  ///
  /// In en, this message translates to:
  /// **'Manage assignments'**
  String get clubManage;

  /// No description provided for @clubManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Club management'**
  String get clubManageTitle;

  /// No description provided for @clubCoachesHeader.
  ///
  /// In en, this message translates to:
  /// **'Coaches'**
  String get clubCoachesHeader;

  /// No description provided for @clubAddCoach.
  ///
  /// In en, this message translates to:
  /// **'Add coach'**
  String get clubAddCoach;

  /// No description provided for @clubCoachNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get clubCoachNameLabel;

  /// No description provided for @clubAssignRole.
  ///
  /// In en, this message translates to:
  /// **'Assign team and role'**
  String get clubAssignRole;

  /// No description provided for @clubWholeClub.
  ///
  /// In en, this message translates to:
  /// **'Whole club'**
  String get clubWholeClub;

  /// No description provided for @clubTeamLabel.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get clubTeamLabel;

  /// No description provided for @clubRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get clubRoleLabel;

  /// No description provided for @clubNoTeamsYet.
  ///
  /// In en, this message translates to:
  /// **'There are no teams yet. Create them in the Teams section.'**
  String get clubNoTeamsYet;

  /// No description provided for @clubRemoveCoach.
  ///
  /// In en, this message translates to:
  /// **'Remove coach'**
  String get clubRemoveCoach;

  /// No description provided for @clubRemoveCoachConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} and their assignments?'**
  String clubRemoveCoachConfirm(String name);

  /// No description provided for @clubUnnamedCoach.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get clubUnnamedCoach;

  /// No description provided for @clubAuthorFilter.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get clubAuthorFilter;

  /// No description provided for @clubAuthorUnknown.
  ///
  /// In en, this message translates to:
  /// **'No author'**
  String get clubAuthorUnknown;

  /// No description provided for @taggersTitle.
  ///
  /// In en, this message translates to:
  /// **'Taggers'**
  String get taggersTitle;

  /// No description provided for @taggersHostHint.
  ///
  /// In en, this message translates to:
  /// **'Anyone who scans the camera\'s QR and uses their own pad tags in this session. It proves they know the QR; it is not strong security.'**
  String get taggersHostHint;

  /// No description provided for @taggersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody has joined yet'**
  String get taggersEmpty;

  /// No description provided for @taggersOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get taggersOnline;

  /// No description provided for @taggersOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get taggersOffline;

  /// No description provided for @taggersKick.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get taggersKick;

  /// No description provided for @taggersKicked.
  ///
  /// In en, this message translates to:
  /// **'{name} was removed from the session'**
  String taggersKicked(String name);

  /// No description provided for @taggersShowQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR to join'**
  String get taggersShowQr;

  /// No description provided for @taggersDiscarded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message dropped (bad signature or time)} other{{count} messages dropped (bad signature or time)}}'**
  String taggersDiscarded(num count);

  /// No description provided for @taggersJoinScan.
  ///
  /// In en, this message translates to:
  /// **'Join with the QR'**
  String get taggersJoinScan;

  /// No description provided for @taggersNeedKey.
  ///
  /// In en, this message translates to:
  /// **'Scan the camera\'s QR to tag as a team.'**
  String get taggersNeedKey;

  /// No description provided for @taggersPasteLink.
  ///
  /// In en, this message translates to:
  /// **'Paste link'**
  String get taggersPasteLink;

  /// No description provided for @taggersLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'QR link'**
  String get taggersLinkLabel;

  /// No description provided for @taggersLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'That link does not carry the team key.'**
  String get taggersLinkInvalid;

  /// No description provided for @taggersJoining.
  ///
  /// In en, this message translates to:
  /// **'Joining the team…'**
  String get taggersJoining;

  /// No description provided for @taggersJoined.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In the team · 1 tagger} other{In the team · {count} taggers}}'**
  String taggersJoined(num count);

  /// No description provided for @taggersWaiting.
  ///
  /// In en, this message translates to:
  /// **'No connection to the camera: your tags are kept and will be sent when it is back.'**
  String get taggersWaiting;

  /// No description provided for @taggersPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tag not sent yet} other{{count} tags not sent yet}}'**
  String taggersPending(num count);

  /// No description provided for @taggersRejectedKey.
  ///
  /// In en, this message translates to:
  /// **'The QR key is not valid. Scan the camera\'s current QR.'**
  String get taggersRejectedKey;

  /// No description provided for @taggersRejectedClock.
  ///
  /// In en, this message translates to:
  /// **'This device\'s clock does not match the camera\'s.'**
  String get taggersRejectedClock;

  /// No description provided for @taggersRejectedOther.
  ///
  /// In en, this message translates to:
  /// **'The camera did not accept the join.'**
  String get taggersRejectedOther;

  /// No description provided for @taggersKickedYou.
  ///
  /// In en, this message translates to:
  /// **'The camera removed you from the tagging team.'**
  String get taggersKickedYou;

  /// No description provided for @taggerRemoteNotice.
  ///
  /// In en, this message translates to:
  /// **'{name} tagged «{tag}»'**
  String taggerRemoteNotice(String name, String tag);

  /// No description provided for @taggerRemoteUntag.
  ///
  /// In en, this message translates to:
  /// **'{name} removed «{tag}»'**
  String taggerRemoteUntag(String name, String tag);

  /// No description provided for @taggerUnknownTag.
  ///
  /// In en, this message translates to:
  /// **'a tag'**
  String get taggerUnknownTag;

  /// No description provided for @youtubeLiveCaptureBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE ON CAPTURE'**
  String get youtubeLiveCaptureBadge;

  /// No description provided for @youtubeLiveBuffer.
  ///
  /// In en, this message translates to:
  /// **'Buffer: 75 s'**
  String get youtubeLiveBuffer;

  /// No description provided for @libraryUploadDriveTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload to Google Drive'**
  String get libraryUploadDriveTitle;

  /// No description provided for @libraryExportSelectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Export selection'**
  String get libraryExportSelectionTitle;

  /// No description provided for @dossierExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export dossier'**
  String get dossierExportTitle;

  /// No description provided for @libraryConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get libraryConfirmTitle;

  /// No description provided for @telestratorModeFreeze.
  ///
  /// In en, this message translates to:
  /// **'Freeze frame'**
  String get telestratorModeFreeze;

  /// No description provided for @telestratorModeWindow.
  ///
  /// In en, this message translates to:
  /// **'In motion'**
  String get telestratorModeWindow;

  /// No description provided for @telestratorModeLabel.
  ///
  /// In en, this message translates to:
  /// **'When the drawing shows'**
  String get telestratorModeLabel;

  /// No description provided for @telestratorSecondsShort.
  ///
  /// In en, this message translates to:
  /// **'{value} s'**
  String telestratorSecondsShort(String value);

  /// No description provided for @telestratorWindowDecrease.
  ///
  /// In en, this message translates to:
  /// **'Shorten'**
  String get telestratorWindowDecrease;

  /// No description provided for @telestratorWindowIncrease.
  ///
  /// In en, this message translates to:
  /// **'Lengthen'**
  String get telestratorWindowIncrease;

  /// No description provided for @telestratorWindowDuration.
  ///
  /// In en, this message translates to:
  /// **'Visible time'**
  String get telestratorWindowDuration;

  /// No description provided for @telestratorFreezeDuration.
  ///
  /// In en, this message translates to:
  /// **'Pause length'**
  String get telestratorFreezeDuration;

  /// No description provided for @telestratorLayersTitle.
  ///
  /// In en, this message translates to:
  /// **'Drawing layers'**
  String get telestratorLayersTitle;

  /// No description provided for @telestratorLayerFreeze.
  ///
  /// In en, this message translates to:
  /// **'Pause at {time}, {hold}'**
  String telestratorLayerFreeze(String time, String hold);

  /// No description provided for @telestratorLayerWindow.
  ///
  /// In en, this message translates to:
  /// **'Window {start} to {end}'**
  String telestratorLayerWindow(String start, String end);

  /// No description provided for @telestratorLayerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete layer'**
  String get telestratorLayerDelete;

  /// No description provided for @telestratorLayerStart.
  ///
  /// In en, this message translates to:
  /// **'Adjust start'**
  String get telestratorLayerStart;

  /// No description provided for @telestratorLayerEnd.
  ///
  /// In en, this message translates to:
  /// **'Adjust end'**
  String get telestratorLayerEnd;

  /// No description provided for @telestratorLayerMove.
  ///
  /// In en, this message translates to:
  /// **'Move layer'**
  String get telestratorLayerMove;

  /// No description provided for @telestratorLayerLimit.
  ///
  /// In en, this message translates to:
  /// **'At most {count} drawing layers per clip'**
  String telestratorLayerLimit(int count);

  /// No description provided for @telestratorHoldsWarning.
  ///
  /// In en, this message translates to:
  /// **'Pauses add up to more than 20 s'**
  String get telestratorHoldsWarning;

  /// No description provided for @telestratorKindSpot.
  ///
  /// In en, this message translates to:
  /// **'Spotlight'**
  String get telestratorKindSpot;

  /// No description provided for @telestratorKindArrow.
  ///
  /// In en, this message translates to:
  /// **'Arrow'**
  String get telestratorKindArrow;

  /// No description provided for @telestratorKindZone.
  ///
  /// In en, this message translates to:
  /// **'Zone'**
  String get telestratorKindZone;

  /// No description provided for @telestratorKindText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get telestratorKindText;

  /// No description provided for @telestratorKindStroke.
  ///
  /// In en, this message translates to:
  /// **'Stroke'**
  String get telestratorKindStroke;

  /// No description provided for @telestratorLayerEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit layer'**
  String get telestratorLayerEdit;

  /// No description provided for @telestratorLayerDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate layer'**
  String get telestratorLayerDuplicate;

  /// No description provided for @telestratorLayerForward.
  ///
  /// In en, this message translates to:
  /// **'Bring forward'**
  String get telestratorLayerForward;

  /// No description provided for @telestratorLayerBackward.
  ///
  /// In en, this message translates to:
  /// **'Send backward'**
  String get telestratorLayerBackward;

  /// No description provided for @telestratorLayerEditing.
  ///
  /// In en, this message translates to:
  /// **'editing'**
  String get telestratorLayerEditing;

  /// No description provided for @telestratorTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Layers · {count}'**
  String telestratorTimelineTitle(int count);

  /// No description provided for @telestratorTimelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No layers. Draw and tap \"Confirm layer\".'**
  String get telestratorTimelineEmpty;

  /// No description provided for @telestratorTimelineZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom timeline in'**
  String get telestratorTimelineZoomIn;

  /// No description provided for @telestratorTimelineZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom timeline out'**
  String get telestratorTimelineZoomOut;

  /// No description provided for @viewerDrawConfirmLayer.
  ///
  /// In en, this message translates to:
  /// **'Confirm layer'**
  String get viewerDrawConfirmLayer;

  /// No description provided for @clipEditOutsideTitle.
  ///
  /// In en, this message translates to:
  /// **'Layers outside the trim'**
  String get clipEditOutsideTitle;

  /// No description provided for @clipEditOutsideOne.
  ///
  /// In en, this message translates to:
  /// **'One layer is outside the trim and will not be included in the new clip. It stays in the original clip. Continue?'**
  String get clipEditOutsideOne;

  /// No description provided for @clipEditOutsideMany.
  ///
  /// In en, this message translates to:
  /// **'{count} layers are outside the trim and will not be included in the new clip. They stay in the original clip. Continue?'**
  String clipEditOutsideMany(int count);

  /// No description provided for @clipEditCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get clipEditCancel;

  /// No description provided for @clipEditContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get clipEditContinue;

  /// No description provided for @clipEditSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the drawings on the device. {detail}'**
  String clipEditSaveError(String detail);

  /// No description provided for @clipEditRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get clipEditRetry;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Main menu'**
  String get navHome;

  /// No description provided for @navCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get navCamera;

  /// No description provided for @navViewer.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get navViewer;

  /// No description provided for @navYoutube.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get navYoutube;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navTeams.
  ///
  /// In en, this message translates to:
  /// **'Teams and players'**
  String get navTeams;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get navBack;

  /// No description provided for @navOpen.
  ///
  /// In en, this message translates to:
  /// **'Open navigation'**
  String get navOpen;

  /// No description provided for @navTitle.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navTitle;

  /// No description provided for @navClub.
  ///
  /// In en, this message translates to:
  /// **'Club management'**
  String get navClub;

  /// No description provided for @navActiveTeam.
  ///
  /// In en, this message translates to:
  /// **'Active team'**
  String get navActiveTeam;

  /// No description provided for @navNoTeam.
  ///
  /// In en, this message translates to:
  /// **'No team'**
  String get navNoTeam;

  /// No description provided for @navNoTeamsYet.
  ///
  /// In en, this message translates to:
  /// **'No teams yet'**
  String get navNoTeamsYet;

  /// No description provided for @homeGreetingNight.
  ///
  /// In en, this message translates to:
  /// **'Good night'**
  String get homeGreetingNight;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeNoTeams.
  ///
  /// In en, this message translates to:
  /// **'No teams'**
  String get homeNoTeams;

  /// No description provided for @homeSelectTeam.
  ///
  /// In en, this message translates to:
  /// **'Select team'**
  String get homeSelectTeam;

  /// No description provided for @homeLastSession.
  ///
  /// In en, this message translates to:
  /// **'Last session'**
  String get homeLastSession;

  /// No description provided for @homeRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get homeRecentActivity;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homeEmptyActivity.
  ///
  /// In en, this message translates to:
  /// **'No activity yet. Record or connect a camera to get started.'**
  String get homeEmptyActivity;

  /// No description provided for @homeYourWork.
  ///
  /// In en, this message translates to:
  /// **'Your work'**
  String get homeYourWork;

  /// No description provided for @homeSectionLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get homeSectionLive;

  /// No description provided for @homeSectionAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis and organization'**
  String get homeSectionAnalysis;

  /// No description provided for @homeYoutubeDescription.
  ///
  /// In en, this message translates to:
  /// **'Stream live or open a YouTube video.'**
  String get homeYoutubeDescription;

  /// No description provided for @homeLibraryDescription.
  ///
  /// In en, this message translates to:
  /// **'Sessions and clips saved on this device.'**
  String get homeLibraryDescription;

  /// No description provided for @homeCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get homeCollections;

  /// No description provided for @homeCollectionsDescription.
  ///
  /// In en, this message translates to:
  /// **'Group clips into lists to present.'**
  String get homeCollectionsDescription;

  /// No description provided for @homeTeamsDescription.
  ///
  /// In en, this message translates to:
  /// **'Team rosters and player profiles.'**
  String get homeTeamsDescription;

  /// No description provided for @homeTemplatesDescription.
  ///
  /// In en, this message translates to:
  /// **'Define the tags used to mark plays.'**
  String get homeTemplatesDescription;

  /// No description provided for @homeSessionMatch.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get homeSessionMatch;

  /// No description provided for @homeSessionTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get homeSessionTraining;

  /// No description provided for @homeSessionOther.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get homeSessionOther;

  /// No description provided for @homePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get homePlaylist;

  /// No description provided for @homeClipCount.
  ///
  /// In en, this message translates to:
  /// **'{count} clips'**
  String homeClipCount(int count);

  /// No description provided for @viewerEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Clip editor'**
  String get viewerEditTitle;

  /// No description provided for @viewerEditNoLocalFile.
  ///
  /// In en, this message translates to:
  /// **'This clip has no local file that can be edited.'**
  String get viewerEditNoLocalFile;

  /// No description provided for @viewerEditTooShort.
  ///
  /// In en, this message translates to:
  /// **'The video is too short to trim.'**
  String get viewerEditTooShort;

  /// No description provided for @viewerEditReadDrawingsError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the clip drawings: {detail}'**
  String viewerEditReadDrawingsError(String detail);

  /// No description provided for @viewerEditOpenError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the video: {detail}'**
  String viewerEditOpenError(String detail);

  /// No description provided for @viewerEditOpenFallback.
  ///
  /// In en, this message translates to:
  /// **'Could not open the video.'**
  String get viewerEditOpenFallback;

  /// No description provided for @viewerEditPlaybackError.
  ///
  /// In en, this message translates to:
  /// **'Video playback error.'**
  String get viewerEditPlaybackError;

  /// No description provided for @viewerEditMinSelection.
  ///
  /// In en, this message translates to:
  /// **'Select at least 0.3 seconds of video.'**
  String get viewerEditMinSelection;

  /// No description provided for @viewerEditMissingClipId.
  ///
  /// In en, this message translates to:
  /// **'The original clip identifier was not found.'**
  String get viewerEditMissingClipId;

  /// No description provided for @viewerEditMissingSession.
  ///
  /// In en, this message translates to:
  /// **'The original session was not found in the library. Reopen the clip from its session.'**
  String get viewerEditMissingSession;

  /// No description provided for @viewerEditDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Clip'**
  String get viewerEditDefaultTitle;

  /// No description provided for @viewerEditTrimmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Trimmed clip'**
  String get viewerEditTrimmedTitle;

  /// No description provided for @viewerEditEditedTitle.
  ///
  /// In en, this message translates to:
  /// **'{title} (edited)'**
  String viewerEditEditedTitle(String title);

  /// No description provided for @viewerEditExporterNoOutput.
  ///
  /// In en, this message translates to:
  /// **'The exporter did not return the generated video.'**
  String get viewerEditExporterNoOutput;

  /// No description provided for @viewerEditOutputEmpty.
  ///
  /// In en, this message translates to:
  /// **'The trimmed video does not exist or is empty.'**
  String get viewerEditOutputEmpty;

  /// No description provided for @viewerEditSidecarWarning.
  ///
  /// In en, this message translates to:
  /// **'Could not save the speed analysis of the new clip ({detail}).'**
  String viewerEditSidecarWarning(String detail);

  /// No description provided for @viewerEditSavedCopy.
  ///
  /// In en, this message translates to:
  /// **'Clip trimmed and saved as a new copy in the library.'**
  String get viewerEditSavedCopy;

  /// No description provided for @viewerEditSavedBaked.
  ///
  /// In en, this message translates to:
  /// **'The drawings are burned into the video and can no longer be edited in the copy; they remain editable in the original clip.'**
  String get viewerEditSavedBaked;

  /// No description provided for @viewerEditSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the edited clip: {detail}'**
  String viewerEditSaveFailed(String detail);

  /// No description provided for @viewerEditSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get viewerEditSaving;

  /// No description provided for @viewerEditSaveNew.
  ///
  /// In en, this message translates to:
  /// **'Save as new clip'**
  String get viewerEditSaveNew;

  /// No description provided for @viewerEditStart.
  ///
  /// In en, this message translates to:
  /// **'Start {time}'**
  String viewerEditStart(String time);

  /// No description provided for @viewerEditEnd.
  ///
  /// In en, this message translates to:
  /// **'End {time}'**
  String viewerEditEnd(String time);

  /// No description provided for @libraryNoTeam.
  ///
  /// In en, this message translates to:
  /// **'No team'**
  String get libraryNoTeam;

  /// No description provided for @libraryTeamOptional.
  ///
  /// In en, this message translates to:
  /// **'Team (optional)'**
  String get libraryTeamOptional;

  /// No description provided for @libraryTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get libraryTeam;

  /// No description provided for @libraryTabSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get libraryTabSessions;

  /// No description provided for @libraryImportConnectFirst.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive from User / Profile before importing.'**
  String get libraryImportConnectFirst;

  /// No description provided for @libraryImportPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a training from Google Drive'**
  String get libraryImportPickerTitle;

  /// No description provided for @libraryImportPickFolder.
  ///
  /// In en, this message translates to:
  /// **'Select a training folder, not \"My Drive\".'**
  String get libraryImportPickFolder;

  /// No description provided for @libraryImportNoVideos.
  ///
  /// In en, this message translates to:
  /// **'The folder \"{folder}\" contains no MP4 videos.'**
  String libraryImportNoVideos(String folder);

  /// No description provided for @libraryImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import training'**
  String get libraryImportTitle;

  /// No description provided for @libraryImportConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count} clips from \"{folder}\" will be downloaded to the local library. The original Drive files will not be modified.'**
  String libraryImportConfirm(int count, String folder);

  /// No description provided for @libraryImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get libraryImportAction;

  /// No description provided for @libraryImportDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading training from Drive…'**
  String get libraryImportDownloading;

  /// No description provided for @libraryImportDownloadingClip.
  ///
  /// In en, this message translates to:
  /// **'Downloading clip {index} of {total}…'**
  String libraryImportDownloadingClip(int index, int total);

  /// No description provided for @libraryImportTemplateName.
  ///
  /// In en, this message translates to:
  /// **'Tags - {session}'**
  String libraryImportTemplateName(String session);

  /// No description provided for @libraryImportDone.
  ///
  /// In en, this message translates to:
  /// **'Training \"{name}\" imported with {count} clips. You can delete it locally and import it again from Drive whenever you need.'**
  String libraryImportDone(String name, int count);

  /// No description provided for @libraryImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import from Drive: {error}'**
  String libraryImportFailed(String error);

  /// No description provided for @libraryImportTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import training from Google Drive'**
  String get libraryImportTooltip;

  /// No description provided for @librarySearchSessionHint.
  ///
  /// In en, this message translates to:
  /// **'Search session by name'**
  String get librarySearchSessionHint;

  /// No description provided for @libraryClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get libraryClearSearch;

  /// No description provided for @libraryNoSessionMatches.
  ///
  /// In en, this message translates to:
  /// **'No sessions match the search and the selected team.'**
  String get libraryNoSessionMatches;

  /// No description provided for @libraryEditSession.
  ///
  /// In en, this message translates to:
  /// **'Edit session'**
  String get libraryEditSession;

  /// No description provided for @librarySessionNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Session name'**
  String get librarySessionNameLabel;

  /// No description provided for @libraryTagFolder.
  ///
  /// In en, this message translates to:
  /// **'Tag folder'**
  String get libraryTagFolder;

  /// No description provided for @libraryNoFolder.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get libraryNoFolder;

  /// No description provided for @libraryFolderHint.
  ///
  /// In en, this message translates to:
  /// **'You can also change it in trainings imported from Drive.'**
  String get libraryFolderHint;

  /// No description provided for @libraryDialogSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get libraryDialogSave;

  /// No description provided for @librarySessionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Session updated.'**
  String get librarySessionUpdated;

  /// No description provided for @librarySessionUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the session: {error}'**
  String librarySessionUpdateFailed(String error);

  /// No description provided for @libraryNoVideosYet.
  ///
  /// In en, this message translates to:
  /// **'This session has no videos yet.'**
  String get libraryNoVideosYet;

  /// No description provided for @libraryUploadFull.
  ///
  /// In en, this message translates to:
  /// **'Upload full training'**
  String get libraryUploadFull;

  /// No description provided for @libraryUploadSingle.
  ///
  /// In en, this message translates to:
  /// **'Upload a single joined video'**
  String get libraryUploadSingle;

  /// No description provided for @librarySaveLocal.
  ///
  /// In en, this message translates to:
  /// **'Save locally'**
  String get librarySaveLocal;

  /// No description provided for @libraryConnectingDrive.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Google Drive…'**
  String get libraryConnectingDrive;

  /// No description provided for @libraryConnectFirstUpload.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive from User / Profile before uploading files.'**
  String get libraryConnectFirstUpload;

  /// No description provided for @libraryFileNameTitle.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get libraryFileNameTitle;

  /// No description provided for @libraryFileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get libraryFileNameLabel;

  /// No description provided for @libraryUploadingJoined.
  ///
  /// In en, this message translates to:
  /// **'Uploading joined video…'**
  String get libraryUploadingJoined;

  /// No description provided for @libraryUploadingClip.
  ///
  /// In en, this message translates to:
  /// **'Uploading clip {index} of {total}…'**
  String libraryUploadingClip(int index, int total);

  /// No description provided for @libraryIntroRenderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not render the video with intro for \"{title}\".'**
  String libraryIntroRenderFailed(String title);

  /// No description provided for @libraryUploadedSeparate.
  ///
  /// In en, this message translates to:
  /// **'Clips uploaded separately to Google Drive.'**
  String get libraryUploadedSeparate;

  /// No description provided for @libraryUploadDone.
  ///
  /// In en, this message translates to:
  /// **'Upload to Google Drive completed.'**
  String get libraryUploadDone;

  /// No description provided for @libraryUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not upload to Drive: {error}'**
  String libraryUploadFailed(String error);

  /// No description provided for @libraryEditClip.
  ///
  /// In en, this message translates to:
  /// **'Edit clip'**
  String get libraryEditClip;

  /// No description provided for @libraryClipNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Clip name'**
  String get libraryClipNameLabel;

  /// No description provided for @libraryClipDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get libraryClipDateTime;

  /// No description provided for @libraryClipNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get libraryClipNotes;

  /// No description provided for @libraryClipRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get libraryClipRating;

  /// No description provided for @libraryClipPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get libraryClipPlayer;

  /// No description provided for @libraryClipNoPlayer.
  ///
  /// In en, this message translates to:
  /// **'No player'**
  String get libraryClipNoPlayer;

  /// No description provided for @libraryClipTagsMulti.
  ///
  /// In en, this message translates to:
  /// **'Tags (you can pick several)'**
  String get libraryClipTagsMulti;

  /// No description provided for @libraryClipOtherFolder.
  ///
  /// In en, this message translates to:
  /// **'From another folder'**
  String get libraryClipOtherFolder;

  /// No description provided for @libraryClipSessionOnly.
  ///
  /// In en, this message translates to:
  /// **'Session tags only'**
  String get libraryClipSessionOnly;

  /// No description provided for @libraryClipShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get libraryClipShowAll;

  /// No description provided for @libraryClipUpdated.
  ///
  /// In en, this message translates to:
  /// **'Clip updated.'**
  String get libraryClipUpdated;

  /// No description provided for @libraryClipChangesUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The clip changes were not confirmed in the library.'**
  String get libraryClipChangesUnconfirmed;

  /// No description provided for @libraryClipUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the clip: {error}'**
  String libraryClipUpdateFailed(String error);

  /// No description provided for @libraryClipNotFound.
  ///
  /// In en, this message translates to:
  /// **'The clip being edited was not found.'**
  String get libraryClipNotFound;

  /// No description provided for @libraryExportPreparingLocal.
  ///
  /// In en, this message translates to:
  /// **'Preparing local export…'**
  String get libraryExportPreparingLocal;

  /// No description provided for @libraryGeneratingDriveFile.
  ///
  /// In en, this message translates to:
  /// **'Generating file for Google Drive…'**
  String get libraryGeneratingDriveFile;

  /// No description provided for @libraryUploadingFile.
  ///
  /// In en, this message translates to:
  /// **'Uploading file to Google Drive…'**
  String get libraryUploadingFile;

  /// No description provided for @libraryExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the export: {error}'**
  String libraryExportFailed(String error);

  /// No description provided for @libraryExportUploadedDrive.
  ///
  /// In en, this message translates to:
  /// **'Export uploaded to Google Drive.'**
  String get libraryExportUploadedDrive;

  /// No description provided for @libraryExportSettings.
  ///
  /// In en, this message translates to:
  /// **'Export settings'**
  String get libraryExportSettings;

  /// No description provided for @libraryUploadSession.
  ///
  /// In en, this message translates to:
  /// **'Upload session to Google Drive'**
  String get libraryUploadSession;

  /// No description provided for @libraryRatingPositive.
  ///
  /// In en, this message translates to:
  /// **'Positive'**
  String get libraryRatingPositive;

  /// No description provided for @libraryRatingNegative.
  ///
  /// In en, this message translates to:
  /// **'Negative'**
  String get libraryRatingNegative;

  /// No description provided for @libraryRatingFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get libraryRatingFavorite;

  /// No description provided for @libraryStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Session statistics'**
  String get libraryStatsTitle;

  /// No description provided for @libraryStatsEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no clips in this session yet.'**
  String get libraryStatsEmpty;

  /// No description provided for @libraryStatsDeletedPlayer.
  ///
  /// In en, this message translates to:
  /// **'Deleted player'**
  String get libraryStatsDeletedPlayer;

  /// No description provided for @libraryStatsByTag.
  ///
  /// In en, this message translates to:
  /// **'By tag'**
  String get libraryStatsByTag;

  /// No description provided for @libraryStatsByPlayer.
  ///
  /// In en, this message translates to:
  /// **'By player'**
  String get libraryStatsByPlayer;

  /// No description provided for @libraryStatsUntagged.
  ///
  /// In en, this message translates to:
  /// **'{count} untagged'**
  String libraryStatsUntagged(int count);

  /// No description provided for @libraryStatsWithoutPlayer.
  ///
  /// In en, this message translates to:
  /// **'{count} without player'**
  String libraryStatsWithoutPlayer(int count);

  /// No description provided for @libraryStatsUnrated.
  ///
  /// In en, this message translates to:
  /// **'{count} unrated'**
  String libraryStatsUnrated(int count);

  /// No description provided for @libraryStatsNoRated.
  ///
  /// In en, this message translates to:
  /// **'No rated plays yet.'**
  String get libraryStatsNoRated;

  /// No description provided for @libraryStatsNoData.
  ///
  /// In en, this message translates to:
  /// **'No data yet.'**
  String get libraryStatsNoData;

  /// No description provided for @libraryStatsRatingSummary.
  ///
  /// In en, this message translates to:
  /// **'{positive} positive · {negative} negative'**
  String libraryStatsRatingSummary(int positive, int negative);

  /// No description provided for @libraryTemplatesNew.
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get libraryTemplatesNew;

  /// No description provided for @libraryTemplatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no templates yet.'**
  String get libraryTemplatesEmpty;

  /// No description provided for @libraryTemplateSubtitleBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built-in template'**
  String get libraryTemplateSubtitleBuiltIn;

  /// No description provided for @libraryTemplateSubtitlePersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal template'**
  String get libraryTemplateSubtitlePersonal;

  /// No description provided for @libraryTemplateNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the template.'**
  String get libraryTemplateNameRequired;

  /// No description provided for @libraryTemplateSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the changes: {error}'**
  String libraryTemplateSaveFailed(String error);

  /// No description provided for @libraryTemplateOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the template: {error}'**
  String libraryTemplateOpenFailed(String error);

  /// No description provided for @libraryTemplateSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get libraryTemplateSaving;

  /// No description provided for @libraryTemplateAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get libraryTemplateAddTag;

  /// No description provided for @libraryTemplateNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get libraryTemplateNameLabel;

  /// No description provided for @libraryTemplateNoTags.
  ///
  /// In en, this message translates to:
  /// **'This template has no tags yet. Add the first one.'**
  String get libraryTemplateNoTags;

  /// No description provided for @libraryTemplateRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag'**
  String get libraryTemplateRemoveTag;

  /// No description provided for @libraryTemplateSport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get libraryTemplateSport;

  /// No description provided for @libraryTemplateSportGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generic / other'**
  String get libraryTemplateSportGeneric;

  /// No description provided for @libraryTemplateCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get libraryTemplateCreate;

  /// No description provided for @viewerEditSidecarUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The drawings file of this clip could not be read (damaged or from a newer version). A backup copy will be kept when saving.'**
  String get viewerEditSidecarUnreadable;

  /// No description provided for @viewerEditExitSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The latest drawing changes could not be saved on exit.'**
  String get viewerEditExitSaveFailed;

  /// No description provided for @viewerEditExitDiscarded.
  ///
  /// In en, this message translates to:
  /// **'The stroke in progress was not saved: the limit of {max} layers was reached.'**
  String viewerEditExitDiscarded(int max);

  /// No description provided for @viewerNleBaseTrack.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get viewerNleBaseTrack;

  /// No description provided for @viewerNleToolbar.
  ///
  /// In en, this message translates to:
  /// **'Editing tools'**
  String get viewerNleToolbar;

  /// No description provided for @viewerNleTrimHint.
  ///
  /// In en, this message translates to:
  /// **'Trim: drag the start and end handles'**
  String get viewerNleTrimHint;

  /// No description provided for @viewerNleDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration {time}'**
  String viewerNleDuration(String time);

  /// No description provided for @tagAuthorSemantics.
  ///
  /// In en, this message translates to:
  /// **'{tag}, tagged by {author}'**
  String tagAuthorSemantics(String tag, String author);

  /// No description provided for @multitagFlowInviteViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get multitagFlowInviteViewer;

  /// No description provided for @multitagFlowInviteTagger.
  ///
  /// In en, this message translates to:
  /// **'Tagger'**
  String get multitagFlowInviteTagger;

  /// No description provided for @multitagFlowInviteViewerHint.
  ///
  /// In en, this message translates to:
  /// **'Watches live and saves clips. Cannot tag with the team.'**
  String get multitagFlowInviteViewerHint;

  /// No description provided for @multitagFlowInviteTaggerHint.
  ///
  /// In en, this message translates to:
  /// **'A second analyst scans this QR in their Viewer and tags with you; you will see each other\'s tags with the author.'**
  String get multitagFlowInviteTaggerHint;

  /// No description provided for @multitagFlowInviteTaggerWarn.
  ///
  /// In en, this message translates to:
  /// **'The link includes the team key: share it only with your staff.'**
  String get multitagFlowInviteTaggerWarn;

  /// No description provided for @multitagFlowCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get multitagFlowCopyLink;

  /// No description provided for @multitagFlowLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get multitagFlowLinkCopied;

  /// No description provided for @multitagFlowActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get multitagFlowActivityTitle;

  /// No description provided for @multitagFlowActivityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No team tags yet.'**
  String get multitagFlowActivityEmpty;

  /// No description provided for @multitagFlowActivityAdded.
  ///
  /// In en, this message translates to:
  /// **'{author} added {tag}'**
  String multitagFlowActivityAdded(String author, String tag);

  /// No description provided for @multitagFlowActivityRemoved.
  ///
  /// In en, this message translates to:
  /// **'{author} removed {tag}'**
  String multitagFlowActivityRemoved(String author, String tag);

  /// No description provided for @multitagFlowActivityTitleSet.
  ///
  /// In en, this message translates to:
  /// **'{author} titled: {title}'**
  String multitagFlowActivityTitleSet(String author, String title);

  /// No description provided for @viewerSpeedLayersNote.
  ///
  /// In en, this message translates to:
  /// **'Drawings follow the video: in slow motion they last longer.'**
  String get viewerSpeedLayersNote;

  /// No description provided for @clubTeamCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get clubTeamCategoryLabel;

  /// No description provided for @clubTeamCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Junior, Senior'**
  String get clubTeamCategoryHint;

  /// No description provided for @clubTeamNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get clubTeamNameLabel;

  /// No description provided for @viewerTextTool.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get viewerTextTool;

  /// No description provided for @viewerTextHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the video to add text. Drag to move it; tap it again to edit.'**
  String get viewerTextHint;

  /// No description provided for @viewerTextDialogNew.
  ///
  /// In en, this message translates to:
  /// **'New text'**
  String get viewerTextDialogNew;

  /// No description provided for @viewerTextDialogEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get viewerTextDialogEdit;

  /// No description provided for @viewerTextFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Type the text'**
  String get viewerTextFieldHint;

  /// No description provided for @viewerTextCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get viewerTextCancel;

  /// No description provided for @viewerTextAccept.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get viewerTextAccept;

  /// No description provided for @viewerTextStylePill.
  ///
  /// In en, this message translates to:
  /// **'Pill'**
  String get viewerTextStylePill;

  /// No description provided for @viewerTextStyleClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get viewerTextStyleClean;

  /// No description provided for @viewerTextSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get viewerTextSize;

  /// No description provided for @viewerZoomTool.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get viewerZoomTool;

  /// No description provided for @viewerZoomBoard.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get viewerZoomBoard;

  /// No description provided for @viewerZoomAdd.
  ///
  /// In en, this message translates to:
  /// **'Add zoom'**
  String get viewerZoomAdd;

  /// No description provided for @viewerZoomPreset6m.
  ///
  /// In en, this message translates to:
  /// **'6 m area'**
  String get viewerZoomPreset6m;

  /// No description provided for @viewerZoomPreset9m.
  ///
  /// In en, this message translates to:
  /// **'9 m area'**
  String get viewerZoomPreset9m;

  /// No description provided for @viewerZoomPresetGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get viewerZoomPresetGoal;

  /// No description provided for @viewerZoomHint.
  ///
  /// In en, this message translates to:
  /// **'Drag and pinch on the video to frame it. Drawings and texts zoom with the video.'**
  String get viewerZoomHint;

  /// No description provided for @viewerZoomEmpty.
  ///
  /// In en, this message translates to:
  /// **'No zooms. Add one at the current moment.'**
  String get viewerZoomEmpty;

  /// No description provided for @viewerZoomReadout.
  ///
  /// In en, this message translates to:
  /// **'Zoom ×{factor} · {start}–{end}'**
  String viewerZoomReadout(String factor, String start, String end);

  /// No description provided for @viewerZoomFrame.
  ///
  /// In en, this message translates to:
  /// **'Zoom framing'**
  String get viewerZoomFrame;

  /// No description provided for @viewerZoomSavedBaked.
  ///
  /// In en, this message translates to:
  /// **'The zoom is applied to the video.'**
  String get viewerZoomSavedBaked;

  /// No description provided for @clubPublicTab.
  ///
  /// In en, this message translates to:
  /// **'Club library'**
  String get clubPublicTab;

  /// No description provided for @clubPublicPublishAction.
  ///
  /// In en, this message translates to:
  /// **'Publish for colleagues'**
  String get clubPublicPublishAction;

  /// No description provided for @clubPublicPublishConfirm.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get clubPublicPublishConfirm;

  /// No description provided for @clubPublicSubjectClips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip} other{{count} clips}}'**
  String clubPublicSubjectClips(int count);

  /// No description provided for @clubPublicSubjectSession.
  ///
  /// In en, this message translates to:
  /// **'Session \"{name}\"'**
  String clubPublicSubjectSession(String name);

  /// No description provided for @clubPublicSubjectDossier.
  ///
  /// In en, this message translates to:
  /// **'Collection \"{name}\"'**
  String clubPublicSubjectDossier(String name);

  /// No description provided for @clubPublicTeamLabel.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get clubPublicTeamLabel;

  /// No description provided for @clubPublicWholeClub.
  ///
  /// In en, this message translates to:
  /// **'Whole club'**
  String get clubPublicWholeClub;

  /// No description provided for @clubPublicCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get clubPublicCategoryLabel;

  /// No description provided for @clubPublicCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Another category (optional)'**
  String get clubPublicCategoryHint;

  /// No description provided for @clubPublicCatAttack.
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get clubPublicCatAttack;

  /// No description provided for @clubPublicCatDefense.
  ///
  /// In en, this message translates to:
  /// **'Defence'**
  String get clubPublicCatDefense;

  /// No description provided for @clubPublicCatTransition.
  ///
  /// In en, this message translates to:
  /// **'Fast break'**
  String get clubPublicCatTransition;

  /// No description provided for @clubPublicCatGoalkeepers.
  ///
  /// In en, this message translates to:
  /// **'Goalkeepers'**
  String get clubPublicCatGoalkeepers;

  /// No description provided for @clubPublicCatSetPieces.
  ///
  /// In en, this message translates to:
  /// **'Set pieces'**
  String get clubPublicCatSetPieces;

  /// No description provided for @clubPublicCatTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get clubPublicCatTraining;

  /// No description provided for @clubPublicPermissionsNote.
  ///
  /// In en, this message translates to:
  /// **'Team permissions are interface visibility, not security: anyone with access to the club\'s Drive folder can see everything published.'**
  String get clubPublicPermissionsNote;

  /// No description provided for @clubPublicNoTeams.
  ///
  /// In en, this message translates to:
  /// **'You have no teams assigned. Ask a club administrator to assign you one.'**
  String get clubPublicNoTeams;

  /// No description provided for @clubPublicPublishing.
  ///
  /// In en, this message translates to:
  /// **'Publishing {done} of {total}…'**
  String clubPublicPublishing(int done, int total);

  /// No description provided for @clubPublicPublished.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip published} other{{count} clips published}}'**
  String clubPublicPublished(int count);

  /// No description provided for @clubPublicPublishPartial.
  ///
  /// In en, this message translates to:
  /// **'Published {ok}; {failed} failed. {reason}'**
  String clubPublicPublishPartial(int ok, int failed, String reason);

  /// No description provided for @clubPublicNothingToPublish.
  ///
  /// In en, this message translates to:
  /// **'There are no clips to publish.'**
  String get clubPublicNothingToPublish;

  /// No description provided for @clubPublicEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing published yet'**
  String get clubPublicEmpty;

  /// No description provided for @clubPublicEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Publish clips, sessions or collections from the library and your colleagues will see them here. Pull down to refresh.'**
  String get clubPublicEmptyHint;

  /// No description provided for @clubPublicNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No clip matches the filters.'**
  String get clubPublicNoMatches;

  /// No description provided for @clubIndexSummary.
  ///
  /// In en, this message translates to:
  /// **'{videos, plural, =1{1 video} other{{videos} videos}} in {folders, plural, =1{1 folder} other{{folders} folders}}'**
  String clubIndexSummary(int videos, int folders);

  /// No description provided for @clubIndexTruncated.
  ///
  /// In en, this message translates to:
  /// **'Very large folder: only the first results are shown. Organize the videos in fewer levels to see them all.'**
  String get clubIndexTruncated;

  /// No description provided for @clubIndexEmpty.
  ///
  /// In en, this message translates to:
  /// **'No videos found in {folder}'**
  String clubIndexEmpty(String folder);

  /// No description provided for @clubIndexEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Upload videos to that Drive folder (or its subfolders) or publish clips from the library. Pull down to refresh.'**
  String get clubIndexEmptyHint;

  /// No description provided for @clubPublicFilterAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get clubPublicFilterAuthor;

  /// No description provided for @clubPublicFilterTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get clubPublicFilterTeam;

  /// No description provided for @clubPublicFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get clubPublicFilterCategory;

  /// No description provided for @clubPublicFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get clubPublicFilterAll;

  /// No description provided for @clubPublicFromTeam.
  ///
  /// In en, this message translates to:
  /// **'Team: {team}'**
  String clubPublicFromTeam(String team);

  /// No description provided for @clubPublicPlay.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get clubPublicPlay;

  /// No description provided for @clubPublicDownload.
  ///
  /// In en, this message translates to:
  /// **'Download to my library'**
  String get clubPublicDownload;

  /// No description provided for @clubPublicInLibrary.
  ///
  /// In en, this message translates to:
  /// **'In your library'**
  String get clubPublicInLibrary;

  /// No description provided for @clubPublicDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get clubPublicDownloading;

  /// No description provided for @clubPublicDownloadDone.
  ///
  /// In en, this message translates to:
  /// **'Clip added to your library'**
  String get clubPublicDownloadDone;

  /// No description provided for @clubPublicSessionName.
  ///
  /// In en, this message translates to:
  /// **'Club library · {team}'**
  String clubPublicSessionName(String team);

  /// No description provided for @clubPublicTemplateName.
  ///
  /// In en, this message translates to:
  /// **'Club public library'**
  String get clubPublicTemplateName;

  /// No description provided for @clubPublicUnpublish.
  ///
  /// In en, this message translates to:
  /// **'Remove from club library'**
  String get clubPublicUnpublish;

  /// No description provided for @clubPublicUnpublishConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{title}\" from the club library? Your colleagues will no longer see it.'**
  String clubPublicUnpublishConfirm(String title);

  /// No description provided for @clubPublicUnpublished.
  ///
  /// In en, this message translates to:
  /// **'Removed from the club library'**
  String get clubPublicUnpublished;

  /// No description provided for @clubPublicRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get clubPublicRetry;

  /// No description provided for @clubPublicRefreshSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count} entries of the folder could not be read.'**
  String clubPublicRefreshSkipped(int count);

  /// No description provided for @clubPublicErrNotLinked.
  ///
  /// In en, this message translates to:
  /// **'The club has no public folder linked on this phone.'**
  String get clubPublicErrNotLinked;

  /// No description provided for @clubPublicErrNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive from Profile to use the club library.'**
  String get clubPublicErrNotConnected;

  /// No description provided for @clubPublicErrNoPermission.
  ///
  /// In en, this message translates to:
  /// **'Your Google account has no permission on the club folder. Ask the administrator to share it with you as an editor.'**
  String get clubPublicErrNoPermission;

  /// No description provided for @clubPublicErrOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to Google Drive. Check your internet and retry.'**
  String get clubPublicErrOffline;

  /// No description provided for @clubPublicErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'The file or folder was not found in Drive. It may have been moved or deleted.'**
  String get clubPublicErrNotFound;

  /// No description provided for @clubPublicErrCorrupted.
  ///
  /// In en, this message translates to:
  /// **'The download does not match the original. Try again.'**
  String get clubPublicErrCorrupted;

  /// No description provided for @clubPublicErrNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only the author or a club administrator can remove this from the club library.'**
  String get clubPublicErrNotAllowed;

  /// No description provided for @clubPublicErrUnknown.
  ///
  /// In en, this message translates to:
  /// **'The operation with Google Drive could not be completed.'**
  String get clubPublicErrUnknown;

  /// No description provided for @clubPublicFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Club public library'**
  String get clubPublicFolderTitle;

  /// No description provided for @clubPublicFolderNotLinked.
  ///
  /// In en, this message translates to:
  /// **'No folder linked'**
  String get clubPublicFolderNotLinked;

  /// No description provided for @clubPublicFolderLinked.
  ///
  /// In en, this message translates to:
  /// **'Folder: {name}'**
  String clubPublicFolderLinked(String name);

  /// No description provided for @clubPublicFolderHowTo.
  ///
  /// In en, this message translates to:
  /// **'The administrator picks or creates a Drive folder, shares it with the coaches\' Google accounts (as editors) and gives them the link or code. Each coach pastes it on their phone to link the same folder.'**
  String get clubPublicFolderHowTo;

  /// No description provided for @clubPublicFolderChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose Drive folder'**
  String get clubPublicFolderChoose;

  /// No description provided for @clubPublicFolderPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Club public folder'**
  String get clubPublicFolderPickerTitle;

  /// No description provided for @clubPublicFolderCreate.
  ///
  /// In en, this message translates to:
  /// **'Create new folder'**
  String get clubPublicFolderCreate;

  /// No description provided for @clubPublicFolderDefaultName.
  ///
  /// In en, this message translates to:
  /// **'{club} · Public library'**
  String clubPublicFolderDefaultName(String club);

  /// No description provided for @clubPublicFolderPaste.
  ///
  /// In en, this message translates to:
  /// **'Link with a link or code'**
  String get clubPublicFolderPaste;

  /// No description provided for @clubPublicFolderPasteLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder link or code'**
  String get clubPublicFolderPasteLabel;

  /// No description provided for @clubPublicFolderLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get clubPublicFolderLinkAction;

  /// No description provided for @clubPublicFolderCode.
  ///
  /// In en, this message translates to:
  /// **'Folder code'**
  String get clubPublicFolderCode;

  /// No description provided for @clubPublicFolderCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get clubPublicFolderCopy;

  /// No description provided for @clubPublicFolderCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get clubPublicFolderCopied;

  /// No description provided for @clubPublicFolderUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink folder'**
  String get clubPublicFolderUnlink;

  /// No description provided for @clubPublicFolderUnlinkConfirm.
  ///
  /// In en, this message translates to:
  /// **'This phone will stop using the club library. What was published stays in Drive.'**
  String get clubPublicFolderUnlinkConfirm;

  /// No description provided for @clubPublicFolderInvalid.
  ///
  /// In en, this message translates to:
  /// **'That is not a recognised Drive folder link or code.'**
  String get clubPublicFolderInvalid;

  /// No description provided for @clubPublicFolderConnectFirst.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive from Profile before linking the folder.'**
  String get clubPublicFolderConnectFirst;

  /// No description provided for @clubPublicFolderLinkedSnack.
  ///
  /// In en, this message translates to:
  /// **'Folder linked: {name}'**
  String clubPublicFolderLinkedSnack(String name);

  /// No description provided for @clubPublicLinkTooltip.
  ///
  /// In en, this message translates to:
  /// **'Club public library'**
  String get clubPublicLinkTooltip;

  /// No description provided for @clubPublicPlayerError.
  ///
  /// In en, this message translates to:
  /// **'The video could not be played.'**
  String get clubPublicPlayerError;

  /// No description provided for @multitagFixUnsaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip with tags from others not saved to the library} other{{count} clips with tags from others not saved to the library}}'**
  String multitagFixUnsaved(int count);

  /// No description provided for @multitagFixRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get multitagFixRetry;

  /// No description provided for @l10nFixCameraInviteViewer.
  ///
  /// In en, this message translates to:
  /// **'Invite a viewer'**
  String get l10nFixCameraInviteViewer;

  /// No description provided for @l10nFixCameraTechPanel.
  ///
  /// In en, this message translates to:
  /// **'Technical panel'**
  String get l10nFixCameraTechPanel;

  /// No description provided for @l10nFixCameraStatusLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get l10nFixCameraStatusLive;

  /// No description provided for @l10nFixCameraStatusReady.
  ///
  /// In en, this message translates to:
  /// **'READY'**
  String get l10nFixCameraStatusReady;

  /// No description provided for @l10nFixCameraStatusStarting.
  ///
  /// In en, this message translates to:
  /// **'STARTING'**
  String get l10nFixCameraStatusStarting;

  /// No description provided for @l10nFixCameraCodeChip.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String l10nFixCameraCodeChip(String code);

  /// No description provided for @l10nFixCameraPowerSaver.
  ///
  /// In en, this message translates to:
  /// **'Power saving mode'**
  String get l10nFixCameraPowerSaver;

  /// No description provided for @l10nFixCameraPowerSaverHint.
  ///
  /// In en, this message translates to:
  /// **'Turns the screen off; the camera keeps streaming'**
  String get l10nFixCameraPowerSaverHint;

  /// No description provided for @l10nFixCameraCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get l10nFixCameraCopyCode;

  /// No description provided for @l10nFixCameraCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get l10nFixCameraCodeCopied;

  /// No description provided for @l10nFixDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get l10nFixDelete;

  /// No description provided for @l10nFixRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get l10nFixRename;

  /// No description provided for @l10nFixRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get l10nFixRemove;

  /// No description provided for @l10nFixLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get l10nFixLoading;

  /// No description provided for @l10nFixMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get l10nFixMoveUp;

  /// No description provided for @l10nFixMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get l10nFixMoveDown;

  /// No description provided for @l10nFixDossierEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your first playlist'**
  String get l10nFixDossierEmptyTitle;

  /// No description provided for @l10nFixDossierEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Gather clips from any session, reorder them, add tactical notes and export them as a single video.'**
  String get l10nFixDossierEmptyBody;

  /// No description provided for @l10nFixDossierSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} clips · {date}'**
  String l10nFixDossierSubtitle(int count, String date);

  /// No description provided for @l10nFixDossierDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get l10nFixDossierDelete;

  /// No description provided for @l10nFixDossierNew.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get l10nFixDossierNew;

  /// No description provided for @l10nFixDossierNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name (opponent, match day, topic…)'**
  String get l10nFixDossierNameHint;

  /// No description provided for @l10nFixDossierDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String l10nFixDossierDeleteTitle(String name);

  /// No description provided for @l10nFixDossierDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Clips are not deleted from the library.'**
  String get l10nFixDossierDeleteBody;

  /// No description provided for @l10nFixDossierNotFound.
  ///
  /// In en, this message translates to:
  /// **'Playlist not found'**
  String get l10nFixDossierNotFound;

  /// No description provided for @l10nFixDossierRename.
  ///
  /// In en, this message translates to:
  /// **'Rename playlist'**
  String get l10nFixDossierRename;

  /// No description provided for @l10nFixDossierAddClips.
  ///
  /// In en, this message translates to:
  /// **'Add clips'**
  String get l10nFixDossierAddClips;

  /// No description provided for @l10nFixDossierIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Intro per session / opponent'**
  String get l10nFixDossierIntroTitle;

  /// No description provided for @l10nFixDossierIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Playlist cover and a slide before each session'**
  String get l10nFixDossierIntroBody;

  /// No description provided for @l10nFixDossierAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add clips with the button below.'**
  String get l10nFixDossierAddHint;

  /// No description provided for @l10nFixDossierClipUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Clip unavailable'**
  String get l10nFixDossierClipUnavailable;

  /// No description provided for @l10nFixDossierNote.
  ///
  /// In en, this message translates to:
  /// **'Tactical note'**
  String get l10nFixDossierNote;

  /// No description provided for @l10nFixDossierNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Shown for 5 s after the clip'**
  String get l10nFixDossierNoteHint;

  /// No description provided for @l10nFixDossierExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get l10nFixDossierExporting;

  /// No description provided for @l10nFixDossierExportVideo.
  ///
  /// In en, this message translates to:
  /// **'Export unified video'**
  String get l10nFixDossierExportVideo;

  /// No description provided for @l10nFixDossierNoGalleryPermission.
  ///
  /// In en, this message translates to:
  /// **'No permission to save to the gallery.'**
  String get l10nFixDossierNoGalleryPermission;

  /// No description provided for @l10nFixDossierClipsGone.
  ///
  /// In en, this message translates to:
  /// **'The playlist clips are no longer in the library.'**
  String get l10nFixDossierClipsGone;

  /// No description provided for @l10nFixDossierCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating the playlist video…'**
  String get l10nFixDossierCreating;

  /// No description provided for @l10nFixDossierExported.
  ///
  /// In en, this message translates to:
  /// **'Playlist exported.'**
  String get l10nFixDossierExported;

  /// No description provided for @l10nFixDossierExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the playlist.'**
  String get l10nFixDossierExportFailed;

  /// No description provided for @l10nFixEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get l10nFixEdit;

  /// No description provided for @l10nFixOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get l10nFixOptions;

  /// No description provided for @l10nFixTeamsNameExists.
  ///
  /// In en, this message translates to:
  /// **'A team with that name already exists.'**
  String get l10nFixTeamsNameExists;

  /// No description provided for @l10nFixTeamsNew.
  ///
  /// In en, this message translates to:
  /// **'New team'**
  String get l10nFixTeamsNew;

  /// No description provided for @l10nFixTeamsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit team'**
  String get l10nFixTeamsEdit;

  /// No description provided for @l10nFixTeamsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete team'**
  String get l10nFixTeamsDelete;

  /// No description provided for @l10nFixTeamsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\", its {players} players and its {exercises} exercises?'**
  String l10nFixTeamsDeleteConfirm(String name, int players, int exercises);

  /// No description provided for @l10nFixTeamsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create team'**
  String get l10nFixTeamsCreate;

  /// No description provided for @l10nFixTeamsOptions.
  ///
  /// In en, this message translates to:
  /// **'Team options'**
  String get l10nFixTeamsOptions;

  /// No description provided for @l10nFixTeamsCreateToStart.
  ///
  /// In en, this message translates to:
  /// **'Create a team to get started'**
  String get l10nFixTeamsCreateToStart;

  /// No description provided for @l10nFixTeamsLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Stored locally on this tablet · No Internet needed'**
  String get l10nFixTeamsLocalOnly;

  /// No description provided for @l10nFixTeamsIntroSaved.
  ///
  /// In en, this message translates to:
  /// **'Intro saved. It will be applied automatically on export.'**
  String get l10nFixTeamsIntroSaved;

  /// No description provided for @l10nFixTeamsIntroNone.
  ///
  /// In en, this message translates to:
  /// **'No intro is configured for {target}.'**
  String l10nFixTeamsIntroNone(String target);

  /// No description provided for @l10nFixTeamsIntroRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove intro'**
  String get l10nFixTeamsIntroRemove;

  /// No description provided for @l10nFixTeamsIntroRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove the intro assigned to {target}? The next available level (team or general) will apply.'**
  String l10nFixTeamsIntroRemoveConfirm(String target);

  /// No description provided for @l10nFixTeamsIntroRemoved.
  ///
  /// In en, this message translates to:
  /// **'Intro removed. The next level in the hierarchy will apply.'**
  String get l10nFixTeamsIntroRemoved;

  /// No description provided for @l10nFixTeamsIntroConfigure.
  ///
  /// In en, this message translates to:
  /// **'Configure intro'**
  String get l10nFixTeamsIntroConfigure;

  /// No description provided for @l10nFixTeamsIntroRemoveAssigned.
  ///
  /// In en, this message translates to:
  /// **'Remove assigned intro'**
  String get l10nFixTeamsIntroRemoveAssigned;

  /// No description provided for @l10nFixTeamsIntroOfTeam.
  ///
  /// In en, this message translates to:
  /// **'Team intro · {name}'**
  String l10nFixTeamsIntroOfTeam(String name);

  /// No description provided for @l10nFixTeamsIntroOfPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player intro · {name}'**
  String l10nFixTeamsIntroOfPlayer(String name);

  /// No description provided for @l10nFixTeamsTheTeam.
  ///
  /// In en, this message translates to:
  /// **'team {name}'**
  String l10nFixTeamsTheTeam(String name);

  /// No description provided for @l10nFixTeamsThePlayer.
  ///
  /// In en, this message translates to:
  /// **'player {name}'**
  String l10nFixTeamsThePlayer(String name);

  /// No description provided for @l10nFixTeamsExerciseCategories.
  ///
  /// In en, this message translates to:
  /// **'Exercise categories'**
  String get l10nFixTeamsExerciseCategories;

  /// No description provided for @l10nFixTeamsPlayerCategories.
  ///
  /// In en, this message translates to:
  /// **'Player categories'**
  String get l10nFixTeamsPlayerCategories;

  /// No description provided for @l10nFixTeamsNoCategories.
  ///
  /// In en, this message translates to:
  /// **'There are no categories yet.'**
  String get l10nFixTeamsNoCategories;

  /// No description provided for @l10nFixTeamsRenameCategory.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get l10nFixTeamsRenameCategory;

  /// No description provided for @l10nFixTeamsCategoryExists.
  ///
  /// In en, this message translates to:
  /// **'A category with that name already exists.'**
  String get l10nFixTeamsCategoryExists;

  /// No description provided for @l10nFixTeamsDeleteCategory.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get l10nFixTeamsDeleteCategory;

  /// No description provided for @l10nFixTeamsDeleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Items in \"{name}\" will be kept as \"No category\".'**
  String l10nFixTeamsDeleteCategoryBody(String name);

  /// No description provided for @l10nFixTeamsNewExerciseCategory.
  ///
  /// In en, this message translates to:
  /// **'New exercise category'**
  String get l10nFixTeamsNewExerciseCategory;

  /// No description provided for @l10nFixTeamsNewPlayerCategory.
  ///
  /// In en, this message translates to:
  /// **'New player category'**
  String get l10nFixTeamsNewPlayerCategory;

  /// No description provided for @l10nFixTeamsCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get l10nFixTeamsCategoryName;

  /// No description provided for @l10nFixTeamsAddCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get l10nFixTeamsAddCategory;

  /// No description provided for @l10nFixTeamsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get l10nFixTeamsCategories;

  /// No description provided for @l10nFixTeamsCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get l10nFixTeamsCategory;

  /// No description provided for @l10nFixTeamsNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get l10nFixTeamsNoCategory;

  /// No description provided for @l10nFixTeamsAddPlayer.
  ///
  /// In en, this message translates to:
  /// **'Add player'**
  String get l10nFixTeamsAddPlayer;

  /// No description provided for @l10nFixTeamsEditPlayer.
  ///
  /// In en, this message translates to:
  /// **'Edit player'**
  String get l10nFixTeamsEditPlayer;

  /// No description provided for @l10nFixTeamsPlayerName.
  ///
  /// In en, this message translates to:
  /// **'Player name'**
  String get l10nFixTeamsPlayerName;

  /// No description provided for @l10nFixTeamsEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get l10nFixTeamsEnterName;

  /// No description provided for @l10nFixTeamsPlayerExists.
  ///
  /// In en, this message translates to:
  /// **'A player with that name already exists'**
  String get l10nFixTeamsPlayerExists;

  /// No description provided for @l10nFixTeamsJerseyLabel.
  ///
  /// In en, this message translates to:
  /// **'Jersey number (0–99)'**
  String get l10nFixTeamsJerseyLabel;

  /// No description provided for @l10nFixTeamsJerseyRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a jersey number between 0 and 99'**
  String get l10nFixTeamsJerseyRange;

  /// No description provided for @l10nFixTeamsJerseyTaken.
  ///
  /// In en, this message translates to:
  /// **'That jersey number is already taken'**
  String get l10nFixTeamsJerseyTaken;

  /// No description provided for @l10nFixTeamsJersey.
  ///
  /// In en, this message translates to:
  /// **'Jersey {number}'**
  String l10nFixTeamsJersey(int number);

  /// No description provided for @l10nFixTeamsDeletePlayer.
  ///
  /// In en, this message translates to:
  /// **'Delete player'**
  String get l10nFixTeamsDeletePlayer;

  /// No description provided for @l10nFixTeamsDeletePlayerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String l10nFixTeamsDeletePlayerConfirm(String name);

  /// No description provided for @l10nFixTeamsAddExercise.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get l10nFixTeamsAddExercise;

  /// No description provided for @l10nFixTeamsEditExercise.
  ///
  /// In en, this message translates to:
  /// **'Edit exercise'**
  String get l10nFixTeamsEditExercise;

  /// No description provided for @l10nFixTeamsExerciseName.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get l10nFixTeamsExerciseName;

  /// No description provided for @l10nFixTeamsExerciseExists.
  ///
  /// In en, this message translates to:
  /// **'An exercise with that name already exists'**
  String get l10nFixTeamsExerciseExists;

  /// No description provided for @l10nFixTeamsDeleteExercise.
  ///
  /// In en, this message translates to:
  /// **'Delete exercise'**
  String get l10nFixTeamsDeleteExercise;

  /// No description provided for @l10nFixTeamsDeleteExerciseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from the catalogue?'**
  String l10nFixTeamsDeleteExerciseConfirm(String name);

  /// No description provided for @l10nFixTeamsTabPlayers.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get l10nFixTeamsTabPlayers;

  /// No description provided for @l10nFixTeamsTabExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get l10nFixTeamsTabExercises;

  /// No description provided for @l10nFixTeamsPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get l10nFixTeamsPlayer;

  /// No description provided for @l10nFixTeamsExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get l10nFixTeamsExercise;

  /// No description provided for @l10nFixTeamsPlayersSummary.
  ///
  /// In en, this message translates to:
  /// **'{total} players · {categorized} categorised'**
  String l10nFixTeamsPlayersSummary(int total, int categorized);

  /// No description provided for @l10nFixTeamsPlayersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add players and organise them by category.'**
  String get l10nFixTeamsPlayersEmpty;

  /// No description provided for @l10nFixTeamsPlayerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 player} other{{count} players}}'**
  String l10nFixTeamsPlayerCount(int count);

  /// No description provided for @l10nFixTeamsNoPlayersInCategory.
  ///
  /// In en, this message translates to:
  /// **'No players in this category'**
  String get l10nFixTeamsNoPlayersInCategory;

  /// No description provided for @l10nFixTeamsExercisesNoTeam.
  ///
  /// In en, this message translates to:
  /// **'Create a team to set up its exercise catalogue.'**
  String get l10nFixTeamsExercisesNoTeam;

  /// No description provided for @l10nFixTeamsExercisesSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} exercises in the catalogue'**
  String l10nFixTeamsExercisesSummary(int count);

  /// No description provided for @l10nFixTeamsExercisesEmpty.
  ///
  /// In en, this message translates to:
  /// **'The catalogue is empty. Add the first exercise.'**
  String get l10nFixTeamsExercisesEmpty;

  /// No description provided for @l10nFixTeamsExerciseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 exercise} other{{count} exercises}}'**
  String l10nFixTeamsExerciseCount(int count);

  /// No description provided for @l10nFixTeamsNoExercisesInCategory.
  ///
  /// In en, this message translates to:
  /// **'No exercises in this category'**
  String get l10nFixTeamsNoExercisesInCategory;

  /// No description provided for @l10nFixYes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get l10nFixYes;

  /// No description provided for @l10nFixProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get l10nFixProfileTitle;

  /// No description provided for @l10nFixProfileDriveNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Google Drive is not configured yet: {error}'**
  String l10nFixProfileDriveNotConfigured(String error);

  /// No description provided for @l10nFixProfilePhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the photo: {error}'**
  String l10nFixProfilePhotoFailed(String error);

  /// No description provided for @l10nFixProfileDriveConnectedAs.
  ///
  /// In en, this message translates to:
  /// **'Google Drive connected as {email}.'**
  String l10nFixProfileDriveConnectedAs(String email);

  /// No description provided for @l10nFixProfileDriveConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to Google Drive: {error}'**
  String l10nFixProfileDriveConnectFailed(String error);

  /// No description provided for @l10nFixProfileDriveDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Google Drive disconnected.'**
  String get l10nFixProfileDriveDisconnected;

  /// No description provided for @l10nFixProfileDisconnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not disconnect: {error}'**
  String l10nFixProfileDisconnectFailed(String error);

  /// No description provided for @l10nFixProfileDefaultFolder.
  ///
  /// In en, this message translates to:
  /// **'Default target folder'**
  String get l10nFixProfileDefaultFolder;

  /// No description provided for @l10nFixProfileDriveOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open Drive: {error}'**
  String l10nFixProfileDriveOpenFailed(String error);

  /// No description provided for @l10nFixProfileIdentityTitle.
  ///
  /// In en, this message translates to:
  /// **'Coach identity'**
  String get l10nFixProfileIdentityTitle;

  /// No description provided for @l10nFixProfileFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get l10nFixProfileFullName;

  /// No description provided for @l10nFixProfileStaffRole.
  ///
  /// In en, this message translates to:
  /// **'Role on the coaching staff'**
  String get l10nFixProfileStaffRole;

  /// No description provided for @l10nFixProfileChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose photo from gallery'**
  String get l10nFixProfileChoosePhoto;

  /// No description provided for @l10nFixProfileUseInitials.
  ///
  /// In en, this message translates to:
  /// **'Use initials'**
  String get l10nFixProfileUseInitials;

  /// No description provided for @l10nFixProfileCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code {code} copied.'**
  String l10nFixProfileCodeCopied(String code);

  /// No description provided for @l10nFixProfileChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get l10nFixProfileChangePhoto;

  /// No description provided for @l10nFixProfileNoName.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get l10nFixProfileNoName;

  /// No description provided for @l10nFixProfileCompleteIdentity.
  ///
  /// In en, this message translates to:
  /// **'Complete your coach identity'**
  String get l10nFixProfileCompleteIdentity;

  /// No description provided for @l10nFixProfileIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get l10nFixProfileIdentity;

  /// No description provided for @l10nFixProfileIdentityFooter.
  ///
  /// In en, this message translates to:
  /// **'Your name and role are used as the default author of the sessions and tags you create.'**
  String get l10nFixProfileIdentityFooter;

  /// No description provided for @l10nFixProfileUndefined.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get l10nFixProfileUndefined;

  /// No description provided for @l10nFixProfileRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get l10nFixProfileRole;

  /// No description provided for @l10nFixProfileAnalystId.
  ///
  /// In en, this message translates to:
  /// **'Analyst ID'**
  String get l10nFixProfileAnalystId;

  /// No description provided for @l10nFixProfileShareCode.
  ///
  /// In en, this message translates to:
  /// **'Share code'**
  String get l10nFixProfileShareCode;

  /// No description provided for @l10nFixProfileActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get l10nFixProfileActivity;

  /// No description provided for @l10nFixProfileActivityFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the activity.'**
  String get l10nFixProfileActivityFailed;

  /// No description provided for @l10nFixProfileSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get l10nFixProfileSessions;

  /// No description provided for @l10nFixProfileClips.
  ///
  /// In en, this message translates to:
  /// **'Clips'**
  String get l10nFixProfileClips;

  /// No description provided for @l10nFixProfilePlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get l10nFixProfilePlaylists;

  /// No description provided for @l10nFixProfileAccountSync.
  ///
  /// In en, this message translates to:
  /// **'Account and sync'**
  String get l10nFixProfileAccountSync;

  /// No description provided for @l10nFixProfileDriveFooter.
  ///
  /// In en, this message translates to:
  /// **'The Drive connection lets you upload videos and training sessions to the folder you choose.'**
  String get l10nFixProfileDriveFooter;

  /// No description provided for @l10nFixProfileDriveConnected.
  ///
  /// In en, this message translates to:
  /// **'Google Drive connected'**
  String get l10nFixProfileDriveConnected;

  /// No description provided for @l10nFixProfileConnectToSync.
  ///
  /// In en, this message translates to:
  /// **'Connect your account to sync'**
  String get l10nFixProfileConnectToSync;

  /// No description provided for @l10nFixProfilePermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get l10nFixProfilePermissions;

  /// No description provided for @l10nFixProfileDriveGranted.
  ///
  /// In en, this message translates to:
  /// **'Drive access granted'**
  String get l10nFixProfileDriveGranted;

  /// No description provided for @l10nFixProfileTargetFolder.
  ///
  /// In en, this message translates to:
  /// **'Target folder'**
  String get l10nFixProfileTargetFolder;

  /// No description provided for @l10nFixProfileDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get l10nFixProfileDisconnect;

  /// No description provided for @l10nFixProfileConnectGoogle.
  ///
  /// In en, this message translates to:
  /// **'Connect with Google'**
  String get l10nFixProfileConnectGoogle;

  /// No description provided for @l10nFixProfileDiagTitle.
  ///
  /// In en, this message translates to:
  /// **'Google connection diagnostics'**
  String get l10nFixProfileDiagTitle;

  /// No description provided for @l10nFixProfileDiagUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Signing data is not available on this platform.\nGOOGLE_SERVER_CLIENT_ID included in this build: {value}'**
  String l10nFixProfileDiagUnavailable(String value);

  /// No description provided for @l10nFixProfileDiagHelp.
  ///
  /// In en, this message translates to:
  /// **'If another person cannot connect, ask them to open this screen on THEIR phone and register THAT SHA-1 fingerprint in the Google Cloud \"Android\" OAuth client (with the indicated package).'**
  String get l10nFixProfileDiagHelp;

  /// No description provided for @l10nFixProfileDiagCopied.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics copied.'**
  String get l10nFixProfileDiagCopied;

  /// No description provided for @l10nFixProfileDiagCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostics'**
  String get l10nFixProfileDiagCopy;

  /// No description provided for @l10nFixConnectBackToMenu.
  ///
  /// In en, this message translates to:
  /// **'Back to menu'**
  String get l10nFixConnectBackToMenu;

  /// No description provided for @l10nFixConnectScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point at the camera\'s QR'**
  String get l10nFixConnectScanHint;

  /// No description provided for @l10nFixConnectScanOrType.
  ///
  /// In en, this message translates to:
  /// **'Scan the camera\'s QR or type its address.'**
  String get l10nFixConnectScanOrType;

  /// No description provided for @l10nFixPermGranted.
  ///
  /// In en, this message translates to:
  /// **'Granted'**
  String get l10nFixPermGranted;

  /// No description provided for @l10nFixPermLimited.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get l10nFixPermLimited;

  /// No description provided for @l10nFixPermDenied.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get l10nFixPermDenied;

  /// No description provided for @l10nFixPermPermanent.
  ///
  /// In en, this message translates to:
  /// **'Permanent'**
  String get l10nFixPermPermanent;

  /// No description provided for @l10nFixPermNotNeeded.
  ///
  /// In en, this message translates to:
  /// **'Not needed'**
  String get l10nFixPermNotNeeded;

  /// No description provided for @l10nFixPermUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get l10nFixPermUnknown;

  /// No description provided for @l10nFixPermCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get l10nFixPermCameraTitle;

  /// No description provided for @l10nFixPermCameraWhy.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code and record as the replay camera.'**
  String get l10nFixPermCameraWhy;

  /// No description provided for @l10nFixPermCameraPath.
  ///
  /// In en, this message translates to:
  /// **'Permissions › Camera'**
  String get l10nFixPermCameraPath;

  /// No description provided for @l10nFixPermMicTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get l10nFixPermMicTitle;

  /// No description provided for @l10nFixPermMicWhy.
  ///
  /// In en, this message translates to:
  /// **'Sound in the full recording and the live video.'**
  String get l10nFixPermMicWhy;

  /// No description provided for @l10nFixPermMicPath.
  ///
  /// In en, this message translates to:
  /// **'Permissions › Microphone'**
  String get l10nFixPermMicPath;

  /// No description provided for @l10nFixPermGalleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage / Gallery'**
  String get l10nFixPermGalleryTitle;

  /// No description provided for @l10nFixPermGalleryWhy.
  ///
  /// In en, this message translates to:
  /// **'Save exported clips and pick intro videos or brand images.'**
  String get l10nFixPermGalleryWhy;

  /// No description provided for @l10nFixPermGalleryPathIos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get l10nFixPermGalleryPathIos;

  /// No description provided for @l10nFixPermGalleryPath.
  ///
  /// In en, this message translates to:
  /// **'Permissions › Photos and videos (or Storage)'**
  String get l10nFixPermGalleryPath;

  /// No description provided for @l10nFixPermNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications / Background'**
  String get l10nFixPermNotifTitle;

  /// No description provided for @l10nFixPermNotifWhy.
  ///
  /// In en, this message translates to:
  /// **'Keep the camera connection alive with the screen off (persistent notice).'**
  String get l10nFixPermNotifWhy;

  /// No description provided for @l10nFixPermNotifPath.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get l10nFixPermNotifPath;

  /// No description provided for @l10nFixPermLanTitle.
  ///
  /// In en, this message translates to:
  /// **'Local network'**
  String get l10nFixPermLanTitle;

  /// No description provided for @l10nFixPermLanWhy.
  ///
  /// In en, this message translates to:
  /// **'Find and connect to the replay camera on your Wi-Fi or hotspot.'**
  String get l10nFixPermLanWhy;

  /// No description provided for @l10nFixPermLanPath.
  ///
  /// In en, this message translates to:
  /// **'Local network'**
  String get l10nFixPermLanPath;

  /// No description provided for @l10nFixPermNoExtraNeeded.
  ///
  /// In en, this message translates to:
  /// **'No additional permission is needed on this device for this feature.'**
  String get l10nFixPermNoExtraNeeded;

  /// No description provided for @l10nFixPermPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'System permissions'**
  String get l10nFixPermPanelTitle;

  /// No description provided for @l10nFixPermPanelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a permission to request it again. If the system no longer allows it, we take you to the app settings.'**
  String get l10nFixPermPanelSubtitle;

  /// No description provided for @l10nFixPermOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get l10nFixPermOpenAppSettings;

  /// No description provided for @l10nFixPermChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking permissions…'**
  String get l10nFixPermChecking;

  /// No description provided for @l10nFixPermAllReady.
  ///
  /// In en, this message translates to:
  /// **'All set: the app has what it needs.'**
  String get l10nFixPermAllReady;

  /// No description provided for @l10nFixPermSomeReady.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} ready. Review the missing ones so you don\'t lose features during a match.'**
  String l10nFixPermSomeReady(int done, int total);

  /// No description provided for @l10nFixPermAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get l10nFixPermAsk;

  /// No description provided for @l10nFixPermSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get l10nFixPermSettings;

  /// No description provided for @l10nFixPermStep1.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Open settings\" to go to the VincereHandball page.'**
  String get l10nFixPermStep1;

  /// No description provided for @l10nFixPermStep2.
  ///
  /// In en, this message translates to:
  /// **'Go to \"{path}\".'**
  String l10nFixPermStep2(String path);

  /// No description provided for @l10nFixPermStep3Blocked.
  ///
  /// In en, this message translates to:
  /// **'Change it to \"Allow\" and return to the app.'**
  String get l10nFixPermStep3Blocked;

  /// No description provided for @l10nFixPermStep3Free.
  ///
  /// In en, this message translates to:
  /// **'Adjust the permission as you prefer and return to the app.'**
  String get l10nFixPermStep3Free;

  /// No description provided for @l10nFixPermBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'The system will no longer show the prompt for this permission, so it must be enabled manually.'**
  String get l10nFixPermBlockedBody;

  /// No description provided for @l10nFixPermCurrentState.
  ///
  /// In en, this message translates to:
  /// **'Current state: {state}. Changes are made from the system settings.'**
  String l10nFixPermCurrentState(String state);

  /// No description provided for @l10nFixPermOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get l10nFixPermOpenSettings;

  /// No description provided for @l10nFixNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get l10nFixNone;

  /// No description provided for @l10nFixQuickTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick tagging'**
  String get l10nFixQuickTagTitle;

  /// No description provided for @l10nFixQuickTagTitleHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Quick tagging · +1 hidden} other{Quick tagging · +{count} hidden}}'**
  String l10nFixQuickTagTitleHidden(int count);

  /// No description provided for @l10nFixQuickTagVisiblePads.
  ///
  /// In en, this message translates to:
  /// **'Visible button pads'**
  String get l10nFixQuickTagVisiblePads;

  /// No description provided for @l10nFixQuickTagConfigure.
  ///
  /// In en, this message translates to:
  /// **'Configure button pad'**
  String get l10nFixQuickTagConfigure;

  /// No description provided for @l10nFixQuickTagNoButtons.
  ///
  /// In en, this message translates to:
  /// **'No buttons. Tap the settings icon to add some.'**
  String get l10nFixQuickTagNoButtons;

  /// No description provided for @l10nFixQuickTagRatingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Rating: {rating}'**
  String l10nFixQuickTagRatingSemantics(String rating);

  /// No description provided for @l10nFixQuickTagTeamTooltip.
  ///
  /// In en, this message translates to:
  /// **'Team: {name}'**
  String l10nFixQuickTagTeamTooltip(String name);

  /// No description provided for @l10nFixQuickTagPlayerSemantics.
  ///
  /// In en, this message translates to:
  /// **'Player {number} {name}'**
  String l10nFixQuickTagPlayerSemantics(int number, String name);

  /// No description provided for @l10nFixQuickTagPinned.
  ///
  /// In en, this message translates to:
  /// **'Player pinned: kept between clips'**
  String get l10nFixQuickTagPinned;

  /// No description provided for @l10nFixQuickTagPin.
  ///
  /// In en, this message translates to:
  /// **'Pin player between clips'**
  String get l10nFixQuickTagPin;

  /// No description provided for @l10nFixQuickTagVisibleHint.
  ///
  /// In en, this message translates to:
  /// **'This view shows up to {limit} at a time (2 in Standard, 3 in Compact, 4 in Tagging only). The others stay enabled for larger views.'**
  String l10nFixQuickTagVisibleHint(int limit);

  /// No description provided for @l10nFixQuickTagButtonCount.
  ///
  /// In en, this message translates to:
  /// **'{count} buttons'**
  String l10nFixQuickTagButtonCount(int count);

  /// No description provided for @l10nFixQuickTagHiddenInView.
  ///
  /// In en, this message translates to:
  /// **'hidden in this view'**
  String get l10nFixQuickTagHiddenInView;

  /// No description provided for @l10nFixQuickTagMinOne.
  ///
  /// In en, this message translates to:
  /// **'At least one button pad must stay active.'**
  String get l10nFixQuickTagMinOne;

  /// No description provided for @l10nFixQuickTagMaxActive.
  ///
  /// In en, this message translates to:
  /// **'Maximum of {max} active button pads.'**
  String l10nFixQuickTagMaxActive(int max);

  /// No description provided for @l10nFixQuickTagEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick tagging button pads'**
  String get l10nFixQuickTagEditorTitle;

  /// No description provided for @l10nFixQuickTagEditorHint.
  ///
  /// In en, this message translates to:
  /// **'Each button saves a clip with its duration and applies its tag.'**
  String get l10nFixQuickTagEditorHint;

  /// No description provided for @l10nFixQuickTagAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add button'**
  String get l10nFixQuickTagAddButton;

  /// No description provided for @l10nFixQuickTagRating.
  ///
  /// In en, this message translates to:
  /// **'Quick rating'**
  String get l10nFixQuickTagRating;

  /// No description provided for @l10nFixQuickTagRatingHint.
  ///
  /// In en, this message translates to:
  /// **'Positive, Negative or Favorite for the next play'**
  String get l10nFixQuickTagRatingHint;

  /// No description provided for @l10nFixQuickTagPlayers.
  ///
  /// In en, this message translates to:
  /// **'Player row'**
  String get l10nFixQuickTagPlayers;

  /// No description provided for @l10nFixQuickTagPlayersHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a jersey number, then the action: the clip gets player and tag'**
  String get l10nFixQuickTagPlayersHint;

  /// No description provided for @l10nFixQuickTagKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get l10nFixQuickTagKeyboard;

  /// No description provided for @l10nFixQuickTagKeyboardHint.
  ///
  /// In en, this message translates to:
  /// **'Physical keys on tablet or computer'**
  String get l10nFixQuickTagKeyboardHint;

  /// No description provided for @l10nFixQuickTagDefaultKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Regular \"Save\" key'**
  String get l10nFixQuickTagDefaultKeyLabel;

  /// No description provided for @l10nFixQuickTagKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get l10nFixQuickTagKey;

  /// No description provided for @l10nFixQuickTagSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get l10nFixQuickTagSpace;

  /// No description provided for @l10nFixQuickTagPadColor.
  ///
  /// In en, this message translates to:
  /// **'Button pad colour'**
  String get l10nFixQuickTagPadColor;

  /// No description provided for @l10nFixQuickTagDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration: {seconds} s'**
  String l10nFixQuickTagDuration(int seconds);

  /// No description provided for @l10nFixQuickTagTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get l10nFixQuickTagTag;

  /// No description provided for @l10nFixQuickTagNoTag.
  ///
  /// In en, this message translates to:
  /// **'No tag'**
  String get l10nFixQuickTagNoTag;

  /// No description provided for @l10nFixQuickTagTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates by category'**
  String get l10nFixQuickTagTemplates;

  /// No description provided for @l10nFixQuickTagTemplatesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a template to load it into \"My pad\" and edit it; save it with the same name to update it. To see several at once use the console\'s visible pads icon.'**
  String get l10nFixQuickTagTemplatesHint;

  /// No description provided for @l10nFixQuickTagSaveAsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save pad as template'**
  String get l10nFixQuickTagSaveAsTemplate;

  /// No description provided for @l10nFixQuickTagSaveTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save template'**
  String get l10nFixQuickTagSaveTemplate;

  /// No description provided for @l10nFixYtLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'YouTube live'**
  String get l10nFixYtLiveTitle;

  /// No description provided for @l10nFixYtFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Finished YouTube video'**
  String get l10nFixYtFinishedTitle;

  /// No description provided for @l10nFixYtFinishedDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'YouTube video'**
  String get l10nFixYtFinishedDefaultTitle;

  /// No description provided for @l10nFixYtSectionLiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Connect to a live stream and save plays while it is broadcast.'**
  String get l10nFixYtSectionLiveDesc;

  /// No description provided for @l10nFixYtSectionFinishedDesc.
  ///
  /// In en, this message translates to:
  /// **'Enter a video URL, review it at different speeds and create tagged cuts.'**
  String get l10nFixYtSectionFinishedDesc;

  /// No description provided for @l10nFixYtLiveInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The live stream was interrupted.'**
  String get l10nFixYtLiveInterrupted;

  /// No description provided for @l10nFixYtInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'Paste a valid YouTube link.'**
  String get l10nFixYtInvalidLink;

  /// No description provided for @l10nFixYtConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the live stream.'**
  String get l10nFixYtConnectFailed;

  /// No description provided for @l10nFixYtClipSaved.
  ///
  /// In en, this message translates to:
  /// **'{label} saved to the library.'**
  String l10nFixYtClipSaved(String label);

  /// No description provided for @l10nFixYtClipSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the clip: {error}'**
  String l10nFixYtClipSaveFailed(String error);

  /// No description provided for @l10nFixYtStopManualFirst.
  ///
  /// In en, this message translates to:
  /// **'Stop the manual clip before leaving.'**
  String get l10nFixYtStopManualFirst;

  /// No description provided for @l10nFixYtWaitClipSaving.
  ///
  /// In en, this message translates to:
  /// **'Wait until the clip has finished saving.'**
  String get l10nFixYtWaitClipSaving;

  /// No description provided for @l10nFixYtEditTemplateTags.
  ///
  /// In en, this message translates to:
  /// **'Edit template tags'**
  String get l10nFixYtEditTemplateTags;

  /// No description provided for @l10nFixYtChangeSessionOrTemplate.
  ///
  /// In en, this message translates to:
  /// **'Change session or template'**
  String get l10nFixYtChangeSessionOrTemplate;

  /// No description provided for @l10nFixYtChangeSession.
  ///
  /// In en, this message translates to:
  /// **'Change session'**
  String get l10nFixYtChangeSession;

  /// No description provided for @l10nFixYtSecondsLabel.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds'**
  String l10nFixYtSecondsLabel(int seconds);

  /// No description provided for @l10nFixYtManualClip.
  ///
  /// In en, this message translates to:
  /// **'Manual clip'**
  String get l10nFixYtManualClip;

  /// No description provided for @l10nFixYtConnectIntro.
  ///
  /// In en, this message translates to:
  /// **'Connect an AutomaticTV live stream to analyse and cut plays from VincereHandball.'**
  String get l10nFixYtConnectIntro;

  /// No description provided for @l10nFixYtVideoSource.
  ///
  /// In en, this message translates to:
  /// **'Video source'**
  String get l10nFixYtVideoSource;

  /// No description provided for @l10nFixYtLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'YouTube link'**
  String get l10nFixYtLinkLabel;

  /// No description provided for @l10nFixYtCropZone.
  ///
  /// In en, this message translates to:
  /// **'Image area you want to capture'**
  String get l10nFixYtCropZone;

  /// No description provided for @l10nFixYtCropFull.
  ///
  /// In en, this message translates to:
  /// **'Full image'**
  String get l10nFixYtCropFull;

  /// No description provided for @l10nFixYtCropTopLeft.
  ///
  /// In en, this message translates to:
  /// **'Left court (top left)'**
  String get l10nFixYtCropTopLeft;

  /// No description provided for @l10nFixYtCropTopRight.
  ///
  /// In en, this message translates to:
  /// **'Right court (top right)'**
  String get l10nFixYtCropTopRight;

  /// No description provided for @l10nFixYtCropBottom.
  ///
  /// In en, this message translates to:
  /// **'Panoramic (bottom)'**
  String get l10nFixYtCropBottom;

  /// No description provided for @l10nFixYtCropHint.
  ///
  /// In en, this message translates to:
  /// **'The chosen crop applies to the preview and to the video saved to the library.'**
  String get l10nFixYtCropHint;

  /// No description provided for @l10nFixYtConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to YouTube…'**
  String get l10nFixYtConnecting;

  /// No description provided for @l10nFixYtConnectLive.
  ///
  /// In en, this message translates to:
  /// **'Connect to live stream'**
  String get l10nFixYtConnectLive;

  /// No description provided for @l10nFixYtRecentLives.
  ///
  /// In en, this message translates to:
  /// **'Recent live streams'**
  String get l10nFixYtRecentLives;

  /// No description provided for @l10nFixYtClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get l10nFixYtClearHistory;

  /// No description provided for @l10nFixYtLiveNote.
  ///
  /// In en, this message translates to:
  /// **'The tablet gets the video directly from YouTube. It does not need the AutomaticTV IP or an extra computer. Saved clips contain video without an audio track.'**
  String get l10nFixYtLiveNote;

  /// No description provided for @l10nFixYtInvalidUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid YouTube URL.'**
  String get l10nFixYtInvalidUrl;

  /// No description provided for @l10nFixYtDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download the video.'**
  String get l10nFixYtDownloadFailed;

  /// No description provided for @l10nFixYtMinSelection.
  ///
  /// In en, this message translates to:
  /// **'Select a segment of at least 0.3 seconds.'**
  String get l10nFixYtMinSelection;

  /// No description provided for @l10nFixYtCutSaved.
  ///
  /// In en, this message translates to:
  /// **'Cut saved to a new library session.'**
  String get l10nFixYtCutSaved;

  /// No description provided for @l10nFixYtCutSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the cut: {error}'**
  String l10nFixYtCutSaveFailed(String error);

  /// No description provided for @l10nFixYtWaitCutSaving.
  ///
  /// In en, this message translates to:
  /// **'Wait until the cut has finished saving.'**
  String get l10nFixYtWaitCutSaving;

  /// No description provided for @l10nFixYtPasteUrl.
  ///
  /// In en, this message translates to:
  /// **'Paste the URL of a YouTube video that has already ended.'**
  String get l10nFixYtPasteUrl;

  /// No description provided for @l10nFixYtVideoUrl.
  ///
  /// In en, this message translates to:
  /// **'Video URL'**
  String get l10nFixYtVideoUrl;

  /// No description provided for @l10nFixYtRecentVideos.
  ///
  /// In en, this message translates to:
  /// **'Recent videos'**
  String get l10nFixYtRecentVideos;

  /// No description provided for @l10nFixYtDownloadProgress.
  ///
  /// In en, this message translates to:
  /// **'Download {percent}%'**
  String l10nFixYtDownloadProgress(String percent);

  /// No description provided for @l10nFixYtDownloadEta.
  ///
  /// In en, this message translates to:
  /// **' · about {seconds}s left'**
  String l10nFixYtDownloadEta(int seconds);

  /// No description provided for @l10nFixYtDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading video…'**
  String get l10nFixYtDownloading;

  /// No description provided for @l10nFixYtLoadVideo.
  ///
  /// In en, this message translates to:
  /// **'Load video'**
  String get l10nFixYtLoadVideo;

  /// No description provided for @l10nFixYtDownloadNote.
  ///
  /// In en, this message translates to:
  /// **'The video is downloaded temporarily to the device. Only the cuts you save are added to the library.'**
  String get l10nFixYtDownloadNote;

  /// No description provided for @l10nFixYtSession.
  ///
  /// In en, this message translates to:
  /// **'Session: {name}'**
  String l10nFixYtSession(String name);

  /// No description provided for @l10nFixYtBack10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get l10nFixYtBack10;

  /// No description provided for @l10nFixYtForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get l10nFixYtForward10;

  /// No description provided for @l10nFixYtSelectCut.
  ///
  /// In en, this message translates to:
  /// **'Select the cut'**
  String get l10nFixYtSelectCut;

  /// No description provided for @l10nFixYtStartAt.
  ///
  /// In en, this message translates to:
  /// **'Start {time}'**
  String l10nFixYtStartAt(String time);

  /// No description provided for @l10nFixYtEndAt.
  ///
  /// In en, this message translates to:
  /// **'End {time}'**
  String l10nFixYtEndAt(String time);

  /// No description provided for @l10nFixYtMarkStart.
  ///
  /// In en, this message translates to:
  /// **'Mark start here'**
  String get l10nFixYtMarkStart;

  /// No description provided for @l10nFixYtMarkEnd.
  ///
  /// In en, this message translates to:
  /// **'Mark end here'**
  String get l10nFixYtMarkEnd;

  /// No description provided for @l10nFixYtNoTeam.
  ///
  /// In en, this message translates to:
  /// **'No team'**
  String get l10nFixYtNoTeam;

  /// No description provided for @l10nFixYtTagTemplate.
  ///
  /// In en, this message translates to:
  /// **'Tag template'**
  String get l10nFixYtTagTemplate;

  /// No description provided for @l10nFixYtSelectPreset.
  ///
  /// In en, this message translates to:
  /// **'Select preset'**
  String get l10nFixYtSelectPreset;

  /// No description provided for @l10nFixYtSavingCut.
  ///
  /// In en, this message translates to:
  /// **'Saving cut…'**
  String get l10nFixYtSavingCut;

  /// No description provided for @l10nFixYtSaveCut.
  ///
  /// In en, this message translates to:
  /// **'Save cut to the library'**
  String get l10nFixYtSaveCut;

  /// No description provided for @l10nFixYtLoadAnother.
  ///
  /// In en, this message translates to:
  /// **'Load another video'**
  String get l10nFixYtLoadAnother;

  /// No description provided for @viewerLayoutSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get viewerLayoutSave;

  /// No description provided for @clubCloudBuffering.
  ///
  /// In en, this message translates to:
  /// **'Loading video…'**
  String get clubCloudBuffering;

  /// No description provided for @clubCloudReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Renewing the Google session…'**
  String get clubCloudReconnecting;

  /// No description provided for @clubCloudPlayerOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. You need internet to watch this clip; save it to your library to watch it offline.'**
  String get clubCloudPlayerOffline;

  /// No description provided for @clubCloudSaveToLibrary.
  ///
  /// In en, this message translates to:
  /// **'Save to my library'**
  String get clubCloudSaveToLibrary;

  /// No description provided for @clubCloudThumbnailOf.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail of {title}'**
  String clubCloudThumbnailOf(String title);

  /// No description provided for @toolbarMore.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get toolbarMore;

  /// No description provided for @toolbarClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get toolbarClearSelection;

  /// No description provided for @toolbarExportData.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get toolbarExportData;

  /// No description provided for @toolbarSearchCollections.
  ///
  /// In en, this message translates to:
  /// **'Search collections'**
  String get toolbarSearchCollections;

  /// No description provided for @clubTreeRoot.
  ///
  /// In en, this message translates to:
  /// **'Club'**
  String get clubTreeRoot;

  /// No description provided for @clubTreeBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get clubTreeBack;

  /// No description provided for @clubTreeLoose.
  ///
  /// In en, this message translates to:
  /// **'Loose clips'**
  String get clubTreeLoose;

  /// No description provided for @clubTreeKindSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get clubTreeKindSession;

  /// No description provided for @clubTreeKindCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get clubTreeKindCollection;

  /// No description provided for @clubTreeLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest: {date}'**
  String clubTreeLatest(String date);

  /// No description provided for @clubTreeBy.
  ///
  /// In en, this message translates to:
  /// **'By {names}'**
  String clubTreeBy(String names);

  /// No description provided for @clubTreeCloudOnly.
  ///
  /// In en, this message translates to:
  /// **'Cloud only'**
  String get clubTreeCloudOnly;

  /// No description provided for @clubTreeSavedCount.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {total} saved'**
  String clubTreeSavedCount(int saved, int total);

  /// No description provided for @clubTreeAllSaved.
  ///
  /// In en, this message translates to:
  /// **'All saved'**
  String get clubTreeAllSaved;

  /// No description provided for @clubTreeSaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Save all to my library'**
  String get clubTreeSaveGroup;

  /// No description provided for @clubTreeSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Save 1 clip to your library?} other{Save {count} clips to your library?}}'**
  String clubTreeSaveTitle(int count);

  /// No description provided for @clubTreeSaveMessage.
  ///
  /// In en, this message translates to:
  /// **'Download size: {size}. The clips are stored on this phone and you can watch them without a connection afterwards. Nothing is downloaded until you confirm.'**
  String clubTreeSaveMessage(String size);

  /// No description provided for @clubTreeSizeUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get clubTreeSizeUnknown;

  /// No description provided for @clubTreeSizeAtLeast.
  ///
  /// In en, this message translates to:
  /// **'at least {size}'**
  String clubTreeSizeAtLeast(String size);

  /// No description provided for @clubTreeSaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get clubTreeSaveConfirm;

  /// No description provided for @clubTreeSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving {done} of {total}…'**
  String clubTreeSaving(int done, int total);

  /// No description provided for @clubTreeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get clubTreeStop;

  /// No description provided for @clubTreeSaveDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip saved to your library} other{{count} clips saved to your library}}'**
  String clubTreeSaveDone(int count);

  /// No description provided for @clubTreeSavePartial.
  ///
  /// In en, this message translates to:
  /// **'Saved {ok}; {failed} failed. {reason}'**
  String clubTreeSavePartial(int ok, int failed, String reason);

  /// No description provided for @clubTreeSaveStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped after saving {ok}.'**
  String clubTreeSaveStopped(int ok);

  /// No description provided for @clubTreeNothingToSave.
  ///
  /// In en, this message translates to:
  /// **'Everything here is already in your library.'**
  String get clubTreeNothingToSave;

  /// No description provided for @clubTreeOfflinePlay.
  ///
  /// In en, this message translates to:
  /// **'No connection. This clip is only in the cloud: save it while online to watch it offline.'**
  String get clubTreeOfflinePlay;

  /// No description provided for @clubTreeOfflineCached.
  ///
  /// In en, this message translates to:
  /// **'Showing what was last synced.'**
  String get clubTreeOfflineCached;

  /// No description provided for @clubTreeLastSync.
  ///
  /// In en, this message translates to:
  /// **'Last sync: {when}'**
  String clubTreeLastSync(String when);

  /// No description provided for @clubTreeAgoNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get clubTreeAgoNow;

  /// No description provided for @clubTreeAgoMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 min ago} other{{count} min ago}}'**
  String clubTreeAgoMinutes(int count);

  /// No description provided for @clubTreeAgoHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String clubTreeAgoHours(int count);

  /// No description provided for @clubTreeAgoDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String clubTreeAgoDays(int count);

  /// No description provided for @clubTreeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search club library'**
  String get clubTreeSearch;

  /// No description provided for @clubTreeResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get clubTreeResults;

  /// No description provided for @clubTreeClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clubTreeClearFilters;

  /// No description provided for @clubTreeLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the club library'**
  String get clubTreeLoadError;

  /// No description provided for @viewerAuditExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting the clip… this can take a few minutes.'**
  String get viewerAuditExporting;

  /// No description provided for @viewerAuditExportTimeout.
  ///
  /// In en, this message translates to:
  /// **'The export took too long and was abandoned. Try a shorter trim or fewer effects.'**
  String get viewerAuditExportTimeout;

  /// No description provided for @viewerAuditLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave while exporting?'**
  String get viewerAuditLeaveTitle;

  /// No description provided for @viewerAuditLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'The export cannot be cancelled: it will keep running in the background, but its result will be discarded and no clip will be saved.'**
  String get viewerAuditLeaveBody;

  /// No description provided for @viewerAuditLeaveStay.
  ///
  /// In en, this message translates to:
  /// **'Keep waiting'**
  String get viewerAuditLeaveStay;

  /// No description provided for @viewerAuditLeaveExit.
  ///
  /// In en, this message translates to:
  /// **'Leave and discard'**
  String get viewerAuditLeaveExit;

  /// No description provided for @viewerAuditNoSource.
  ///
  /// In en, this message translates to:
  /// **'This clip has no local file that can be edited.'**
  String get viewerAuditNoSource;

  /// No description provided for @viewerExportPlayerReleased.
  ///
  /// In en, this message translates to:
  /// **'Preview paused while exporting'**
  String get viewerExportPlayerReleased;

  /// No description provided for @viewerExportRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reopen the preview: {detail}'**
  String viewerExportRestoreFailed(String detail);

  /// No description provided for @viewerExportRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get viewerExportRetry;

  /// No description provided for @clubLayoutNoTeamAccess.
  ///
  /// In en, this message translates to:
  /// **'No access to {team}. Ask the club administrator to share its Drive folder with you.'**
  String clubLayoutNoTeamAccess(String team);

  /// No description provided for @clubLayoutNoTeamAccessGeneric.
  ///
  /// In en, this message translates to:
  /// **'No access to this team'**
  String get clubLayoutNoTeamAccessGeneric;

  /// No description provided for @clubLayoutPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare structure'**
  String get clubLayoutPrepare;

  /// No description provided for @clubLayoutPrepareDone.
  ///
  /// In en, this message translates to:
  /// **'Folders ready for {count} teams'**
  String clubLayoutPrepareDone(int count);

  /// No description provided for @clubScopeMine.
  ///
  /// In en, this message translates to:
  /// **'My teams'**
  String get clubScopeMine;

  /// No description provided for @clubScopeClub.
  ///
  /// In en, this message translates to:
  /// **'Club'**
  String get clubScopeClub;

  /// No description provided for @clubScopeResources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get clubScopeResources;

  /// No description provided for @clubScopeCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get clubScopeCollections;

  /// No description provided for @clubScopeAllTeams.
  ///
  /// In en, this message translates to:
  /// **'All teams'**
  String get clubScopeAllTeams;

  /// No description provided for @clubScopeTeamFilter.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get clubScopeTeamFilter;

  /// No description provided for @clubScopeEmptyMine.
  ///
  /// In en, this message translates to:
  /// **'Nothing shared for your teams yet'**
  String get clubScopeEmptyMine;

  /// No description provided for @clubScopeEmptyClub.
  ///
  /// In en, this message translates to:
  /// **'Nothing shared with the whole club yet'**
  String get clubScopeEmptyClub;

  /// No description provided for @clubScopeEmptyResources.
  ///
  /// In en, this message translates to:
  /// **'No general resources yet'**
  String get clubScopeEmptyResources;

  /// No description provided for @clubScopeEmptyTeam.
  ///
  /// In en, this message translates to:
  /// **'Nothing shared for {team} yet'**
  String clubScopeEmptyTeam(String team);

  /// No description provided for @clubScopeEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Share a clip, a session or a collection and it will show up here.'**
  String get clubScopeEmptyHint;

  /// No description provided for @clubScopeResourcesHelp.
  ///
  /// In en, this message translates to:
  /// **'Add PDFs, Google Docs and images by placing them in the Recursos_y_Metodologia folder in Drive; the app only uploads videos.'**
  String get clubScopeResourcesHelp;

  /// No description provided for @clubScopeItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String clubScopeItems(int count);

  /// No description provided for @clubKindAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get clubKindAll;

  /// No description provided for @clubKindVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get clubKindVideo;

  /// No description provided for @clubKindDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get clubKindDocument;

  /// No description provided for @clubKindImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get clubKindImage;

  /// No description provided for @clubDocsTitle.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get clubDocsTitle;

  /// No description provided for @clubDocsLink.
  ///
  /// In en, this message translates to:
  /// **'Link document'**
  String get clubDocsLink;

  /// No description provided for @clubDocsUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get clubDocsUnlink;

  /// No description provided for @clubDocsPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a document'**
  String get clubDocsPickTitle;

  /// No description provided for @clubDocsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search documents'**
  String get clubDocsSearch;

  /// No description provided for @clubDocsNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching documents'**
  String get clubDocsNoMatches;

  /// No description provided for @clubDocsNone.
  ///
  /// In en, this message translates to:
  /// **'No linked documents'**
  String get clubDocsNone;

  /// No description provided for @clubDocsNoneAvailable.
  ///
  /// In en, this message translates to:
  /// **'No documents left to link. Place the PDF or document in the club Drive folder and refresh the library.'**
  String get clubDocsNoneAvailable;

  /// No description provided for @clubDocsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open in Drive'**
  String get clubDocsOpen;

  /// No description provided for @clubDocsOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the document'**
  String get clubDocsOpenFailed;

  /// No description provided for @clubDocsLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked videos and sessions'**
  String get clubDocsLinked;

  /// No description provided for @clubDocsLinkedNone.
  ///
  /// In en, this message translates to:
  /// **'No linked videos or sessions'**
  String get clubDocsLinkedNone;

  /// No description provided for @clubDocsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device'**
  String get clubDocsUnavailable;

  /// No description provided for @clubDocsSessionNotPublished.
  ///
  /// In en, this message translates to:
  /// **'Publish the session to link documents your club can see'**
  String get clubDocsSessionNotPublished;

  /// No description provided for @clubDocsSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get clubDocsSession;

  /// No description provided for @clubShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share with'**
  String get clubShareTitle;

  /// No description provided for @clubShareMyTeam.
  ///
  /// In en, this message translates to:
  /// **'My team: {team}'**
  String clubShareMyTeam(String team);

  /// No description provided for @clubShareOtherTeam.
  ///
  /// In en, this message translates to:
  /// **'Another of my teams'**
  String get clubShareOtherTeam;

  /// No description provided for @clubShareWholeClub.
  ///
  /// In en, this message translates to:
  /// **'Whole club'**
  String get clubShareWholeClub;

  /// No description provided for @clubShareResources.
  ///
  /// In en, this message translates to:
  /// **'General resources'**
  String get clubShareResources;

  /// No description provided for @clubShareCategory.
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get clubShareCategory;

  /// No description provided for @clubShareNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get clubShareNoCategory;

  /// No description provided for @clubShareVideosOnly.
  ///
  /// In en, this message translates to:
  /// **'Only videos are shared. Real permissions depend on how each folder is shared in Drive.'**
  String get clubShareVideosOnly;

  /// No description provided for @clubImportCopyAction.
  ///
  /// In en, this message translates to:
  /// **'Import a copy to edit'**
  String get clubImportCopyAction;

  /// No description provided for @clubImportCopyProgress.
  ///
  /// In en, this message translates to:
  /// **'Importing an editable copy…'**
  String get clubImportCopyProgress;

  /// No description provided for @clubImportCopyDone.
  ///
  /// In en, this message translates to:
  /// **'Editable copy added to your library. The original is untouched.'**
  String get clubImportCopyDone;

  /// No description provided for @clubImportCopyOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get clubImportCopyOpen;

  /// No description provided for @clubImportCopySession.
  ///
  /// In en, this message translates to:
  /// **'Editable copies · {team}'**
  String clubImportCopySession(String team);

  /// No description provided for @clubImportCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import the copy. {reason}'**
  String clubImportCopyFailed(String reason);

  /// No description provided for @clubLayoutPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing folders: {done} of {total}'**
  String clubLayoutPreparing(int done, int total);

  /// No description provided for @clubLayoutPreparePartial.
  ///
  /// In en, this message translates to:
  /// **'{ok} teams ready; failed: {teams}. {reason}'**
  String clubLayoutPreparePartial(int ok, String teams, String reason);

  /// No description provided for @clubLayoutNoAccessWarning.
  ///
  /// In en, this message translates to:
  /// **'No access to: {teams}. Ask the administrator to share those Drive folders.'**
  String clubLayoutNoAccessWarning(String teams);

  /// No description provided for @clubLayoutPermissionsNote.
  ///
  /// In en, this message translates to:
  /// **'App permissions only shape the interface. To isolate teams, share each Drive folder only with the people who should see it.'**
  String get clubLayoutPermissionsNote;

  /// No description provided for @webShellPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Not available on the web yet'**
  String get webShellPendingTitle;

  /// No description provided for @webShellLibraryPending.
  ///
  /// In en, this message translates to:
  /// **'The library and collections are coming to the browser soon. For now, use them in the mobile app.'**
  String get webShellLibraryPending;

  /// No description provided for @webShellYoutubePending.
  ///
  /// In en, this message translates to:
  /// **'Marking YouTube videos in the browser is coming soon.'**
  String get webShellYoutubePending;

  /// No description provided for @webShellYoutubeDescription.
  ///
  /// In en, this message translates to:
  /// **'Mark moments of YouTube videos.'**
  String get webShellYoutubeDescription;

  /// No description provided for @webShellCloudPending.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is coming to the web soon.'**
  String get webShellCloudPending;

  /// No description provided for @webShellBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get webShellBackHome;

  /// No description provided for @webConnectNav.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get webConnectNav;

  /// No description provided for @webConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to a camera or session'**
  String get webConnectTitle;

  /// No description provided for @webConnectDescription.
  ///
  /// In en, this message translates to:
  /// **'Connect over the internet with the camera\'s code or link.'**
  String get webConnectDescription;

  /// No description provided for @webConnectIntro.
  ///
  /// In en, this message translates to:
  /// **'The browser connects over the internet. Turn on remote access on the camera, then enter its code.'**
  String get webConnectIntro;

  /// No description provided for @webConnectCodeSubmit.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get webConnectCodeSubmit;

  /// No description provided for @webConnectOrLink.
  ///
  /// In en, this message translates to:
  /// **'Or paste its link'**
  String get webConnectOrLink;

  /// No description provided for @webConnectLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Camera link'**
  String get webConnectLinkLabel;

  /// No description provided for @webConnectLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the link of the camera\'s QR code'**
  String get webConnectLinkHint;

  /// No description provided for @webConnectLinkSubmit.
  ///
  /// In en, this message translates to:
  /// **'Open link'**
  String get webConnectLinkSubmit;

  /// No description provided for @webConnectLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'That text is not a camera link.'**
  String get webConnectLinkInvalid;

  /// No description provided for @webConnectLinkNoRemote.
  ///
  /// In en, this message translates to:
  /// **'That link has no remote access. Turn it on in the camera and copy the link again.'**
  String get webConnectLinkNoRemote;

  /// No description provided for @webConnectNoRelay.
  ///
  /// In en, this message translates to:
  /// **'This web version has no relay server configured, so the code alone cannot connect. Paste the camera\'s full link (with remote access on).'**
  String get webConnectNoRelay;

  /// No description provided for @cloudAccountNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'This build does not include Google sign-in.'**
  String get cloudAccountNotConfigured;

  /// No description provided for @cloudAccountDriveAppFiles.
  ///
  /// In en, this message translates to:
  /// **'Access to the files VincereHandball creates'**
  String get cloudAccountDriveAppFiles;

  /// No description provided for @cloudAccountDriveFull.
  ///
  /// In en, this message translates to:
  /// **'Full Drive access (club and import)'**
  String get cloudAccountDriveFull;

  /// No description provided for @cloudAccountNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Google Drive is not allowed yet'**
  String get cloudAccountNeedsPermission;

  /// No description provided for @cloudAccountNeedsPermissionDetail.
  ///
  /// In en, this message translates to:
  /// **'The app will only see the files it creates.'**
  String get cloudAccountNeedsPermissionDetail;

  /// No description provided for @cloudAccountPaused.
  ///
  /// In en, this message translates to:
  /// **'Sync paused'**
  String get cloudAccountPaused;

  /// No description provided for @cloudAccountPausedDetail.
  ///
  /// In en, this message translates to:
  /// **'Google needs you to confirm the permission again.'**
  String get cloudAccountPausedDetail;

  /// No description provided for @cloudAuthAllowDrive.
  ///
  /// In en, this message translates to:
  /// **'Allow Drive'**
  String get cloudAuthAllowDrive;

  /// No description provided for @cloudAuthResume.
  ///
  /// In en, this message translates to:
  /// **'Resume sync'**
  String get cloudAuthResume;

  /// No description provided for @cloudAuthAllowFullDrive.
  ///
  /// In en, this message translates to:
  /// **'Allow full Drive access'**
  String get cloudAuthAllowFullDrive;

  /// No description provided for @cloudAuthFullDriveExplain.
  ///
  /// In en, this message translates to:
  /// **'Browsing your folders needs full Drive access.'**
  String get cloudAuthFullDriveExplain;

  /// No description provided for @cloudAuthSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get cloudAuthSignOut;

  /// No description provided for @cloudAuthSignedOutDone.
  ///
  /// In en, this message translates to:
  /// **'Signed out of Google.'**
  String get cloudAuthSignedOutDone;

  /// No description provided for @cloudErrCanceled.
  ///
  /// In en, this message translates to:
  /// **'You closed the Google window before finishing.'**
  String get cloudErrCanceled;

  /// No description provided for @cloudErrPopupBlocked.
  ///
  /// In en, this message translates to:
  /// **'The browser blocked the Google window. Allow pop-ups for this page and try again.'**
  String get cloudErrPopupBlocked;

  /// No description provided for @cloudErrAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'Google denied access. Check that your account is allowed to test the app.'**
  String get cloudErrAccessDenied;

  /// No description provided for @cloudErrAccountMismatch.
  ///
  /// In en, this message translates to:
  /// **'You picked {email}. To switch accounts, sign out first.'**
  String cloudErrAccountMismatch(String email);

  /// No description provided for @cloudErrUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google could not be loaded. Check your internet connection.'**
  String get cloudErrUnavailable;

  /// No description provided for @cloudErrNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is not configured in this build.'**
  String get cloudErrNotConfigured;

  /// No description provided for @cloudErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Google could not complete this. {detail}'**
  String cloudErrFailed(String detail);

  /// No description provided for @webYtLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'YouTube link'**
  String get webYtLinkLabel;

  /// No description provided for @webYtLoad.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get webYtLoad;

  /// No description provided for @webYtInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'That is not a YouTube video link.'**
  String get webYtInvalidLink;

  /// No description provided for @webYtIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark moments of a video'**
  String get webYtIntroTitle;

  /// No description provided for @webYtIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Paste the link of a match or training session. Only the marks are saved: the video is not downloaded or cut.'**
  String get webYtIntroBody;

  /// No description provided for @webYtBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get webYtBefore;

  /// No description provided for @webYtAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get webYtAfter;

  /// No description provided for @webYtSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String webYtSeconds(int seconds);

  /// No description provided for @webYtTagSet.
  ///
  /// In en, this message translates to:
  /// **'Tag folder'**
  String get webYtTagSet;

  /// No description provided for @webYtMark.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get webYtMark;

  /// No description provided for @webYtMarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get webYtMarksTitle;

  /// No description provided for @webYtNoMarks.
  ///
  /// In en, this message translates to:
  /// **'No marks on this video yet.'**
  String get webYtNoMarks;

  /// No description provided for @webYtDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete mark'**
  String get webYtDelete;

  /// No description provided for @webYtDeleted.
  ///
  /// In en, this message translates to:
  /// **'Mark deleted'**
  String get webYtDeleted;

  /// No description provided for @webYtUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get webYtUndo;

  /// No description provided for @webYtSaved.
  ///
  /// In en, this message translates to:
  /// **'Mark saved {range}'**
  String webYtSaved(String range);

  /// No description provided for @webYtSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The mark could not be saved.'**
  String get webYtSaveFailed;

  /// No description provided for @webYtEmbedBlocked.
  ///
  /// In en, this message translates to:
  /// **'The owner does not allow this video to play outside YouTube.'**
  String get webYtEmbedBlocked;

  /// No description provided for @webYtNotFound.
  ///
  /// In en, this message translates to:
  /// **'The video does not exist or is private.'**
  String get webYtNotFound;

  /// No description provided for @webYtPlayerError.
  ///
  /// In en, this message translates to:
  /// **'The YouTube player could not be loaded. Check your connection.'**
  String get webYtPlayerError;

  /// No description provided for @webYtOpenOnYoutube.
  ///
  /// In en, this message translates to:
  /// **'Open on YouTube'**
  String get webYtOpenOnYoutube;

  /// No description provided for @webYtUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The YouTube player is not available here.'**
  String get webYtUnavailable;

  /// No description provided for @webYtLibraryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Marks need the library, which is not available in this browser.'**
  String get webYtLibraryUnavailable;

  /// No description provided for @webYtExportName.
  ///
  /// In en, this message translates to:
  /// **'YouTube {videoId}'**
  String webYtExportName(String videoId);

  /// No description provided for @webLibImportVideos.
  ///
  /// In en, this message translates to:
  /// **'Import MP4'**
  String get webLibImportVideos;

  /// No description provided for @webLibImportOnlyMp4.
  ///
  /// In en, this message translates to:
  /// **'Choose MP4 files.'**
  String get webLibImportOnlyMp4;

  /// No description provided for @webLibImporting.
  ///
  /// In en, this message translates to:
  /// **'Importing video {current} of {total}…'**
  String webLibImporting(int current, int total);

  /// No description provided for @webLibImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 video imported} other{{count} videos imported}}'**
  String webLibImported(int count);

  /// No description provided for @webLibImportSessionName.
  ///
  /// In en, this message translates to:
  /// **'Imported {date}'**
  String webLibImportSessionName(String date);

  /// No description provided for @webLibImportFailed.
  ///
  /// In en, this message translates to:
  /// **'The video could not be imported.'**
  String get webLibImportFailed;

  /// No description provided for @webLibNoSpace.
  ///
  /// In en, this message translates to:
  /// **'The browser has no room left for this video. Delete clips and try again.'**
  String get webLibNoSpace;

  /// No description provided for @webLibSpaceLow.
  ///
  /// In en, this message translates to:
  /// **'Imported. Browser storage is {percent}% full.'**
  String webLibSpaceLow(int percent);

  /// No description provided for @webLibUnavailableHere.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device'**
  String get webLibUnavailableHere;

  /// No description provided for @webLibEditorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The editor is only available in the app.'**
  String get webLibEditorUnavailable;

  /// No description provided for @webLibExportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Video export is only available in the app.'**
  String get webLibExportUnavailable;

  /// No description provided for @cloudSyncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get cloudSyncSynced;

  /// No description provided for @cloudSyncReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to sync'**
  String get cloudSyncReady;

  /// No description provided for @cloudSyncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get cloudSyncSyncing;

  /// No description provided for @cloudSyncLast.
  ///
  /// In en, this message translates to:
  /// **'Last sync {time}'**
  String cloudSyncLast(String time);

  /// No description provided for @cloudSyncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pending change} other{{count} pending changes}}'**
  String cloudSyncPending(int count);

  /// No description provided for @cloudSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get cloudSyncNow;

  /// No description provided for @cloudSyncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get cloudSyncOffline;

  /// No description provided for @cloudSyncOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Your changes are kept here until the connection is back.'**
  String get cloudSyncOfflineHint;

  /// No description provided for @cloudSyncResume.
  ///
  /// In en, this message translates to:
  /// **'Resume sync'**
  String get cloudSyncResume;

  /// No description provided for @cloudSyncResumeHint.
  ///
  /// In en, this message translates to:
  /// **'Google needs your permission again.'**
  String get cloudSyncResumeHint;

  /// No description provided for @cloudSyncResumeFailed.
  ///
  /// In en, this message translates to:
  /// **'Google did not give the permission. Try again.'**
  String get cloudSyncResumeFailed;

  /// No description provided for @cloudSyncAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'You changed accounts'**
  String get cloudSyncAccountTitle;

  /// No description provided for @cloudSyncAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what to do with your data.'**
  String get cloudSyncAccountHint;

  /// No description provided for @cloudSyncAccountBody.
  ///
  /// In en, this message translates to:
  /// **'The data on this device was synced with another Google account.'**
  String get cloudSyncAccountBody;

  /// No description provided for @cloudSyncAccountUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload my data to this account'**
  String get cloudSyncAccountUpload;

  /// No description provided for @cloudSyncAccountReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace with the account\'s data (a copy is kept)'**
  String get cloudSyncAccountReplace;

  /// No description provided for @cloudSyncAccountCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel and sign out'**
  String get cloudSyncAccountCancel;

  /// No description provided for @cloudSyncFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'Review first sync'**
  String get cloudSyncFirstTitle;

  /// No description provided for @cloudSyncFirstHint.
  ///
  /// In en, this message translates to:
  /// **'{local} here · {remote} in your account'**
  String cloudSyncFirstHint(int local, int remote);

  /// No description provided for @cloudSyncFirstBody.
  ///
  /// In en, this message translates to:
  /// **'This device has {local} items and your account has {remote}. They will be combined without deleting anything, after saving a copy of what is here.'**
  String cloudSyncFirstBody(int local, int remote);

  /// No description provided for @cloudSyncFirstConfirm.
  ///
  /// In en, this message translates to:
  /// **'Combine and sync'**
  String get cloudSyncFirstConfirm;

  /// No description provided for @cloudSyncFirstLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get cloudSyncFirstLater;

  /// No description provided for @cloudSyncError.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get cloudSyncError;

  /// No description provided for @cloudSyncErrorRetry.
  ///
  /// In en, this message translates to:
  /// **'Tap to try again.'**
  String get cloudSyncErrorRetry;

  /// No description provided for @cloudSyncErrorDriveFull.
  ///
  /// In en, this message translates to:
  /// **'Your Google Drive is full. Free some space and tap to try again.'**
  String get cloudSyncErrorDriveFull;

  /// No description provided for @cloudSyncErrorThrottled.
  ///
  /// In en, this message translates to:
  /// **'Google is busy. It will retry shortly.'**
  String get cloudSyncErrorThrottled;

  /// No description provided for @cloudSyncErrorUpdateApp.
  ///
  /// In en, this message translates to:
  /// **'Your data was saved by a newer version. Update the app.'**
  String get cloudSyncErrorUpdateApp;

  /// No description provided for @cloudSyncErrorCorrupt.
  ///
  /// In en, this message translates to:
  /// **'A sync file in Drive is damaged. Nothing was changed.'**
  String get cloudSyncErrorCorrupt;

  /// No description provided for @cloudSyncConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get cloudSyncConnect;

  /// No description provided for @cloudSyncConnectHint.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive again to sync.'**
  String get cloudSyncConnectHint;

  /// No description provided for @cloudSyncReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace what is here'**
  String get cloudSyncReplaceTitle;

  /// No description provided for @cloudSyncReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'This device will lose: sessions {sessions}, clips {clips}, teams {teams} and other items {others}. Videos are not deleted. A copy is saved first, and you can restore it from Profile.'**
  String cloudSyncReplaceBody(int sessions, int clips, int teams, int others);

  /// No description provided for @cloudSyncReplaceIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The account is empty or is missing a sync file, so nothing here will be deleted: what the account holds is added.'**
  String get cloudSyncReplaceIncomplete;

  /// No description provided for @cloudSyncReplaceNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this device will be deleted: the account data is only added and updated.'**
  String get cloudSyncReplaceNothing;

  /// No description provided for @cloudSyncReplaceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get cloudSyncReplaceConfirm;

  /// No description provided for @cloudSyncRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore last copy ({time})'**
  String cloudSyncRestore(String time);

  /// No description provided for @cloudSyncRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore copy'**
  String get cloudSyncRestoreTitle;

  /// No description provided for @cloudSyncRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'The data of the copy from {time} comes back: deleted items return and later changes revert to their earlier value. Nothing is deleted, and it will sync to the current account.'**
  String cloudSyncRestoreBody(String time);

  /// No description provided for @cloudSyncRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get cloudSyncRestoreConfirm;

  /// No description provided for @cloudSyncRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'Copy restored'**
  String get cloudSyncRestoreDone;

  /// No description provided for @cloudSyncRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'The copy could not be restored'**
  String get cloudSyncRestoreFailed;

  /// No description provided for @ytpContinueTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue a saved project'**
  String get ytpContinueTitle;

  /// No description provided for @ytpAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved projects'**
  String get ytpAllTitle;

  /// No description provided for @ytpSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get ytpSeeAll;

  /// No description provided for @ytpSeeLess.
  ///
  /// In en, this message translates to:
  /// **'See fewer'**
  String get ytpSeeLess;

  /// No description provided for @ytpNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No saved projects yet.'**
  String get ytpNoProjects;

  /// No description provided for @ytpOpenProject.
  ///
  /// In en, this message translates to:
  /// **'Open project'**
  String get ytpOpenProject;

  /// No description provided for @ytpMarkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No marks} =1{1 mark} other{{count} marks}}'**
  String ytpMarkCount(int count);

  /// No description provided for @ytpNoTeam.
  ///
  /// In en, this message translates to:
  /// **'No team'**
  String get ytpNoTeam;

  /// No description provided for @ytpKindYoutube.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get ytpKindYoutube;

  /// No description provided for @ytpKindLive.
  ///
  /// In en, this message translates to:
  /// **'Live match'**
  String get ytpKindLive;

  /// No description provided for @ytpSectionMarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark a video'**
  String get ytpSectionMarkTitle;

  /// No description provided for @ytpSectionMarkDesc.
  ///
  /// In en, this message translates to:
  /// **'Watch the video here and save marks in a project.'**
  String get ytpSectionMarkDesc;

  /// No description provided for @ytpSave.
  ///
  /// In en, this message translates to:
  /// **'Save project'**
  String get ytpSave;

  /// No description provided for @ytpSaved.
  ///
  /// In en, this message translates to:
  /// **'Project saved'**
  String get ytpSaved;

  /// No description provided for @ytpAutosaved.
  ///
  /// In en, this message translates to:
  /// **'Saved automatically'**
  String get ytpAutosaved;

  /// No description provided for @ytpSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The project could not be saved.'**
  String get ytpSaveFailed;

  /// No description provided for @ytpAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'This video already had a project: it has been opened.'**
  String get ytpAlreadyExists;

  /// No description provided for @ytpNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Project title'**
  String get ytpNameLabel;

  /// No description provided for @ytpDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'YouTube {videoId}'**
  String ytpDefaultTitle(String videoId);

  /// No description provided for @ytpRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get ytpRename;

  /// No description provided for @ytpTeamLabel.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get ytpTeamLabel;

  /// No description provided for @ytpOpponentLabel.
  ///
  /// In en, this message translates to:
  /// **'Opponent'**
  String get ytpOpponentLabel;

  /// No description provided for @ytpDetails.
  ///
  /// In en, this message translates to:
  /// **'Project details'**
  String get ytpDetails;

  /// No description provided for @ytpDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get ytpDelete;

  /// No description provided for @ytpDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this project?'**
  String get ytpDeleteTitle;

  /// No description provided for @ytpDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The project will be deleted.} =1{The project and its mark will be deleted. Clips already exported are kept.} other{The project and its {count} marks will be deleted. Clips already exported are kept.}}'**
  String ytpDeleteBody(int count);

  /// No description provided for @ytpDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get ytpDeleteConfirm;

  /// No description provided for @ytpCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get ytpCancel;

  /// No description provided for @ytpDeleted.
  ///
  /// In en, this message translates to:
  /// **'Project deleted'**
  String get ytpDeleted;

  /// No description provided for @ytpNotFound.
  ///
  /// In en, this message translates to:
  /// **'This project no longer exists.'**
  String get ytpNotFound;

  /// No description provided for @ytpVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This video is private or cannot be played here. Your marks are still available to review and export.'**
  String get ytpVideoUnavailable;

  /// No description provided for @ytpNoVideo.
  ///
  /// In en, this message translates to:
  /// **'No video linked yet.'**
  String get ytpNoVideo;

  /// No description provided for @ytpResumedAt.
  ///
  /// In en, this message translates to:
  /// **'Resumed at {time}'**
  String ytpResumedAt(String time);

  /// No description provided for @ytpPlayerUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The embedded player is not available on this device.'**
  String get ytpPlayerUnsupported;

  /// No description provided for @ytpOpenOnYoutube.
  ///
  /// In en, this message translates to:
  /// **'Open on YouTube'**
  String get ytpOpenOnYoutube;

  /// No description provided for @ytpExportData.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get ytpExportData;

  /// No description provided for @ytpLibraryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Projects need the library, which is not available here.'**
  String get ytpLibraryUnavailable;

  /// No description provided for @ytxButton.
  ///
  /// In en, this message translates to:
  /// **'Export clips to Library'**
  String get ytxButton;

  /// No description provided for @ytxTitle.
  ///
  /// In en, this message translates to:
  /// **'Export clips'**
  String get ytxTitle;

  /// No description provided for @ytxOwnVideosWarning.
  ///
  /// In en, this message translates to:
  /// **'Only use your own videos or videos you have permission to use.'**
  String get ytxOwnVideosWarning;

  /// No description provided for @ytxSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get ytxSelectAll;

  /// No description provided for @ytxSelectNone.
  ///
  /// In en, this message translates to:
  /// **'Select none'**
  String get ytxSelectNone;

  /// No description provided for @ytxSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} selected'**
  String ytxSelected(int count, int total);

  /// No description provided for @ytxFilterTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get ytxFilterTags;

  /// No description provided for @ytxFilterPlayers.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get ytxFilterPlayers;

  /// No description provided for @ytxFilterRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get ytxFilterRating;

  /// No description provided for @ytxFilterPeriod.
  ///
  /// In en, this message translates to:
  /// **'Half'**
  String get ytxFilterPeriod;

  /// No description provided for @ytxFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ytxFilterAll;

  /// No description provided for @ytxNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No mark matches these filters.'**
  String get ytxNoMatches;

  /// No description provided for @ytxNoMarks.
  ///
  /// In en, this message translates to:
  /// **'There are no marks to export.'**
  String get ytxNoMarks;

  /// No description provided for @ytxNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get ytxNext;

  /// No description provided for @ytxBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get ytxBack;

  /// No description provided for @ytxNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Session name'**
  String get ytxNameLabel;

  /// No description provided for @ytxNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the session a name.'**
  String get ytxNameRequired;

  /// No description provided for @ytxTeamLabel.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get ytxTeamLabel;

  /// No description provided for @ytxTemplateLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag folder'**
  String get ytxTemplateLabel;

  /// No description provided for @ytxStart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Export 1 clip} other{Export {count} clips}}'**
  String ytxStart(int count);

  /// No description provided for @ytxDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the video… {percent}%'**
  String ytxDownloading(int percent);

  /// No description provided for @ytxPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the download…'**
  String get ytxPreparing;

  /// No description provided for @ytxEta.
  ///
  /// In en, this message translates to:
  /// **'About {time} left'**
  String ytxEta(String time);

  /// No description provided for @ytxCutting.
  ///
  /// In en, this message translates to:
  /// **'Cutting {done} of {total}'**
  String ytxCutting(int done, int total);

  /// No description provided for @ytxKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep the app open until it finishes.'**
  String get ytxKeepOpen;

  /// No description provided for @ytxCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get ytxCancel;

  /// No description provided for @ytxCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel the export?'**
  String get ytxCancelTitle;

  /// No description provided for @ytxCancelBody.
  ///
  /// In en, this message translates to:
  /// **'Clips already created are kept.'**
  String get ytxCancelBody;

  /// No description provided for @ytxCancelKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep exporting'**
  String get ytxCancelKeep;

  /// No description provided for @ytxCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel export'**
  String get ytxCancelConfirm;

  /// No description provided for @ytxCancelled.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled'**
  String get ytxCancelled;

  /// No description provided for @ytxDone.
  ///
  /// In en, this message translates to:
  /// **'Export finished'**
  String get ytxDone;

  /// No description provided for @ytxDoneCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No clip was saved.} =1{1 clip saved in the Library.} other{{count} clips saved in the Library.}}'**
  String ytxDoneCount(int count);

  /// No description provided for @ytxFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip failed} other{{count} clips failed}}'**
  String ytxFailedTitle(int count);

  /// No description provided for @ytxSkippedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mark left out} other{{count} marks left out}}'**
  String ytxSkippedTitle(int count);

  /// No description provided for @ytxSkippedOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Outside the video'**
  String get ytxSkippedOutOfRange;

  /// No description provided for @ytxSkippedTooShort.
  ///
  /// In en, this message translates to:
  /// **'Shorter than 0.3 s'**
  String get ytxSkippedTooShort;

  /// No description provided for @ytxOpenSession.
  ///
  /// In en, this message translates to:
  /// **'Open session'**
  String get ytxOpenSession;

  /// No description provided for @ytxRetryFailed.
  ///
  /// In en, this message translates to:
  /// **'Retry failed'**
  String get ytxRetryFailed;

  /// No description provided for @ytxRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get ytxRetry;

  /// No description provided for @ytxClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get ytxClose;

  /// No description provided for @ytxErrorInvalidUrl.
  ///
  /// In en, this message translates to:
  /// **'The video link is not valid.'**
  String get ytxErrorInvalidUrl;

  /// No description provided for @ytxErrorDownload.
  ///
  /// In en, this message translates to:
  /// **'The video could not be downloaded. Check the connection and that it is public.'**
  String get ytxErrorDownload;

  /// No description provided for @ytxErrorDiskFull.
  ///
  /// In en, this message translates to:
  /// **'There is no space left on the device. Free some and try again.'**
  String get ytxErrorDiskFull;

  /// No description provided for @ytxErrorCachePurged.
  ///
  /// In en, this message translates to:
  /// **'The system removed the downloaded video. Try again.'**
  String get ytxErrorCachePurged;

  /// No description provided for @ytxErrorCut.
  ///
  /// In en, this message translates to:
  /// **'This clip could not be cut.'**
  String get ytxErrorCut;

  /// No description provided for @ytxErrorSave.
  ///
  /// In en, this message translates to:
  /// **'The clip could not be saved in the Library.'**
  String get ytxErrorSave;

  /// No description provided for @ytxErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'The export could not be completed.'**
  String get ytxErrorGeneric;

  /// No description provided for @ytxBlockedCapture.
  ///
  /// In en, this message translates to:
  /// **'A live stream or a capture is running. Finish it before exporting.'**
  String get ytxBlockedCapture;

  /// No description provided for @ytxBlockedBusy.
  ///
  /// In en, this message translates to:
  /// **'Another download is already running.'**
  String get ytxBlockedBusy;

  /// No description provided for @ytxBlockedNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Synchronize the project with its video first.'**
  String get ytxBlockedNotSynced;

  /// No description provided for @ytxAndroidOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'Downloading and cutting clips is only available in the Android app. Here you can export the marks as CSV or XML.'**
  String get ytxAndroidOnlyBody;

  /// No description provided for @ytxNotesPlayers.
  ///
  /// In en, this message translates to:
  /// **'Players: {players}'**
  String ytxNotesPlayers(String players);

  /// No description provided for @ytsyncLink.
  ///
  /// In en, this message translates to:
  /// **'Link video'**
  String get ytsyncLink;

  /// No description provided for @ytsyncLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the YouTube link of the match.'**
  String get ytsyncLinkHint;

  /// No description provided for @ytsyncLinkButton.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get ytsyncLinkButton;

  /// No description provided for @ytsyncChangeVideo.
  ///
  /// In en, this message translates to:
  /// **'Change video'**
  String get ytsyncChangeVideo;

  /// No description provided for @ytsyncChangeVideoBody.
  ///
  /// In en, this message translates to:
  /// **'Your marks are kept. You will have to set the opening whistle again.'**
  String get ytsyncChangeVideoBody;

  /// No description provided for @ytsyncSeekHint.
  ///
  /// In en, this message translates to:
  /// **'Move the video to the opening whistle.'**
  String get ytsyncSeekHint;

  /// No description provided for @ytsyncInstruction.
  ///
  /// In en, this message translates to:
  /// **'Find the opening whistle in the video and press Sync start here'**
  String get ytsyncInstruction;

  /// No description provided for @ytsyncStartHere.
  ///
  /// In en, this message translates to:
  /// **'Sync start here'**
  String get ytsyncStartHere;

  /// No description provided for @ytsyncSecondHalfHere.
  ///
  /// In en, this message translates to:
  /// **'Sync 2nd half here'**
  String get ytsyncSecondHalfHere;

  /// No description provided for @ytsyncSecondHalfHint.
  ///
  /// In en, this message translates to:
  /// **'Optional: find the start of the 2nd half to line it up better.'**
  String get ytsyncSecondHalfHint;

  /// No description provided for @ytsyncSecondHalfMissing.
  ///
  /// In en, this message translates to:
  /// **'No 2nd half point yet: the opening whistle is used and the marks may drift.'**
  String get ytsyncSecondHalfMissing;

  /// No description provided for @ytsyncDone.
  ///
  /// In en, this message translates to:
  /// **'Marks synchronized'**
  String get ytsyncDone;

  /// No description provided for @ytsyncPending.
  ///
  /// In en, this message translates to:
  /// **'Not synchronized'**
  String get ytsyncPending;

  /// No description provided for @ytsyncStartAt.
  ///
  /// In en, this message translates to:
  /// **'Opening whistle at {time}'**
  String ytsyncStartAt(String time);

  /// No description provided for @ytsyncSecondAt.
  ///
  /// In en, this message translates to:
  /// **'2nd half at {time}'**
  String ytsyncSecondAt(String time);

  /// No description provided for @ytsyncResync.
  ///
  /// In en, this message translates to:
  /// **'Synchronize again'**
  String get ytsyncResync;

  /// No description provided for @ytsyncResyncBody.
  ///
  /// In en, this message translates to:
  /// **'The marks are placed again from their instant. Keep your fine tuning?'**
  String get ytsyncResyncBody;

  /// No description provided for @ytsyncResyncKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep adjustments'**
  String get ytsyncResyncKeep;

  /// No description provided for @ytsyncResyncReset.
  ///
  /// In en, this message translates to:
  /// **'Clear adjustments'**
  String get ytsyncResyncReset;

  /// No description provided for @ytsyncHereIs.
  ///
  /// In en, this message translates to:
  /// **'It is here'**
  String get ytsyncHereIs;

  /// No description provided for @ytsyncHereIsHint.
  ///
  /// In en, this message translates to:
  /// **'The video is showing this mark: place every mark from here.'**
  String get ytsyncHereIsHint;

  /// No description provided for @ytsyncReview.
  ///
  /// In en, this message translates to:
  /// **'Check the marks'**
  String get ytsyncReview;

  /// No description provided for @ytsyncFineTune.
  ///
  /// In en, this message translates to:
  /// **'Fine tuning'**
  String get ytsyncFineTune;

  /// No description provided for @ytsyncBack.
  ///
  /// In en, this message translates to:
  /// **'−{seconds} s'**
  String ytsyncBack(int seconds);

  /// No description provided for @ytsyncForward.
  ///
  /// In en, this message translates to:
  /// **'+{seconds} s'**
  String ytsyncForward(int seconds);

  /// No description provided for @ytsyncUseCurrent.
  ///
  /// In en, this message translates to:
  /// **'Use current position'**
  String get ytsyncUseCurrent;

  /// No description provided for @ytsyncSetStart.
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get ytsyncSetStart;

  /// No description provided for @ytsyncSetEnd.
  ///
  /// In en, this message translates to:
  /// **'End here'**
  String get ytsyncSetEnd;

  /// No description provided for @ytsyncClipRange.
  ///
  /// In en, this message translates to:
  /// **'Clip from {start} to {end}'**
  String ytsyncClipRange(String start, String end);

  /// No description provided for @ytsyncOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Outside the video: it will not be exported'**
  String get ytsyncOutOfRange;

  /// No description provided for @ytsyncOutOfRangeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mark falls outside the video} other{{count} marks fall outside the video}}'**
  String ytsyncOutOfRangeCount(int count);

  /// No description provided for @ytsyncLiveStream.
  ///
  /// In en, this message translates to:
  /// **'The video is still live: its length is not checked yet.'**
  String get ytsyncLiveStream;

  /// No description provided for @ytsyncPlayerNotReady.
  ///
  /// In en, this message translates to:
  /// **'Wait for the video to load.'**
  String get ytsyncPlayerNotReady;

  /// No description provided for @livetagTitle.
  ///
  /// In en, this message translates to:
  /// **'Live match'**
  String get livetagTitle;

  /// No description provided for @livetagNav.
  ///
  /// In en, this message translates to:
  /// **'Live tagging'**
  String get livetagNav;

  /// No description provided for @livetagNavDescription.
  ///
  /// In en, this message translates to:
  /// **'Mark a match as it is played and link the video later.'**
  String get livetagNavDescription;

  /// No description provided for @livetagIntro.
  ///
  /// In en, this message translates to:
  /// **'Mark the plays while the match is on, without video. You can link the YouTube one afterwards.'**
  String get livetagIntro;

  /// No description provided for @livetagNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New match'**
  String get livetagNewTitle;

  /// No description provided for @livetagNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get livetagNameLabel;

  /// No description provided for @livetagDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Match {date}'**
  String livetagDefaultTitle(String date);

  /// No description provided for @livetagTeamLabel.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get livetagTeamLabel;

  /// No description provided for @livetagNoTeam.
  ///
  /// In en, this message translates to:
  /// **'No team'**
  String get livetagNoTeam;

  /// No description provided for @livetagOpponentLabel.
  ///
  /// In en, this message translates to:
  /// **'Opponent'**
  String get livetagOpponentLabel;

  /// No description provided for @livetagHalfLabel.
  ///
  /// In en, this message translates to:
  /// **'Length of each half'**
  String get livetagHalfLabel;

  /// No description provided for @livetagMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String livetagMinutes(int count);

  /// No description provided for @livetagCreate.
  ///
  /// In en, this message translates to:
  /// **'Create match'**
  String get livetagCreate;

  /// No description provided for @livetagCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'The match could not be created.'**
  String get livetagCreateFailed;

  /// No description provided for @livetagRecent.
  ///
  /// In en, this message translates to:
  /// **'Previous matches'**
  String get livetagRecent;

  /// No description provided for @livetagNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches yet.'**
  String get livetagNoMatches;

  /// No description provided for @livetagMarkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No marks} =1{1 mark} other{{count} marks}}'**
  String livetagMarkCount(int count);

  /// No description provided for @livetagDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete match'**
  String get livetagDelete;

  /// No description provided for @livetagDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this match?'**
  String get livetagDeleteTitle;

  /// No description provided for @livetagDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The match will be deleted.} =1{The match and its mark will be deleted.} other{The match and its {count} marks will be deleted.}}'**
  String livetagDeleteBody(int count);

  /// No description provided for @livetagDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get livetagDeleteConfirm;

  /// No description provided for @livetagCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get livetagCancel;

  /// No description provided for @livetagNotFound.
  ///
  /// In en, this message translates to:
  /// **'This match no longer exists.'**
  String get livetagNotFound;

  /// No description provided for @livetagLibraryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Live tagging needs the library, which is not available here.'**
  String get livetagLibraryUnavailable;

  /// No description provided for @livetagKickoff.
  ///
  /// In en, this message translates to:
  /// **'Opening whistle'**
  String get livetagKickoff;

  /// No description provided for @livetagKickoffHint.
  ///
  /// In en, this message translates to:
  /// **'Press it exactly when the referee blows.'**
  String get livetagKickoffHint;

  /// No description provided for @livetagHalftime.
  ///
  /// In en, this message translates to:
  /// **'Half-time'**
  String get livetagHalftime;

  /// No description provided for @livetagSecondHalf.
  ///
  /// In en, this message translates to:
  /// **'Start 2nd half'**
  String get livetagSecondHalf;

  /// No description provided for @livetagFinish.
  ///
  /// In en, this message translates to:
  /// **'End match'**
  String get livetagFinish;

  /// No description provided for @livetagFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'End the match?'**
  String get livetagFinishTitle;

  /// No description provided for @livetagFinishBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No marks have been saved.} =1{1 mark has been saved.} other{{count} marks have been saved.}}'**
  String livetagFinishBody(int count);

  /// No description provided for @livetagFinishConfirm.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get livetagFinishConfirm;

  /// No description provided for @livetagPhaseNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get livetagPhaseNotStarted;

  /// No description provided for @livetagPhaseFirst.
  ///
  /// In en, this message translates to:
  /// **'1st half'**
  String get livetagPhaseFirst;

  /// No description provided for @livetagPhaseHalftime.
  ///
  /// In en, this message translates to:
  /// **'Half-time'**
  String get livetagPhaseHalftime;

  /// No description provided for @livetagPhaseSecond.
  ///
  /// In en, this message translates to:
  /// **'2nd half'**
  String get livetagPhaseSecond;

  /// No description provided for @livetagPhaseFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get livetagPhaseFinished;

  /// No description provided for @livetagNoTimeouts.
  ///
  /// In en, this message translates to:
  /// **'The clock does not stop for time-outs.'**
  String get livetagNoTimeouts;

  /// No description provided for @livetagMarkDisabled.
  ///
  /// In en, this message translates to:
  /// **'Press Opening whistle to start marking.'**
  String get livetagMarkDisabled;

  /// No description provided for @livetagMarkSaved.
  ///
  /// In en, this message translates to:
  /// **'Mark saved at {time}'**
  String livetagMarkSaved(String time);

  /// No description provided for @livetagUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get livetagUndo;

  /// No description provided for @livetagMarkDeleted.
  ///
  /// In en, this message translates to:
  /// **'Mark deleted'**
  String get livetagMarkDeleted;

  /// No description provided for @livetagSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'It could not be saved to the library. It stays in the safety copy.'**
  String get livetagSaveFailed;

  /// No description provided for @livetagJournalFailed.
  ///
  /// In en, this message translates to:
  /// **'Storage is full: the safety copy of the marks could not be written.'**
  String get livetagJournalFailed;

  /// No description provided for @livetagStorageWarning.
  ///
  /// In en, this message translates to:
  /// **'The browser may delete data when space runs out. Export the match when it ends.'**
  String get livetagStorageWarning;

  /// No description provided for @livetagSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Match summary'**
  String get livetagSummaryTitle;

  /// No description provided for @livetagSummaryByTag.
  ///
  /// In en, this message translates to:
  /// **'By tag'**
  String get livetagSummaryByTag;

  /// No description provided for @livetagSyncYoutube.
  ///
  /// In en, this message translates to:
  /// **'Sync with YouTube'**
  String get livetagSyncYoutube;

  /// No description provided for @livetagSyncUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Synchronizing with YouTube is not available on this device.'**
  String get livetagSyncUnavailable;

  /// No description provided for @livetagExport.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get livetagExport;

  /// No description provided for @livetagReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen match'**
  String get livetagReopen;

  /// No description provided for @livetagReopenTitle.
  ///
  /// In en, this message translates to:
  /// **'Reopen the match?'**
  String get livetagReopenTitle;

  /// No description provided for @livetagReopenBody.
  ///
  /// In en, this message translates to:
  /// **'The clock keeps counting from the opening whistle.'**
  String get livetagReopenBody;

  /// No description provided for @livetagResumeBanner.
  ///
  /// In en, this message translates to:
  /// **'Match in progress: {title}'**
  String livetagResumeBanner(String title);

  /// No description provided for @livetagResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get livetagResume;

  /// No description provided for @livetagRecovered.
  ///
  /// In en, this message translates to:
  /// **'Your marks have been recovered.'**
  String get livetagRecovered;

  /// No description provided for @livetagOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'This match is being marked on another device: read only.'**
  String get livetagOtherDevice;

  /// No description provided for @livetagOneActive.
  ///
  /// In en, this message translates to:
  /// **'There is already a match in progress. End it before starting another.'**
  String get livetagOneActive;

  /// No description provided for @livetagClockJumpTitle.
  ///
  /// In en, this message translates to:
  /// **'The device clock changed'**
  String get livetagClockJumpTitle;

  /// No description provided for @livetagClockJumpBody.
  ///
  /// In en, this message translates to:
  /// **'It moved {seconds} s away from the stopwatch. Correct the opening whistle?'**
  String livetagClockJumpBody(int seconds);

  /// No description provided for @livetagClockJumpFix.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get livetagClockJumpFix;

  /// No description provided for @livetagClockJumpIgnore.
  ///
  /// In en, this message translates to:
  /// **'Leave it'**
  String get livetagClockJumpIgnore;

  /// No description provided for @livetagClockOddTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the match clock'**
  String get livetagClockOddTitle;

  /// No description provided for @livetagClockLongBody.
  ///
  /// In en, this message translates to:
  /// **'The match has been running for {time}. Is it still on?'**
  String livetagClockLongBody(String time);

  /// No description provided for @livetagClockNegativeBody.
  ///
  /// In en, this message translates to:
  /// **'The device clock is earlier than the opening whistle. Check the date and time.'**
  String get livetagClockNegativeBody;

  /// No description provided for @livetagKeepPlaying.
  ///
  /// In en, this message translates to:
  /// **'Still playing'**
  String get livetagKeepPlaying;

  /// No description provided for @livetagTakeControl.
  ///
  /// In en, this message translates to:
  /// **'Take control'**
  String get livetagTakeControl;

  /// No description provided for @livetagTakeControlTitle.
  ///
  /// In en, this message translates to:
  /// **'Take control of the match?'**
  String get livetagTakeControlTitle;

  /// No description provided for @livetagTakeControlBody.
  ///
  /// In en, this message translates to:
  /// **'This device will run the clock and be able to mark and end the match; the other one becomes read only once it syncs. Only do this if nobody is marking it there.'**
  String get livetagTakeControlBody;

  /// No description provided for @livetagOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get livetagOpen;

  /// No description provided for @livetagOtherActiveBanner.
  ///
  /// In en, this message translates to:
  /// **'In progress on another device: {title}'**
  String livetagOtherActiveBanner(String title);

  /// No description provided for @livetagOtherActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'A match is in progress on another device'**
  String get livetagOtherActiveTitle;

  /// No description provided for @livetagOtherActiveBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is still in progress. Create another match anyway?'**
  String livetagOtherActiveBody(String title);

  /// No description provided for @livetagCreateAnyway.
  ///
  /// In en, this message translates to:
  /// **'Create anyway'**
  String get livetagCreateAnyway;

  /// No description provided for @livetagClockBackBody.
  ///
  /// In en, this message translates to:
  /// **'The device time is {gap} behind the last one recorded. If you adjust the opening whistle, the clock carries on from {time}.'**
  String livetagClockBackBody(String gap, String time);

  /// No description provided for @livetagClockAwayBody.
  ///
  /// In en, this message translates to:
  /// **'The match had not been updated for {gap}. If the device time changed, adjust the opening whistle to carry on from {time}.'**
  String livetagClockAwayBody(String gap, String time);

  /// No description provided for @livetagClockAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust whistle'**
  String get livetagClockAdjust;

  /// No description provided for @livetagPadMark.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get livetagPadMark;

  /// No description provided for @livetagPadTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get livetagPadTags;

  /// No description provided for @livetagPadTagSet.
  ///
  /// In en, this message translates to:
  /// **'Tag folder'**
  String get livetagPadTagSet;

  /// No description provided for @livetagPadTemplate.
  ///
  /// In en, this message translates to:
  /// **'Button template'**
  String get livetagPadTemplate;

  /// No description provided for @livetagPadNoTemplate.
  ///
  /// In en, this message translates to:
  /// **'No template'**
  String get livetagPadNoTemplate;

  /// No description provided for @livetagPadPlayers.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get livetagPadPlayers;

  /// No description provided for @livetagPadNoTeam.
  ///
  /// In en, this message translates to:
  /// **'Choose a team to mark shirt numbers.'**
  String get livetagPadNoTeam;

  /// No description provided for @livetagPadNoPlayers.
  ///
  /// In en, this message translates to:
  /// **'This team has no players.'**
  String get livetagPadNoPlayers;

  /// No description provided for @livetagPadClearPlayers.
  ///
  /// In en, this message translates to:
  /// **'Clear players'**
  String get livetagPadClearPlayers;

  /// No description provided for @livetagPadRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get livetagPadRating;

  /// No description provided for @livetagRatingPositive.
  ///
  /// In en, this message translates to:
  /// **'Positive'**
  String get livetagRatingPositive;

  /// No description provided for @livetagRatingNegative.
  ///
  /// In en, this message translates to:
  /// **'Negative'**
  String get livetagRatingNegative;

  /// No description provided for @livetagRatingFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favourite'**
  String get livetagRatingFavorite;

  /// No description provided for @livetagRatingNone.
  ///
  /// In en, this message translates to:
  /// **'Not rated'**
  String get livetagRatingNone;

  /// No description provided for @livetagPadMargins.
  ///
  /// In en, this message translates to:
  /// **'Clip margins'**
  String get livetagPadMargins;

  /// No description provided for @livetagPadMarginsHint.
  ///
  /// In en, this message translates to:
  /// **'Seconds each clip includes before and after the tap.'**
  String get livetagPadMarginsHint;

  /// No description provided for @livetagPadBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get livetagPadBefore;

  /// No description provided for @livetagPadAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get livetagPadAfter;

  /// No description provided for @livetagSeconds.
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String livetagSeconds(int count);

  /// No description provided for @livetagPadShortcutsHint.
  ///
  /// In en, this message translates to:
  /// **'On a keyboard, press the key of a button to mark.'**
  String get livetagPadShortcutsHint;

  /// No description provided for @livetagHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get livetagHistoryTitle;

  /// No description provided for @livetagHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No marks yet.'**
  String get livetagHistoryEmpty;

  /// No description provided for @livetagEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit mark'**
  String get livetagEditorTitle;

  /// No description provided for @livetagEditorName.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get livetagEditorName;

  /// No description provided for @livetagEditorNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get livetagEditorNote;

  /// No description provided for @livetagEditorInstant.
  ///
  /// In en, this message translates to:
  /// **'Moment {time}'**
  String livetagEditorInstant(String time);

  /// No description provided for @livetagEditorExtraPlayers.
  ///
  /// In en, this message translates to:
  /// **'The clip takes the first player; the others go in the notes.'**
  String get livetagEditorExtraPlayers;

  /// No description provided for @livetagEditorSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get livetagEditorSave;

  /// No description provided for @livetagEditorDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete mark'**
  String get livetagEditorDelete;

  /// No description provided for @livetagEditorSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The mark could not be saved.'**
  String get livetagEditorSaveFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
