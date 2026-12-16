import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/build_flavor.dart';
import 'cloud_auth.dart';
import 'google_drive_service.dart';

final googleDriveServiceProvider = Provider<GoogleDriveService>(
  (ref) => kIsLanViewer ? DisabledGoogleDriveService() : GoogleDriveService(auth: ref.watch(cloudAuthProvider)),
);
