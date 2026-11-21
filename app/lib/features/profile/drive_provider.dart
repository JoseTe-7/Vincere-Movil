import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'google_drive_service.dart';

final googleDriveServiceProvider = Provider<GoogleDriveService>((ref) => GoogleDriveService.instance);
