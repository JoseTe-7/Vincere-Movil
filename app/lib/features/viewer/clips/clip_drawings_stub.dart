import 'telestrator_timing.dart';

/// No-op implementation for browser builds, where clips are managed by object URLs/IndexedDB.
abstract final class ClipDrawingsStorePlatform {
  static String sidecarPath(String clipPath) => '$clipPath.drawings.json';

  static Future<List<Map<String, dynamic>>> load(String clipPath) async => <Map<String, dynamic>>[];

  static Future<List<TelestratorElement>> loadElements(String clipPath) async => <TelestratorElement>[];

  static Future<bool> isUnreadable(String clipPath) async => false;

  static Future<void> append(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) async {}

  static Future<void> replaceAt(
    String clipPath, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) async {}

  static Future<void> upsertLayer(String clipPath, TelestratorElement layer) async {}

  static Future<void> removeLayer(String clipPath, String id) async {}

  static Future<void> saveLayers(String clipPath, List<TelestratorElement> layers) async {}

  static Future<void> removeAt(String clipPath, {required int atMs, int? endMs, String? id}) async {}

  static Future<void> delete(String clipPath) async {}
}
