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
  /// **'Club administrator'**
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
  /// **'Analyst'**
  String get clubRoleAnalyst;

  /// No description provided for @clubRoleGoalkeeperCoach.
  ///
  /// In en, this message translates to:
  /// **'Goalkeeper coach'**
  String get clubRoleGoalkeeperCoach;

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
