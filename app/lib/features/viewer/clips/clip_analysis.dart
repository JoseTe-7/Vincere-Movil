import 'clip_analysis_stub.dart'
    if (dart.library.io) 'clip_analysis_io.dart' as platform;

/// Version written to the analysis sidecar. Readers ignore unknown fields so it can grow.
const clipAnalysisSchemaVersion = 1;

/// Allowed playback rates of a [SpeedSegment].
const speedRates = <double>[0.25, 0.5, 1, 2];

/// A stretch of the (trimmed) clip played at [rate]. Times are relative to the trimmed clip.
class SpeedSegment {
  const SpeedSegment({required this.startMs, required this.endMs, required this.rate});

  final int startMs;
  final int endMs;
  final double rate;

  SpeedSegment copyWith({int? startMs, int? endMs, double? rate}) =>
      SpeedSegment(startMs: startMs ?? this.startMs, endMs: endMs ?? this.endMs, rate: rate ?? this.rate);

  bool covers(int ms) => ms >= startMs && ms < endMs;

  Map<String, Object> toJson() => {'startMs': startMs, 'endMs': endMs, 'rate': rate};

  static SpeedSegment? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final start = raw['startMs'], end = raw['endMs'], rate = raw['rate'];
    if (start is! num || end is! num || rate is! num || end <= start) return null;
    return SpeedSegment(startMs: start.toInt(), endMs: end.toInt(), rate: rate.toDouble().clamp(0.1, 4).toDouble());
  }
}

/// The picture stops at [atMs] for [holdMs] (relative to the trimmed clip).
class FreezePoint {
  const FreezePoint({required this.atMs, required this.holdMs});

  final int atMs;
  final int holdMs;

  FreezePoint copyWith({int? atMs, int? holdMs}) =>
      FreezePoint(atMs: atMs ?? this.atMs, holdMs: holdMs ?? this.holdMs);

  Map<String, Object> toJson() => {'atMs': atMs, 'holdMs': holdMs};

  static FreezePoint? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final at = raw['atMs'], hold = raw['holdMs'];
    if (at is! num || hold is! num || hold <= 0) return null;
    return FreezePoint(atMs: at.toInt(), holdMs: hold.toInt());
  }
}

/// Timeline analysis of a clip (speed changes, freezes), stored in a versioned JSON
/// sidecar beside the clip. All times are relative to the trimmed clip. The editor previews it and
/// the native `trimAnnotate` export bakes speed and freezes into the saved MP4.
class ClipAnalysis {
  const ClipAnalysis({
    this.speedSegments = const [],
    this.freezePoints = const [],
  });

  final List<SpeedSegment> speedSegments;
  final List<FreezePoint> freezePoints;

  bool get isEmpty => speedSegments.isEmpty && freezePoints.isEmpty;

  ClipAnalysis copyWith({List<SpeedSegment>? speedSegments, List<FreezePoint>? freezePoints}) =>
      ClipAnalysis(
        speedSegments: speedSegments ?? this.speedSegments,
        freezePoints: freezePoints ?? this.freezePoints,
      );

  Map<String, Object> toJson() => {
        'schemaVersion': clipAnalysisSchemaVersion,
        'speedSegments': [for (final s in speedSegments) s.toJson()],
        'freezePoints': [for (final f in freezePoints) f.toJson()],
      };

  /// Tolerant reader: legacy files may still hold a `notes` list, which is ignored. Unknown or damaged entries are skipped, never thrown.
  static ClipAnalysis fromJson(Object? raw) {
    if (raw is! Map) return const ClipAnalysis();
    List<T> read<T>(String key, T? Function(Object?) parse) {
      final list = raw[key];
      if (list is! List) return <T>[];
      return [
        for (final item in list)
          if (parse(item) case final T value) value,
      ];
    }

    return ClipAnalysis(
      speedSegments: read('speedSegments', SpeedSegment.fromJson),
      freezePoints: read('freezePoints', FreezePoint.fromJson),
    );
  }
}

/// Platform facade for the analysis sidecar (`<clip>.analysis.json`). Browser builds use a no-op.
abstract final class ClipAnalysisStore {
  static String sidecarPath(String clipPath) => '$clipPath.analysis.json';

  static Future<ClipAnalysis> load(String clipPath) async =>
      ClipAnalysis.fromJson(await platform.ClipAnalysisStorePlatform.read(sidecarPath(clipPath)));

  /// Saves [analysis]; an empty analysis removes the sidecar.
  static Future<void> save(String clipPath, ClipAnalysis analysis) => analysis.isEmpty
      ? platform.ClipAnalysisStorePlatform.remove(sidecarPath(clipPath))
      : platform.ClipAnalysisStorePlatform.write(sidecarPath(clipPath), analysis.toJson());

  static Future<void> delete(String clipPath) => platform.ClipAnalysisStorePlatform.remove(sidecarPath(clipPath));
}
