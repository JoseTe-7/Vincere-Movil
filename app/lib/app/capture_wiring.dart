import 'package:flutter_riverpod/misc.dart' show Override;

import '../core/capture_activity.dart';
import '../features/camera/camera_session.dart';

/// Connects [captureActiveProvider] to the Camera, without creating its session just to ask.
final Override captureActivityOverride = captureActiveProvider.overrideWith(
  (ref) => () => ref.exists(cameraSessionProvider) && ref.read(cameraSessionProvider).phase == CameraPhase.running,
);
