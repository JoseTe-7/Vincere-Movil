import 'package:flutter/material.dart';

import 'app/boot/vincere_boot.dart';
import 'app/capture_wiring.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Nothing is awaited before runApp: VincereBoot loads behind its splash, with a deadline.
  runApp(VincereBoot(overrides: [captureActivityOverride]));
}
