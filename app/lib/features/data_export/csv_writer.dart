import 'dart:convert';

import 'export_rows.dart';

const csvHeader = [
  'clip_id',
  'session',
  'session_date',
  'team',
  'opponent',
  'start_s',
  'end_s',
  'duration_s',
  'category',
  'player',
  'number',
  'rating',
  'note',
  'recopilacion',
  'period',
];

/// ';' for locales that write decimals with a comma (es, ca, fr, de…), ',' otherwise, so Excel
/// opens the file in columns in either case.
String csvSeparatorFor(String languageCode) {
  const comma = {'en', 'ja', 'zh', 'ko', 'th', 'he', 'hi'};
  return comma.contains(languageCode.toLowerCase()) ? ',' : ';';
}

final _numeric = RegExp(r'^[+-]?\d+([.,]\d+)?$');

/// One RFC 4180 cell: quoted when it holds the separator, a quote or a line break (quotes are
/// doubled). Text starting with = + - @ gets a leading ' so spreadsheets do not run it as a
/// formula; plain numbers are left alone.
String csvCell(String value, {String separator = ';'}) {
  var v = value;
  if (v.isNotEmpty && '=+-@\t\r'.contains(v[0]) && !_numeric.hasMatch(v)) v = "'$v";
  final needsQuotes = v.contains(separator) || v.contains('"') || v.contains('\n') || v.contains('\r');
  return needsQuotes ? '"${v.replaceAll('"', '""')}"' : v;
}

String _num(double v, String separator) {
  final s = v.toStringAsFixed(1);
  return separator == ';' ? s.replaceFirst('.', ',') : s;
}

String _date(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

/// The CSV text (CRLF line ends, no BOM; see [csvBytes]).
String buildCsv(List<ExportRow> rows, {String separator = ';'}) {
  final out = StringBuffer();
  void line(List<String> cells) {
    out
      ..writeAll([for (final c in cells) csvCell(c, separator: separator)], separator)
      ..write('\r\n');
  }

  line(csvHeader);
  for (final r in rows) {
    line([
      r.clipId,
      r.session,
      _date(r.sessionDate),
      r.team,
      r.opponent,
      _num(r.startSeconds, separator),
      _num(r.endSeconds, separator),
      _num(r.durationSeconds, separator),
      r.tags.map((t) => t.name).join(' | '),
      r.player,
      r.number?.toString() ?? '',
      r.rating,
      r.note,
      r.collection,
      r.period?.toString() ?? '',
    ]);
  }
  return out.toString();
}

/// UTF-8 bytes with the BOM Excel needs to read tildes and ñ correctly.
List<int> csvBytes(String csv) => [0xEF, 0xBB, 0xBF, ...utf8.encode(csv)];
