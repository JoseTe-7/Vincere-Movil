import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _thumbnailChannel = MethodChannel('vincere_handball/clip_thumbnail');

Future<String?> _thumbnailFor(String videoPath) async {
  final video = File(videoPath);
  if (!await video.exists()) return null;

  // The thumbnail lives next to the clip and is derived data: it can always be regenerated.
  final target = File('$videoPath.thumb.jpg');
  if (await target.exists() && await target.length() > 0) {
    try {
      final codec = await ui.instantiateImageCodec(await target.readAsBytes());
      codec.dispose();
      return target.path;
    } catch (_) {
      await target.delete();
    }
  }

  try {
    final generated = await _thumbnailChannel.invokeMethod<String>('generate', {
      'videoPath': videoPath,
      'outputPath': target.path,
    });
    if (generated != null) {
      final file = File(generated);
      if (await file.exists() && await file.length() > 0) return file.path;
    }
  } on PlatformException catch (error) {
    debugPrint('No se pudo generar la miniatura de $videoPath: ${error.message}');
  } on MissingPluginException {
    // Non-Android native targets keep the generic placeholder.
  } on FileSystemException catch (error) {
    debugPrint('No se pudo leer la miniatura de $videoPath: $error');
  }
  return null;
}

/// Writes a small JPEG preview of [videoPath] to [outputPath] and returns its path (null when it
/// could not be made). For publishing: [maxEdge] and [quality] are sent to the native side, which
/// uses them when it supports them (older native builds produce their default size).
Future<String?> generateClipThumbnailTo(
  String videoPath,
  String outputPath, {
  int maxEdge = 320,
  int quality = 70,
}) async {
  try {
    if (!await File(videoPath).exists()) return null;
    final generated = await _thumbnailChannel.invokeMethod<String>('generate', {
      'videoPath': videoPath,
      'outputPath': outputPath,
      'maxEdge': maxEdge,
      'quality': quality,
    });
    final file = File(generated ?? outputPath);
    if (await file.exists() && await file.length() > 0) return file.path;
  } on PlatformException catch (error) {
    debugPrint('No se pudo generar la miniatura de $videoPath: ${error.message}');
  } on MissingPluginException {
    // No native thumbnailer on this platform.
  } on FileSystemException catch (error) {
    debugPrint('No se pudo leer la miniatura de $videoPath: $error');
  }
  return null;
}

/// Generates a cached preview once, when a clip first becomes visible in the library.
class ClipThumbnail extends StatefulWidget {
  const ClipThumbnail({super.key, required this.filePath});

  final String filePath;

  @override
  State<ClipThumbnail> createState() => _ClipThumbnailState();
}

class _ClipThumbnailState extends State<ClipThumbnail> {
  late Future<String?> _thumbnail;

  @override
  void initState() {
    super.initState();
    _thumbnail = _thumbnailFor(widget.filePath);
  }

  @override
  void didUpdateWidget(covariant ClipThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filePath != widget.filePath) {
      _thumbnail = _thumbnailFor(widget.filePath);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
        future: _thumbnail,
        builder: (context, snapshot) {
          final path = snapshot.data;
          if (path == null) {
            return ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Center(
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(Icons.movie_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            );
          }
          return Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Icon(Icons.movie_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          );
        },
      );
}
