import 'export_rows.dart';

/// Escapes text for XML 1.0: & < > " ' become entities and characters that XML cannot hold
/// (control codes, lone surrogates, U+FFFE/FFFF) are dropped.
String xmlEscape(String value) {
  final b = StringBuffer();
  for (final c in value.runes) {
    final valid = c == 0x9 ||
        c == 0xA ||
        c == 0xD ||
        (c >= 0x20 && c <= 0xD7FF) ||
        (c >= 0xE000 && c <= 0xFFFD) ||
        (c >= 0x10000 && c <= 0x10FFFF);
    if (!valid) continue;
    switch (c) {
      case 0x26:
        b.write('&amp;');
      case 0x3C:
        b.write('&lt;');
      case 0x3E:
        b.write('&gt;');
      case 0x22:
        b.write('&quot;');
      case 0x27:
        b.write('&apos;');
      default:
        b.writeCharCode(c);
    }
  }
  return b.toString();
}

String _secs(double v) => v.toStringAsFixed(2);

/// Sportscode-style XML: one `<instance>` per (clip, tag); a clip without tags becomes a single
/// instance coded [untaggedCode]. Labels carry player, rating, note and session.
String buildSportscodeXml(
  List<ExportRow> rows, {
  String untaggedCode = 'Clip',
  String groupPlayer = 'Jugador',
  String groupRating = 'Valoración',
  String groupNote = 'Nota',
  String groupSession = 'Sesión',
  String groupTeam = 'Equipo',
  String groupPeriod = 'Parte',
}) {
  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<file>')
    ..writeln('<SESSION_INFO>')
    ..writeln('<start_time>${xmlEscape(rows.isEmpty ? '' : rows.first.sessionDate.toIso8601String())}</start_time>')
    ..writeln('</SESSION_INFO>')
    ..writeln('<ALL_INSTANCES>');
  final colors = <String, int>{};
  var id = 0;
  void label(String group, String text) {
    if (text.trim().isEmpty) return;
    out.writeln('<label><group>${xmlEscape(group)}</group><text>${xmlEscape(text)}</text></label>');
  }

  for (final r in rows) {
    final codes = r.tags.isEmpty ? [const ExportTag(name: '', color: 0xFF9E9E9E)] : r.tags;
    for (final t in codes) {
      final code = t.name.trim().isEmpty ? untaggedCode : t.name;
      colors.putIfAbsent(code, () => t.color);
      id++;
      out
        ..writeln('<instance>')
        ..writeln('<ID>$id</ID>')
        ..writeln('<start>${_secs(r.startSeconds)}</start>')
        ..writeln('<end>${_secs(r.endSeconds)}</end>')
        ..writeln('<code>${xmlEscape(code)}</code>');
      label(groupPlayer, r.number == null ? r.player : '${r.number} ${r.player}'.trim());
      label(groupRating, r.rating);
      label(groupNote, r.note);
      label(groupSession, r.session);
      label(groupTeam, r.team);
      label(groupPeriod, r.period?.toString() ?? '');
      out.writeln('</instance>');
    }
  }
  out
    ..writeln('</ALL_INSTANCES>')
    ..writeln('<ROWS>');
  for (final e in colors.entries) {
    int ch(int shift) => ((e.value >> shift) & 0xFF) * 257; // 8-bit -> 0..65535
    out.writeln('<row><code>${xmlEscape(e.key)}</code><R>${ch(16)}</R><G>${ch(8)}</G><B>${ch(0)}</B></row>');
  }
  out
    ..writeln('</ROWS>')
    ..writeln('</file>');
  return out.toString();
}
