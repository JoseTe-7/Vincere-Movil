import 'dart:convert';
import 'dart:io';

/// File access for the clip analysis sidecar. A damaged file reads as "no analysis".
abstract final class ClipAnalysisStorePlatform {
  static Future<Object?> read(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return jsonDecode(await file.readAsString());
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String path, Map<String, Object> json) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    final temporary = File('$path.tmp');
    await temporary.writeAsString(jsonEncode(json), flush: true);
    await temporary.rename(path);
  }

  static Future<void> remove(String path) async {
    for (final suffix in ['', '.tmp']) {
      final file = File('$path$suffix');
      if (await file.exists()) await file.delete();
    }
  }
}
