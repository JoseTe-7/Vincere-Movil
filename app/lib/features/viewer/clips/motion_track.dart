import 'dart:math' as math;
import 'dart:ui' show Offset;

/// One sample of a [MotionTrack]: [t] is milliseconds since the start of the drawing entry (the
/// paused frame the drawing belongs to), [x] and [y] are fractions of the video frame (0..1).
class MotionKey {
  const MotionKey(this.t, this.x, this.y);

  final int t;
  final double x;
  final double y;

  Offset get offset => Offset(x, y);

  @override
  bool operator ==(Object other) => other is MotionKey && other.t == t && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(t, x, y);

  @override
  String toString() => 'MotionKey($t, $x, $y)';
}

/// Position of a drawn element over time (dynamic telestrator). Pure data, no Flutter widgets, so
/// the same maths can be ported to the native exporters.
///
/// NATIVE CONTRACT (Android `ClipEditExporter.MotionTrack`, iOS `ClipMedia.MotionTrack`):
///  * keys are sorted by strictly increasing `t`; x/y are clamped to 0..1;
///  * `t` outside the key range clamps to the first / last key (the element rests there);
///  * fewer than 4 keys: linear interpolation between the bracketing keys;
///  * 4 or more keys: centripetal Catmull-Rom (alpha 0.5, Barry-Goldman form) on the bracketing
///    segment `P1 -> P2`; the missing outer neighbours are mirrored (`P0 = 2*P1 - P2` on the first
///    segment, `P3 = 2*P2 - P1` on the last) and the time fraction `u = (t - t1) / (t2 - t1)` is
///    mapped linearly on the knot interval `[k1, k2]`; the result is clamped to 0..1;
///  * an element is translated by `pos(t) - anchor`, where `anchor` is the position it was drawn at
///    (the first key).
///
/// Reference vectors live in `test/viewer/motion_track_test.dart`.
class MotionTrack {
  MotionTrack(Iterable<MotionKey> keys) : keys = List<MotionKey>.unmodifiable(_normalise(keys));

  /// Normalised keys: sorted, strictly increasing `t`, x/y in 0..1.
  final List<MotionKey> keys;

  static const maxKeys = 200;
  static const simplifyEpsilon = 0.004;
  static const minSampleGapMs = 60;

  bool get isEmpty => keys.isEmpty;
  bool get isNotEmpty => keys.isNotEmpty;
  MotionKey get first => keys.first;
  MotionKey get last => keys.last;
  int get durationMs => keys.isEmpty ? 0 : keys.last.t;

  static List<MotionKey> _normalise(Iterable<MotionKey> input) {
    final sorted = [
      for (final k in input)
        if (k.t >= 0 && k.x.isFinite && k.y.isFinite) MotionKey(k.t, _unit(k.x), _unit(k.y)),
    ]..sort((a, b) => a.t.compareTo(b.t));
    final out = <MotionKey>[];
    for (final k in sorted) {
      if (out.isNotEmpty && out.last.t == k.t) {
        out[out.length - 1] = k; // same instant: the latest sample wins
      } else {
        out.add(k);
      }
    }
    return out;
  }

  static double _unit(double v) => v.clamp(0.0, 1.0).toDouble();

  /// Position at [tMs]; [tMs] outside the keys clamps to the first / last position.
  Offset at(int tMs) {
    if (keys.isEmpty) return Offset.zero;
    if (tMs <= keys.first.t) return keys.first.offset;
    if (tMs >= keys.last.t) return keys.last.offset;
    var lo = 0, hi = keys.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (keys[mid].t <= tMs) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final a = keys[lo], b = keys[hi];
    final u = (tMs - a.t) / (b.t - a.t);
    if (keys.length < 4) return _lerp(a.offset, b.offset, u);
    final p0 = lo > 0 ? keys[lo - 1].offset : a.offset * 2 - b.offset;
    final p3 = hi + 1 < keys.length ? keys[hi + 1].offset : b.offset * 2 - a.offset;
    final r = _catmullRom(p0, a.offset, b.offset, p3, u);
    return Offset(_unit(r.dx), _unit(r.dy));
  }

