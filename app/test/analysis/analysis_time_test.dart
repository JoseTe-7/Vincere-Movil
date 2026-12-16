import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/analysis/domain/analysis_time.dart';
import 'package:vincere_handball/features/analysis/domain/mark_format.dart';

void main() {
  test('a video mark is the window around its instant, moved by the adjustment', () {
    expect(resolveWindow(instantMs: 60000, preMs: 10000, postMs: 3000), (startMs: 50000, endMs: 63000));
    expect(resolveWindow(instantMs: 60000, preMs: 10000, postMs: 3000, adjustMs: -5000), (startMs: 45000, endMs: 58000));
  });

  test('a live mark is placed from the anchor of its half', () {
    ({int startMs, int endMs}) at({int period = 1, int? first, int? second, int? offset}) => resolveWindow(
          instantMs: 2000000,
          preMs: 10000,
          postMs: 3000,
          period: period,
          anchorFirstMs: first,
          anchorSecondMs: second,
          secondHalfOffsetMs: offset,
        );
    expect(at(first: 120000), (startMs: 2110000, endMs: 2123000));
    expect(at(period: 2, first: 120000, second: 2400000, offset: 1900000), (startMs: 2490000, endMs: 2503000));
    // Without the second anchor (or its kickoff) the first one is used.
    expect(at(period: 2, first: 120000, offset: 1900000), (startMs: 2110000, endMs: 2123000));
    expect(at(period: 2, first: 120000, second: 2400000), (startMs: 2110000, endMs: 2123000));
    // The second anchor never moves a first half mark.
    expect(at(first: 120000, second: 2400000, offset: 1900000), (startMs: 2110000, endMs: 2123000));
  });

  test('the window stays inside the video and outside marks come out empty', () {
    expect(resolveWindow(instantMs: 4000, preMs: 10000, postMs: 3000), (startMs: 0, endMs: 7000));
    expect(resolveWindow(instantMs: 59000, preMs: 10000, postMs: 3000, durationMs: 60000), (startMs: 49000, endMs: 60000));
    // A negative anchor ("it is here") puts early marks before the video.
    expect(resolveWindow(instantMs: 5000, preMs: 1000, postMs: 1000, anchorFirstMs: -60000), (startMs: 0, endMs: 0));
    expect(resolveWindow(instantMs: 90000, preMs: 1000, postMs: 1000, durationMs: 60000), (startMs: 60000, endMs: 60000));
    // Duration 0 (a running live stream) is not checked.
    expect(resolveWindow(instantMs: 90000, preMs: 1000, postMs: 1000, durationMs: 0), (startMs: 89000, endMs: 91000));
  });

  test('match time is the wall clock since the kickoff, negative if it went back', () {
    expect(matchElapsedMs(5000, 1000), 4000);
    expect(matchElapsedMs(1000, 5000), -4000);
  });

  test('mark ids and times are read', () {
    expect(markTagIds(null), isEmpty);
    expect(markTagIds('["a",1,"b"]'), ['a', 'b']);
    expect(markTime(3723000), '1:02:03');
  });
}
