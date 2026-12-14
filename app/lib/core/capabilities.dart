import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'build_flavor.dart';

/// What this platform can do (SPEC §6). Native Android runs both roles; the web has two flavors:
/// the Web App ([web]) and the offline Viewer the Camera serves on the LAN ([lanViewer]).
@immutable
class Capabilities {
  const Capabilities({
    required this.canCapture,
    required this.canExportToGallery,
    required this.canShare,
    required this.hasPersistentLibrary,
    required this.canBeDiscoveredOverNsd,
    required this.canBrowseNsd,
    required this.canEditClips,
    required this.canChangeCameraSettings,
    required this.originIsCamera,
    required this.canTagYoutube,
    required this.canCaptureYoutube,
    required this.canUseCloud,
    required this.canRenderClips,
    required this.canScanQr,
    required this.canTagLive,
  });

  /// Can run the Camera role (Camera2 capture plugin).
  final bool canCapture;
  final bool canExportToGallery;
  final bool canShare;

  /// The platform offers a library that survives restarts. Whether its storage is already wired up
  /// is `libraryStorageAvailableProvider`.
  final bool hasPersistentLibrary;

  /// Can announce itself over NSD (Camera role).
  final bool canBeDiscoveredOverNsd;

  /// Can find cameras over NSD; web relies on QR, code or same-origin.
  final bool canBrowseNsd;

  /// Trim and telestrator.
  final bool canEditClips;

  /// Remote camera settings from the Viewer.
  final bool canChangeCameraSettings;

  /// The page is served by the Camera, so its address is the Camera's (LAN Viewer only).
  final bool originIsCamera;

  /// Can mark moments on YouTube videos.
  final bool canTagYoutube;

  /// YouTube live/finished-video capture (native yt-dlp and Media3 pipeline, Android only).
  final bool canCaptureYoutube;

  /// Google account, Drive and sync.
  final bool canUseCloud;

  /// Can render/export edited clips (Media3 / AVFoundation).
  final bool canRenderClips;

  /// Has an in-app QR scanner.
  final bool canScanQr;

  /// Can tag a match live without video (`/live-tag`).
  final bool canTagLive;

  /// Any YouTube entry point.
  bool get canUseYoutubeSection => canTagYoutube || canCaptureYoutube;

  /// Neither the page origin nor NSD can find a Camera: the connection goes through the relay,
  /// with the 6-digit code or a pasted link (the Web App).
  bool get connectsByRelayOnly => !originIsCamera && !canBrowseNsd;

  static const nativeAndroid = Capabilities(
    canCapture: true,
    canExportToGallery: true,
    canShare: true,
    hasPersistentLibrary: true,
    canBeDiscoveredOverNsd: true,
    canBrowseNsd: true,
    canEditClips: true,
    canChangeCameraSettings: true,
    originIsCamera: false,
    canTagYoutube: true,
    canCaptureYoutube: true,
    canUseCloud: true,
    canRenderClips: true,
    canScanQr: true,
    canTagLive: true,
  );

  /// The Web App (HTTPS, full): library, YouTube marks, cloud; connects to Cameras by relay.
  static const web = Capabilities(
    canCapture: false,
    canExportToGallery: false,
    canShare: false,
    hasPersistentLibrary: true,
    canBeDiscoveredOverNsd: false,
    canBrowseNsd: false,
    canEditClips: true,
    canChangeCameraSettings: false,
    originIsCamera: false,
    canTagYoutube: true,
    canCaptureYoutube: false,
    canUseCloud: true,
    canRenderClips: false,
    canScanQr: false,
    canTagLive: true,
  );

  /// The offline Viewer bundle served by the Camera: current session only, no Internet.
  static const lanViewer = Capabilities(
    canCapture: false,
    canExportToGallery: false,
    canShare: false,
    hasPersistentLibrary: false,
    canBeDiscoveredOverNsd: false,
    canBrowseNsd: false,
    canEditClips: true,
    canChangeCameraSettings: false,
    originIsCamera: true,
    canTagYoutube: false,
    canCaptureYoutube: false,
    canUseCloud: false,
    canRenderClips: false,
    canScanQr: false,
    canTagLive: false,
  );

  /// iOS runs the Viewer role: connect to a Camera (local network or internet), live view, clip
  /// download, library, playback, sharing and saving to Photos. Clip trimming/annotation and
  /// custom exports are implemented with AVFoundation. Camera capture and YouTube extraction still
  /// use Android-native plugins and must stay disabled until their iOS equivalents exist.
  static const nativeIos = Capabilities(
    canCapture: false,
    canExportToGallery: true,
    canShare: true,
    hasPersistentLibrary: true,
    canBeDiscoveredOverNsd: false,
    canBrowseNsd: true,
    canEditClips: true,
    canChangeCameraSettings: false,
    originIsCamera: false,
    canTagYoutube: false,
    canCaptureYoutube: false,
    canUseCloud: true,
    canRenderClips: true,
    canScanQr: true,
    canTagLive: true,
  );

  /// Unsupported platforms (desktop): a reduced set.
  static const desktop = Capabilities(
    canCapture: false,
    canExportToGallery: false,
    canShare: false,
    hasPersistentLibrary: false,
    canBeDiscoveredOverNsd: false,
    canBrowseNsd: false,
    canEditClips: true,
    canChangeCameraSettings: false,
    originIsCamera: false,
    canTagYoutube: false,
    canCaptureYoutube: false,
    canUseCloud: false,
    canRenderClips: false,
    canScanQr: false,
    canTagLive: false,
  );

  static Capabilities get current {
    if (kIsWeb) return kIsLanViewer ? lanViewer : web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => nativeAndroid,
      TargetPlatform.iOS => nativeIos,
      _ => desktop,
    };
  }
}

final capabilitiesProvider = Provider<Capabilities>((ref) => Capabilities.current);