  /// Displacement of the element at [tMs] relative to where it was drawn.
  Offset offsetAt(int tMs, Offset anchor) => at(tMs) - anchor;

  static Offset _lerp(Offset a, Offset b, double u) => Offset(a.dx + (b.dx - a.dx) * u, a.dy + (b.dy - a.dy) * u);

  static double _knot(Offset a, Offset b) => math.sqrt(math.max((b - a).distance, 1e-6));

  static Offset _catmullRom(Offset p0, Offset p1, Offset p2, Offset p3, double u) {
    const k0 = 0.0;
    final k1 = k0 + _knot(p0, p1);
    final k2 = k1 + _knot(p1, p2);
    final k3 = k2 + _knot(p2, p3);
    final k = k1 + (k2 - k1) * u;
    Offset mix(Offset a, Offset b, double ka, double kb) =>
        a * ((kb - k) / (kb - ka)) + b * ((k - ka) / (kb - ka));
    final a1 = mix(p0, p1, k0, k1);
    final a2 = mix(p1, p2, k1, k2);
    final a3 = mix(p2, p3, k2, k3);
    final b1 = mix(a1, a2, k0, k2);
    final b2 = mix(a2, a3, k1, k3);
    return mix(b1, b2, k1, k2);
  }

  /// Same track with every key moved by [delta] (the element was dragged statically).
  MotionTrack shifted(Offset delta) => MotionTrack([for (final k in keys) MotionKey(k.t, k.x + delta.dx, k.y + delta.dy)]);

  /// Keeps only the keys before [tMs] (used when a new recording takes over from [tMs]).
  List<MotionKey> keysBefore(int tMs) => [for (final k in keys) if (k.t < tMs) k];

  // region Simplification

  /// Reduces raw finger samples: drops samples closer than [minSampleGapMs] to the previous kept
  /// one, runs Ramer-Douglas-Peucker with [simplifyEpsilon] and caps the result at [maxKeys] keys
  /// (the tolerance grows until it fits). First and last samples are always kept.
  ///
  /// The RDP distance is the "synchronised" one: how far a sample is from where the straight
  /// segment between the kept neighbours would be *at the same instant*, so pauses and speed
  /// changes of the gesture survive, not only its shape.
  static MotionTrack simplify(Iterable<MotionKey> raw, {double epsilon = simplifyEpsilon, int limit = maxKeys}) {
    final samples = _normalise(raw);
    if (samples.length <= 2) return MotionTrack(samples);
    final spaced = <MotionKey>[samples.first];
    for (var i = 1; i < samples.length - 1; i++) {
      if (samples[i].t - spaced.last.t >= minSampleGapMs) spaced.add(samples[i]);
    }
    final lastSample = samples.last;
    if (lastSample.t - spaced.last.t < minSampleGapMs && spaced.length > 1) {
      spaced.removeLast(); // the final sample replaces a too-close predecessor
    }
    spaced.add(lastSample);
    var eps = epsilon;
    var kept = _rdp(spaced, eps);
    while (kept.length > limit && kept.length > 2) {
      eps *= 1.5;
      kept = _rdp(spaced, eps);
    }
    return MotionTrack(kept);
  }

