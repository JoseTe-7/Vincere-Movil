import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/youtube_live/youtube_marks.dart';
import 'package:vincere_handball/features/youtube_live/youtube_url.dart';

void main() {
  test('reads the id of every kind of link', () {
    const id = 'dQw4w9WgXcQ';
    for (final input in [
      id,
      '  $id ',
      'https://www.youtube.com/watch?v=$id',
      'https://youtube.com/watch?list=PL1&v=$id&t=42s',
      'http://m.youtube.com/watch?v=$id',
      'youtube.com/watch?v=$id',
      'https://youtu.be/$id?si=abc',
      'youtu.be/$id',
      'https://www.youtube.com/live/$id?feature=share',
      'https://youtube.com/shorts/$id',
      'https://www.youtube.com/embed/$id',
      'https://www.youtube-nocookie.com/embed/$id',
      'https://music.youtube.com/watch?v=$id',
      'Mira esto https://youtu.be/$id\n',
    ]) {
      expect(youtubeVideoId(input), id, reason: input);
    }
  });

  test('rejects what is not a video', () {
    for (final input in [
      '',
      'hola',
      'https://vimeo.com/123456',
      'https://notyoutube.com/watch?v=dQw4w9WgXcQ',
      'https://youtube.com.evil.example/watch?v=dQw4w9WgXcQ',
      'https://www.youtube.com/watch',
      'https://www.youtube.com/watch?v=short',
      'https://www.youtube.com/@channel',
      'javascript://youtube.com/watch?v=dQw4w9WgXcQ',
    ]) {
      expect(youtubeVideoId(input), isNull, reason: input);
    }
  });

  test('mark windows are clamped to the video and never empty', () {
    expect(markWindow(20000, preSeconds: 5, postSeconds: 10), (startMs: 15000, endMs: 30000));
    expect(markWindow(2000, preSeconds: 5, postSeconds: 3), (startMs: 0, endMs: 5000));
    expect(markWindow(59000, preSeconds: 5, postSeconds: 10, durationMs: 60000), (startMs: 54000, endMs: 60000));
    expect(markWindow(70000, preSeconds: 3, postSeconds: 3, durationMs: 60000), (startMs: 67000, endMs: 68000));
    expect(markTime(65000), '1:05');
    expect(markTime(3723000), '1:02:03');
    expect(markTagIds('["a","b"]'), ['a', 'b']);
    expect(markTagIds('broken'), isEmpty);
  });
}
