import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/data_export/csv_writer.dart';
import 'package:vincere_handball/features/data_export/export_rows.dart';
import 'package:vincere_handball/features/data_export/sportscode_xml_writer.dart';
import 'package:xml/xml.dart';

ExportRow row({String id = 'c1', List<ExportTag> tags = const [], String note = '', String player = ''}) => ExportRow(
      clipId: id,
      session: 'Jornada 3',
      sessionDate: DateTime(2026, 3, 7),
      startSeconds: 12.5,
      durationSeconds: 8,
      tags: tags,
      note: note,
      player: player,
      number: player.isEmpty ? null : 7,
    );

void main() {
  group('csv', () {
    test('escapes separator, quotes and line breaks', () {
      expect(csvCell('a;b'), '"a;b"');
      expect(csvCell('di "hola"'), '"di ""hola"""');
      expect(csvCell('l1\nl2'), '"l1\nl2"');
      expect(csvCell('a,b', separator: ','), '"a,b"');
      expect(csvCell('a,b'), 'a,b');
    });

    test('neutralises formulas but keeps numbers', () {
      expect(csvCell('=SUM(A1)'), "'=SUM(A1)");
      expect(csvCell('@x'), "'@x");
      expect(csvCell('-3'), '-3');
      expect(csvCell('+7,5'), '+7,5');
      expect(csvCell('-gol'), "'-gol");
    });

    test('uses CRLF, header and accents; BOM in bytes', () {
      final csv = buildCsv([row(note: 'Pivote: ¡gran jugada, mañana!', player: 'Íñigo')]);
      final lines = csv.split('\r\n');
      expect(lines.first, csvHeader.join(';'));
      expect(csvHeader, isNot(contains('quick_notes')));
      expect(csvHeader.last, 'period');
      expect(lines[1], contains('Íñigo'));
      expect(lines[1], contains('12,5'));
      expect(lines.last, isEmpty);
      expect(csvBytes(csv).take(3), [0xEF, 0xBB, 0xBF]);
    });

    test('separator by locale', () {
      expect(csvSeparatorFor('es'), ';');
      expect(csvSeparatorFor('ca'), ';');
      expect(csvSeparatorFor('en'), ',');
      expect(buildCsv([row()], separator: ',').split('\r\n')[1], contains('12.5'));
    });
  });

  group('xml', () {
    const gol = ExportTag(name: 'Gol', color: 0xFFFF0000);
    const par = ExportTag(name: 'Parada <7m>', color: 0xFF00FF00);

    test('is well formed and has one instance per (clip, tag)', () {
      final xml = buildSportscodeXml([
        row(id: 'a', tags: const [gol, par], note: 'Con & "comillas" \'x\''),
        row(id: 'b', tags: const [gol], player: 'Íñigo'),
        row(id: 'c', tags: const [par, gol, par]),
      ]);
      final doc = XmlDocument.parse(xml);
      expect(doc.findAllElements('instance').length, 2 + 1 + 3);
      expect(doc.findAllElements('row').length, 2);
      final red = doc.findAllElements('row').first;
      expect(red.getElement('R')!.innerText, '65535');
      expect(red.getElement('G')!.innerText, '0');
      expect(doc.findAllElements('text').map((e) => e.innerText), contains('Con & "comillas" \'x\''));
      expect(doc.findAllElements('code').map((e) => e.innerText), contains('Parada <7m>'));
    });

    test('untagged clip still yields one instance', () {
      final doc = XmlDocument.parse(buildSportscodeXml([row()]));
      expect(doc.findAllElements('instance').length, 1);
    });

    test('drops characters invalid in XML 1.0', () {
      expect(xmlEscape('a\u0000b\u0008c\u000Bd￾e\u0009f'), 'abcde\tf');
      expect(xmlEscape('<&>"\''), '&lt;&amp;&gt;&quot;&apos;');
      expect(() => XmlDocument.parse(buildSportscodeXml([row(tags: const [gol], note: 'x\u0001y')])), returnsNormally);
    });
  });

  test('the period of a match goes in the last CSV column and in the XML group "Parte"', () {
    final rows = [
      ExportRow(clipId: 'a', session: 's', sessionDate: DateTime(2026), period: 3),
      row(id: 'b'),
    ];
    final lines = buildCsv(rows).split('\r\n');
    expect(lines[1].split(';').last, '3');
    expect(lines[2].split(';').last, isEmpty);
    expect(rows.first.copyWith(collection: 'c').period, 3);

    final doc = XmlDocument.parse(buildSportscodeXml(rows));
    final periods = [
      for (final label in doc.findAllElements('label'))
        if (label.getElement('group')!.innerText == 'Parte') label.getElement('text')!.innerText,
    ];
    expect(periods, ['3']);
  });

  test('exportFileName', () {
    expect(exportFileName('Final: A/B?', DateTime(2026, 1, 5), 'csv'), 'Vincere_Final_AB_20260105.csv');
    expect(exportFileName('   ', DateTime(2026, 1, 5), 'xml'), 'Vincere_datos_20260105.xml');
    final long = exportFileName('x' * 100, DateTime(2026, 1, 5), 'csv');
    expect(long.length, 'Vincere_'.length + 60 + '_20260105.csv'.length);
  });
}
