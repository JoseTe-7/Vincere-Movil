import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/build_flavor.dart';
import 'youtube_player_web.dart' if (dart.library.io) 'youtube_player_stub.dart' as platform;

/// An embedded YouTube player. Notifies when [ready] or [errorCode] change; the position is polled.
abstract class YoutubePlayer extends ChangeNotifier {
  /// The video surface. Build it once per player.
  Widget buildView(BuildContext context);

  bool get ready;

  /// The IFrame API error: 2 bad id, 5 playback, 100 gone or private, 101/150 embedding disabled.
  int? get errorCode;

  int get positionMs;

  /// 0 while unknown (not started, or a running live stream).
  int get durationMs;

  void seekTo(int ms);
  void play();
  void pause();

  /// Off while a menu or dialog is over the page: the embedded frame would swallow its clicks.
  void setInteractive(bool interactive) {}
}

typedef YoutubePlayerFactory = YoutubePlayer Function(String videoId);

/// Null where there is no embeddable player. The LAN bundle must not reach YouTube: the constant
/// drops the web implementation from it.
final youtubePlayerFactoryProvider =
    Provider<YoutubePlayerFactory?>((_) => kIsLanViewer ? null : platform.youtubePlayerFactory);
