import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Port: whether a capture is using the video encoder right now. The app wires it to the features
/// that capture (see `app/capture_wiring.dart`), so that whoever asks does not depend on them.
final captureActiveProvider = Provider<bool Function()>((_) => () => false);