  static List<MotionKey> _rdp(List<MotionKey> pts, double eps) {
    final keep = List<bool>.filled(pts.length, false);
    keep[0] = true;
    keep[pts.length - 1] = true;
    final stack = <(int, int)>[(0, pts.length - 1)];
    while (stack.isNotEmpty) {
      final (s, e) = stack.removeLast();
      if (e - s < 2) continue;
      var worst = -1.0;
      var index = -1;
      final a = pts[s], b = pts[e];
      for (var i = s + 1; i < e; i++) {
        final u = (pts[i].t - a.t) / (b.t - a.t);
        final dx = pts[i].x - (a.x + (b.x - a.x) * u);
        final dy = pts[i].y - (a.y + (b.y - a.y) * u);
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > worst) {
          worst = d;
          index = i;
        }
      }
      if (worst > eps) {
        keep[index] = true;
        stack
          ..add((s, index))
          ..add((index, e));
      }
    }
    return [for (var i = 0; i < pts.length; i++) if (keep[i]) pts[i]];
  }

  // endregion

  // region JSON

  /// `[[t, x, y], ...]` as stored in the drawing sidecar and sent to the native exporters.
  List<List<num>> toJson() => [for (final k in keys) <num>[k.t, k.x, k.y]];

  /// Tolerant reader: invalid entries are skipped; returns null when nothing usable remains.
  static MotionTrack? fromJson(Object? raw) {
    if (raw is! List) return null;
    final keys = <MotionKey>[];
    for (final item in raw) {
      if (item is List && item.length >= 3 && item[0] is num && item[1] is num && item[2] is num) {
        keys.add(MotionKey((item[0] as num).round(), (item[1] as num).toDouble(), (item[2] as num).toDouble()));
      }
    }
    final track = keys.length > maxKeys ? MotionTrack.simplify(keys) : MotionTrack(keys);
    return track.isEmpty ? null : track;
  }

  // endregion
}

/// Collects finger samples while a clip plays and turns them into a [MotionTrack].
///
/// The element starts at [origin] (its position when the finger went down) and then follows the
/// finger by the same displacement, so the user can grab anywhere on the picture.
class MotionRecorder {
  MotionRecorder({required int startMs, required Offset origin, required Offset fingerStart, List<MotionKey> prefix = const []})
      : _origin = origin,
        _fingerStart = fingerStart,
        _prefix = List<MotionKey>.of(prefix),
        _raw = [MotionKey(startMs, origin.dx, origin.dy)];

  final Offset _origin;
  final Offset _fingerStart;
  final List<MotionKey> _prefix;
  final List<MotionKey> _raw;

  /// Samples collected so far (not simplified), prefixed by the keys that were kept.
  List<MotionKey> get rawKeys => [..._prefix, ..._raw];

  /// Registers the finger at [finger] at video time [tMs].
  void add(int tMs, Offset finger) {
    final pos = _origin + (finger - _fingerStart);
    final key = MotionKey(tMs, pos.dx, pos.dy);
    if (_raw.isNotEmpty && tMs < _raw.last.t) return; // video seeked backwards: ignore
    if (_raw.isNotEmpty && tMs == _raw.last.t) {
      _raw[_raw.length - 1] = key;
    } else {
      _raw.add(key);
    }
  }

  MotionTrack provisional() => MotionTrack(rawKeys);

  /// Simplified result; the kept [prefix] is not touched.
  MotionTrack finish() =>
      MotionTrack([..._prefix, ...MotionTrack.simplify(_raw, limit: math.max(2, MotionTrack.maxKeys - _prefix.length)).keys]);
}

/// Estimates the video position between the coarse updates of the platform player so a drawing can
/// follow the picture frame by frame. Pure maths: feed it samples, read the estimate.
class PlaybackClock {
  int _positionMs = 0;
  int _sampleAtMs = 0;
  double _speed = 1;
  bool _playing = false;

  /// Registers the player state observed at wall-clock [nowMs] (any monotonic millisecond clock).
  void sample({required int positionMs, required bool playing, required double speed, required int nowMs}) {
    _positionMs = positionMs;
    _sampleAtMs = nowMs;
    _playing = playing;
    _speed = speed;
  }

  /// Video position at wall-clock [nowMs]. Never runs more than [maxExtrapolationMs] ahead of the
  /// last sample, so a stalled player does not make the drawing drift away.
  int read(int nowMs, {int maxExtrapolationMs = 700}) {
    if (!_playing) return _positionMs;
    final elapsed = (nowMs - _sampleAtMs).clamp(0, maxExtrapolationMs).toInt();
    return _positionMs + (elapsed * _speed).round();
  }
}
