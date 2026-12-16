import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/wakelock_service.dart';

/// The native downloader keeps one download at a time under a fixed file name, and shares its
/// cancellation counter with the live capture. Whoever uses it holds this.
abstract final class YoutubeNativeUse {
  /// A video is being downloaded (or cut from its download).
  static bool downloading = false;

  /// The YouTube live capture is connected or connecting.
  static bool liveCapture = false;
}

/// What the clip export needs from the device (Android only).
abstract interface class YoutubeMediaGateway {
  /// Downloads the whole video to a temporary file. [onProgress] gets 0..100 and the seconds left.
  Future<String> download(String url, void Function(double? percent, int? etaSeconds) onProgress);

  Future<void> cancelDownload();

  Future<int> durationMs(String path);

  /// Cuts a clean clip (no labels, no brand mark) and returns the written file.
  Future<String> cut({required String input, required String output, required int startMs, required int endMs});

  Future<bool> exists(String path);
  Future<int> sizeBytes(String path);

  /// Deletes the file if it is there.
  Future<void> delete(String path);

  Future<void> keepAwake(bool on);

  /// Deletes downloads an earlier run left behind (it was killed before deleting them).
  Future<void> deleteStaleDownloads();
}

/// The channels of the YouTube plugin and the Media3 exporter.
class NativeYoutubeMediaGateway implements YoutubeMediaGateway {
  const NativeYoutubeMediaGateway(this._wakelock);

  final WakelockService _wakelock;

  /// The name the native downloader gives every file (plus its extension).
  static const _downloadPrefix = 'youtube_finished.';

  static const _youtube = MethodChannel('vincerehandball/youtube_live');
  static const _export = MethodChannel('instant_replay/export');

  @override
  Future<String> download(String url, void Function(double? percent, int? etaSeconds) onProgress) async {
    _youtube.setMethodCallHandler((call) async {
      if (call.method != 'downloadProgress') return;
      final values = call.arguments;
      if (values is! Map) return;
      final progress = values['progress'], eta = values['etaSeconds'];
      onProgress(
        progress is num && progress >= 0 ? progress.toDouble() : null,
        eta is num && eta >= 0 ? eta.toInt() : null,
      );
    });
    try {
      final response = await _youtube.invokeMapMethod<Object?, Object?>('downloadVideo', {'url': url});
      final path = response?['path'] as String?;
      if (path == null || path.isEmpty) {
        throw PlatformException(code: 'youtube_download_failed', message: 'No file');
      }
      return path;
    } finally {
      _youtube.setMethodCallHandler(null);
    }
  }

  @override
  Future<void> cancelDownload() => _youtube.invokeMethod<void>('cancelDownload');

  @override
  Future<int> durationMs(String path) async {
    final player = VideoPlayerController.file(File(path));
    try {
      await player.initialize();
      return player.value.duration.inMilliseconds;
    } finally {
      await player.dispose();
    }
  }

  @override
  Future<String> cut({required String input, required String output, required int startMs, required int endMs}) async {
    await File(output).parent.create(recursive: true);
    final rendered = await _export.invokeMethod<String>('trimAnnotate', {
      'input': input,
      'output': output,
      'startMs': startMs,
      'endMs': endMs,
      'title': '',
      'tags': const <Object>[],
      'includeWatermark': false,
      'strokes': const <Object>[],
    });
    if (rendered == null) throw PlatformException(code: 'trim_annotate_failed', message: 'No file');
    return rendered;
  }

  @override
  Future<bool> exists(String path) => File(path).exists();

  @override
  Future<int> sizeBytes(String path) => File(path).length();

  @override
  Future<void> delete(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> keepAwake(bool on) => on ? _wakelock.acquire() : _wakelock.release();

  @override
  Future<void> deleteStaleDownloads() async {
    // The cache directory of the app, where the native side downloads.
    await for (final entry in (await getTemporaryDirectory()).list()) {
      // Checked for each file: a download may start while listing.
      if (YoutubeNativeUse.downloading) return;
      if (entry is File && entry.uri.pathSegments.last.startsWith(_downloadPrefix)) await entry.delete();
    }
  }
}

final youtubeMediaGatewayProvider = Provider<YoutubeMediaGateway>((ref) => NativeYoutubeMediaGateway(ref.watch(wakelockProvider)));
