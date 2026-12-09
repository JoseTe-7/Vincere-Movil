import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../l10n/app_localizations.dart';

/// Minimal player for a downloaded public clip: tap to play/pause, drag the bar to seek.
class PublicPlayerPage extends StatefulWidget {
  const PublicPlayerPage({super.key, required this.path, required this.title});

  final String path;
  final String title;

  @override
  State<PublicPlayerPage> createState() => _PublicPlayerPageState();
}

class _PublicPlayerPageState extends State<PublicPlayerPage> {
  late final VideoPlayerController _controller = VideoPlayerController.file(File(widget.path));
  late final Future<void> _ready = _controller.initialize().then((_) => _controller.play());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: FutureBuilder<void>(
          future: _ready,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text(l10n.clubPublicPlayerError));
            if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            return Column(children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _controller.value.isPlaying ? _controller.pause() : _controller.play()),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: Stack(alignment: Alignment.center, children: [
                        VideoPlayer(_controller),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 180),
                          opacity: _controller.value.isPlaying ? 0 : 1,
                          child: const Icon(Icons.play_circle_fill_rounded, size: 72, color: Colors.white70),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: VideoProgressIndicator(_controller, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 12)),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
