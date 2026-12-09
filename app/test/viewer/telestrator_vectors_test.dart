import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/viewer/clips/clip_analysis.dart';
import 'package:vincere_handball/features/viewer/clips/telestrator_timing.dart';

/// Runs the vectors shared with the native ports (test/vectors/telestrator_vectors.json).
TelestratorTiming _timing(Map<String, dynamic> j) => j['mode'] == 'window'
    ? TelestratorTiming.window(startMs: j['startMs'] as int, endMs: j['endMs'] as int)
    : TelestratorTiming.freeze(startMs: j['startMs'] as int, freezeMs: j['freezeMs'] as int?);

void main() {
  final vectors = jsonDecode(File('test/vectors/telestrator_vectors.json').readAsStringSync()) as Map<String, dynamic>;

  group('vectores compartidos', () {
    for (final v in (vectors['visible'] as List).cast<Map<String, dynamic>>()) {
      test('telestratorVisible: ${v['name']}', () {
        expect(
          telestratorVisible(
            _timing(v['timing'] as Map<String, dynamic>),
            positionMs: v['positionMs'] as int,
            holdFrameMs: v['holdFrameMs'] as int?,
          ),
          v['expected'],
        );
      });
    }

    for (final v in (vectors['exportVisibility'] as List).cast<Map<String, dynamic>>()) {
      test('telestratorExportVisibility: ${v['name']}', () {
        expect(
          telestratorExportVisibility(
            _timing(v['timing'] as Map<String, dynamic>),
            trimStartMs: v['trimStartMs'] as int,
            trimEndMs: v['trimEndMs'] as int,
          ),
          v['expected'],
        );
      });
    }

    for (final v in (vectors['planFreezePoints'] as List).cast<Map<String, dynamic>>()) {
      test('planFreezePoints: ${v['name']}', () {
        final layers = <TelestratorElement>[
          for (final (i, l) in (v['layers'] as List).cast<Map<String, dynamic>>().indexed)
            TelestratorElement(
              id: 'l$i',
              atMs: _timing(l['timing'] as Map<String, dynamic>).startMs,
              strokes: const [
                {'color': 0xFFFF0000, 'points': [[0.1, 0.2], [0.3, 0.4]]},
              ],
              timing: _timing(l['timing'] as Map<String, dynamic>),
            ),
        ];
        final plan = planFreezePoints(
          manual: [
            for (final m in (v['manual'] as List).cast<Map<String, dynamic>>())
              FreezePoint(atMs: m['atMs'] as int, holdMs: m['holdMs'] as int),
          ],
          elements: layers,
          trimStartMs: v['trimStartMs'] as int,
          trimEndMs: v['trimEndMs'] as int,
          defaultHoldMs: (v['defaultHoldMs'] as int?) ?? telestratorFreezeDefaultMs,
        );
        expect(
          [for (final f in plan) {'atMs': f.atMs, 'holdMs': f.holdMs}],
          (v['expected'] as List).cast<Map<String, dynamic>>(),
        );
      });
    }
  });
}
