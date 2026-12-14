/// The 11-character id of the video in [input]: a watch, youtu.be, live, shorts or embed link (with
/// or without scheme, extra parameters or surrounding text) or the bare id. Null when there is none.
String? youtubeVideoId(String input) {
  final text = input.trim();
  if (_id.hasMatch(text)) return text;
  // Shared text often wraps the link ("Look at this https://youtu.be/…").
  for (final word in text.split(RegExp(r'\s+'))) {
    final found = _fromUrl(word);
    if (found != null) return found;
  }
  return null;
}

final _id = RegExp(r'^[A-Za-z0-9_-]{11}$');

const _hosts = {'youtube.com', 'youtube-nocookie.com', 'youtu.be'};

String? _fromUrl(String word) {
  final uri = Uri.tryParse(word.contains('://') ? word : 'https://$word');
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) return null;
  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^(www|m|music|gaming)\.'), '');
  if (!_hosts.contains(host)) return null;
  final path = [for (final s in uri.pathSegments) if (s.isNotEmpty) s];
  String? candidate;
  if (host == 'youtu.be') {
    candidate = path.firstOrNull;
  } else if (path.length >= 2 && const {'live', 'shorts', 'embed', 'v'}.contains(path.first)) {
    candidate = path[1];
  } else if (path.firstOrNull == 'watch') {
    candidate = uri.queryParameters['v'];
  }
  return candidate != null && _id.hasMatch(candidate) ? candidate : null;
}
