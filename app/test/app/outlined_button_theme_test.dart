import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/theme.dart';

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  final accents = <Color?>[null, const Color(0xFFEF4444), const Color(0xFFEAB308), const Color(0xFF6366F1)];
  final themes = <String, ThemeData Function(Color?)>{
    'claro': (a) => AppTheme.light(accent: a),
    'oscuro': (a) => AppTheme.dark(accent: a),
    'vincere': (a) => AppTheme.vincere(accent: a),
  };

  for (final e in themes.entries) {
    test('outlinedButtonTheme tonal sin borde (${e.key})', () {
      final style = e.value(null).outlinedButtonTheme.style!;
      expect(style.side!.resolve({}), BorderSide.none);
      expect(style.side!.resolve({WidgetState.pressed}), BorderSide.none);
      final bg = style.backgroundColor!.resolve({})!;
      expect(bg.a, greaterThan(0));
      final disabledBg = style.backgroundColor!.resolve({WidgetState.disabled})!;
      expect(disabledBg, e.value(null).colorScheme.surfaceContainerHighest);
    });

    for (final accent in accents) {
      test('outlinedButton texto >= 4.5:1 sobre todas las superficies (${e.key}, $accent)', () {
        final theme = e.value(accent);
        final style = theme.outlinedButtonTheme.style!;
        final fill = style.backgroundColor!.resolve({})!;
        final fg = style.foregroundColor!.resolve({})!;
        final icon = style.iconColor!.resolve({})!;
        final cs = theme.colorScheme;
        final surfaces = {
          'surface': cs.surface,
          'lowest': cs.surfaceContainerLowest,
          'low': cs.surfaceContainerLow,
          'container': cs.surfaceContainer,
          'high': cs.surfaceContainerHigh,
          'highest': cs.surfaceContainerHighest,
        };
        for (final s in surfaces.entries) {
          final bg = Color.alphaBlend(fill, s.value);
          expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '${e.key} ${s.key} texto');
          expect(_contrast(icon, bg), greaterThanOrEqualTo(4.5), reason: '${e.key} ${s.key} icono');
        }
      });
    }
  }
}
