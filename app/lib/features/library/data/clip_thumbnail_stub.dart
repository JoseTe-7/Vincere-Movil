import 'package:flutter/material.dart';

/// Web Viewer placeholder. Persistent thumbnail generation is Android-only.
class ClipThumbnail extends StatelessWidget {
  const ClipThumbnail({super.key, required this.filePath});

  final String filePath;

  @override
  Widget build(BuildContext context) => const _ThumbnailPlaceholder();
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(child: Icon(Icons.movie_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );
}

/// No native thumbnailer on this platform.
Future<String?> generateClipThumbnailTo(
  String videoPath,
  String outputPath, {
  int maxEdge = 320,
  int quality = 70,
}) async =>
    null;
