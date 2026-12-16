import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

import '../../../core/media/media_store.dart';
import '../../../core/media/media_store_web.dart';
import 'clip_store.dart';

ClipStore createPlatformClipStore({ClipCatalog? catalog}) =>
    catalog == null ? _BlobClipStore() : _LibraryClipStore(catalog, createMediaStore());

/// A web library clip: [path] is its media ref, empty when the file is on another device.
StoredClip openStoredClip(String clipId, String path, int length) =>
    _LibraryClip(clipId, path, length, createMediaStore())..prepare().ignore();

/// Web: bytes stay in memory as a Blob and play through an object URL. Lost on reload (D15).
class _BlobClipStore implements ClipStore {
  @override
  Future<StoredClip> store(String clipId, Uint8List bytes) async {
    final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: 'video/mp4'));
    return _BlobClip(clipId, web.URL.createObjectURL(blob), bytes.length);
  }
}

class _BlobClip implements StoredClip {
  _BlobClip(this.clipId, this.url, this.length);

  @override
  final String clipId;
  final String url;
  @override
  final int length;

  @override
  VideoPlayerController createPlayer() => VideoPlayerController.networkUrl(Uri.parse(url));

  @override
  bool get canDownload => true;

  @override
  String? get filePath => null;

  @override
  Future<void> download(String fileName) async => _saveThroughBrowser(url, fileName);

  @override
  Future<Uint8List?> thumbnail() => _grabFrame(url);

  @override
  Future<void> release() async => web.URL.revokeObjectURL(url);
}

/// With a library, a received clip is also kept in the media store; when that is not possible
/// (no space, no storage) it stays in memory like without one.
class _LibraryClipStore implements ClipStore {
  _LibraryClipStore(this._catalog, this._media);

  final ClipCatalog _catalog;
  final MediaStore _media;

  @override
  Future<StoredClip> store(String clipId, Uint8List bytes) async {
    try {
      // The catalog speaks paths: the key is its `clips/<session>/<id>.mp4` tail.
      final path = await _catalog.pathFor(clipId);
      final ref = await _media.write(path.substring(path.lastIndexOf('clips/')), Stream.value(bytes));
      await _catalog.added(clipId, ref, bytes);
      final clip = _LibraryClip(clipId, ref, bytes.length, _media);
      await clip.prepare();
      return clip;
    } catch (_) {
      return _BlobClipStore().store(clipId, bytes);
    }
  }
}

/// A clip of the browser library (OPFS). Its object URL belongs to the media store.
class _LibraryClip implements StoredClip, PreparableClip {
  _LibraryClip(this.clipId, this.ref, this.length, this._store);

  @override
  final String clipId;
  final String ref;
  @override
  final int length;
  final MediaStore _store;
  String? _url;

  @override
  Future<void> prepare() async {
    if (ref.isEmpty) return;
    _url = await _store.playableUri(ref);
  }

  @override
  VideoPlayerController createPlayer() => VideoPlayerController.networkUrl(Uri.parse(_url ?? ''));

  @override
  bool get canDownload => ref.isNotEmpty;

  @override
  String? get filePath => ref;

  @override
  Future<void> download(String fileName) async {
    await prepare();
    if (_url case final url?) _saveThroughBrowser(url, fileName);
  }

  @override
  Future<Uint8List?> thumbnail() async {
    await prepare();
    final url = _url;
    return url == null ? null : _grabFrame(url);
  }

  @override
  Future<void> release() async {}
}

void _saveThroughBrowser(String url, String fileName) {
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.append(a);
  a.click();
  a.remove();
}

/// Loads [url] into an offscreen video element, seeks to ~1 s and draws that frame to a canvas.
Future<Uint8List?> _grabFrame(String url) async {
  const width = 192;
  const timeout = Duration(seconds: 10);
  final video = web.HTMLVideoElement()
    ..muted = true
    ..playsInline = true
    ..preload = 'auto';
  final loaded = _next(web.EventStreamProviders.loadedDataEvent, video, timeout);
  video.src = url;
  try {
    await loaded;
    final d = video.duration;
    final at = d.isFinite && d > 0 ? math.min(1.0, d / 2) : 0.0;
    if (at > 0) {
      final seeked = _next(web.EventStreamProviders.seekedEvent, video, timeout);
      video.currentTime = at;
      await seeked;
    }
    final (w, h) = (video.videoWidth, video.videoHeight);
    if (w == 0 || h == 0) return null;
    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = (width * h / w).round();
    (canvas.getContext('2d')! as web.CanvasRenderingContext2D).drawImage(video, 0, 0, canvas.width, canvas.height);
    return UriData.parse(canvas.toDataURL('image/jpeg', 0.75.toJS)).contentAsBytes();
  } catch (_) {
    return null;
  } finally {
    video.removeAttribute('src');
    video.load();
  }
}

/// The next [event] on [video], failing on a media error or after [timeout]. Both listeners are
/// always cancelled, so a failed grab doesn't keep the element alive.
Future<void> _next(
  web.EventStreamProvider<web.Event> event,
  web.HTMLVideoElement video,
  Duration timeout,
) {
  final done = Completer<void>();
  final subs = [
    event.forTarget(video).listen((_) => done.isCompleted ? null : done.complete()),
    web.EventStreamProviders.errorEvent.forTarget(video).listen(
          (_) => done.isCompleted ? null : done.completeError(StateError('video error')),
        ),
  ];
  return done.future.timeout(timeout).whenComplete(() {
    for (final s in subs) {
      s.cancel();
    }
  });
}
