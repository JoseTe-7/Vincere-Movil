import 'package:flutter/foundation.dart';

/// A tag attached to an exported clip. [color] is ARGB (0xAARRGGBB).
@immutable
class ExportTag {
  const ExportTag({required this.name, this.color = 0xFF1E5BFF});

  final String name;
  final int color;
}

/// One clip flattened for CSV / XML export. Plain Dart: no Drift, Flutter widgets or Riverpod, so
/// the writers are pure and the module can be lifted into another app as is.
@immutable
class ExportRow {
  const ExportRow({
    required this.clipId,
    required this.session,
    required this.sessionDate,
    this.team = '',
    this.opponent = '',
    this.startSeconds = 0,
    this.durationSeconds = 0,
    this.tags = const [],
    this.player = '',
    this.number,
    this.rating = '',
    this.note = '',
    this.collection = '',
    this.period,
  });

  final String clipId;
  final String session;
  final DateTime sessionDate;
  final String team;
  final String opponent;

  /// Offset of the clip inside its session, in seconds.
  final double startSeconds;
  final double durationSeconds;
  final List<ExportTag> tags;
  final String player;
  final int? number;
  final String rating;
  final String note;

  /// Name of the collection (recopilación) the clip is exported from, if any.
  final String collection;

  /// Period of the match the clip belongs to (1, 2, 3...), when it comes from one.
  final int? period;

  double get endSeconds => startSeconds + durationSeconds;

  ExportRow copyWith({String? collection}) => ExportRow(
        clipId: clipId,
        session: session,
        sessionDate: sessionDate,
        team: team,
        opponent: opponent,
        startSeconds: startSeconds,
        durationSeconds: durationSeconds,
        tags: tags,
        player: player,
        number: number,
        rating: rating,
        note: note,
        collection: collection ?? this.collection,
        period: period,
      );
}

/// `Vincere_<name>_<yyyyMMdd>.<extension>` with the name stripped of characters that are invalid
/// in file names and cut to 60 characters.
String exportFileName(String name, DateTime date, String extension) {
  var safe = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F]'), '')
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .trim();
  if (safe.length > 60) safe = safe.substring(0, 60);
  safe = safe.replaceAll(RegExp(r'^[_.]+|[_.]+$'), '');
  if (safe.isEmpty) safe = 'datos';
  String two(int v) => v.toString().padLeft(2, '0');
  final stamp = '${date.year.toString().padLeft(4, '0')}${two(date.month)}${two(date.day)}';
  return 'Vincere_${safe}_$stamp.$extension';
}
