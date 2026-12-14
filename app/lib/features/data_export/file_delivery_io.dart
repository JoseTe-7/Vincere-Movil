import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Writes to the temp directory, opens the share sheet and removes the file afterwards.
Future<void> deliverFile(String fileName, List<int> bytes, String mimeType) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  try {
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mimeType)]));
  } finally {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
