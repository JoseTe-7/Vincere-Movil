import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../core/media/media_store.dart';
import 'telestrator_timing.dart';

/// Drawing layers in a [MediaStore] sidecar: the browser counterpart of the file sidecar, with the
/// same JSON (`version: 1`). Refs the store does not own (live clips held in memory, clips whose
/// file is on another device) keep nothing.
class SidecarDrawings {
  SidecarDrawings(this._store);

  static const suffix = '.drawings.json';

  final MediaStore _store;

  /// Writes are chained so concurrent read-modify-write cycles never lose a layer.
  Future<void> _queue = Future.value();

  Future<T> _serial<T>(Future<T> Function() action) {
    final run = _queue.then((_) => action());
    _queue = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  /// The layers, and whether the sidecar exists but cannot be read.
  Future<({List<TelestratorElement> layers, bool unreadable})> _read(String ref) async {
    final text = await _store.readSidecar(ref, suffix);
    if (text == null) return (layers: <TelestratorElement>[], unreadable: false);
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map && decoded['version'] == 1 && decoded['drawings'] is List) {
        return (layers: readLayers(decoded['drawings'] as List), unreadable: false);
      }
    } catch (_) {}
    return (layers: <TelestratorElement>[], unreadable: true);
  }

  Future<void> _write(String ref, List<TelestratorElement> layers) async {
    // Never replace data this release cannot read without keeping a copy first.
    final previous = await _store.readSidecar(ref, suffix);
    if (previous != null && (await _read(ref)).unreadable) {
      await _store.writeSidecar(ref, '$suffix.corrupt', previous);
    }
    await _store.writeSidecar(ref, suffix, jsonEncode({'version': 1, 'drawings': [for (final l in layers) l.toJson()]}));
  }

  /// Read-modify-write of the layers; [change] returns null to leave them as they are.
  Future<void> _edit(String ref, List<TelestratorElement>? Function(List<TelestratorElement> layers) change) =>
      _serial(() async {
        if (!await _store.exists(ref)) return;
        final next = change((await _read(ref)).layers);
        if (next != null) await _write(ref, next);
      });

  Future<List<TelestratorElement>> loadElements(String ref) => _serial(() async => (await _read(ref)).layers);

  Future<List<Map<String, dynamic>>> load(String ref) async =>
      [for (final json in overlayDrawingsJson(await loadElements(ref))) Map<String, dynamic>.from(json)];

  Future<bool> isUnreadable(String ref) => _serial(() async => (await _read(ref)).unreadable);

  Future<void> upsertLayer(String ref, TelestratorElement layer) => _edit(ref, (layers) => [
        for (final l in layers)
          if (l.id != layer.id) l,
        layer.declared(),
      ]);

  Future<void> removeLayer(String ref, String id) => _edit(ref, (layers) {
        final next = removeElementById(layers, id);
        return next.length == layers.length ? null : next;
      });

  Future<void> saveLayers(String ref, List<TelestratorElement> layers) =>
      _edit(ref, (_) => [for (final l in layers) l.declared()]);

  Future<void> delete(String ref) => saveLayers(ref, const []);

  Future<void> append(
    String ref, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) async {
    if (strokes.isEmpty) return;
    await _edit(ref, (layers) => mergeSameFrameFreezes(
        [...layers, _element(id: id ?? const Uuid().v4(), atMs: atMs, endMs: endMs, strokes: strokes, timing: timing)]));
  }

  /// Replaces the layer [id] (or, without an id, the freeze layers of the frame) with [strokes].
  Future<void> replaceAt(
    String ref, {
    required int atMs,
    int? endMs,
    required List<Map<String, Object>> strokes,
    String? id,
    TelestratorTiming? timing,
  }) =>
      _edit(ref, (layers) {
        final matching = _matching(layers, id: id, atMs: atMs, endMs: endMs);
        final existing = matching.firstOrNull;
        var next = layers;
        for (final m in matching) {
          next = removeElementById(next, m.id);
        }
        if (strokes.isEmpty) return next;
        return mergeSameFrameFreezes([
          ...next,
          _element(
            id: existing?.id ?? id ?? const Uuid().v4(),
            atMs: atMs,
            endMs: endMs,
            strokes: strokes,
            timing: timing ?? existing?.timing,
            origin: existing?.origin ?? 'authored',
            keep: id != null ? existing : null,
          ),
        ]);
      });

  Future<void> removeAt(String ref, {required int atMs, int? endMs, String? id}) => _edit(ref, (layers) {
        var next = layers;
        for (final m in _matching(layers, id: id, atMs: atMs, endMs: endMs)) {
          next = removeElementById(next, m.id);
        }
        return next;
      });

  static TelestratorElement _element({
    required String id,
    required int atMs,
    required int? endMs,
    required List<Map<String, Object>> strokes,
    required TelestratorTiming? timing,
    String origin = 'authored',
    TelestratorElement? keep,
  }) {
    final effective = timing ?? TelestratorTiming.freeze(startMs: atMs < 0 ? 0 : atMs);
    return TelestratorElement(
      id: id,
      atMs: effective.startMs,
      strokes: [for (final s in strokes) Map<String, Object?>.of(s)],
      timing: effective,
      endMs: endMs != null && endMs > effective.startMs ? endMs : null,
      origin: origin,
      kind: keep?.declaredKind,
      z: keep?.z ?? 0,
      style: keep?.style,
    );
  }

  static List<TelestratorElement> _matching(List<TelestratorElement> layers,
      {String? id, required int atMs, int? endMs}) {
    if (id != null) return [for (final l in layers) if (l.id == id) l];
    final safeAt = atMs < 0 ? 0 : atMs;
    final probe = TelestratorElement(
      id: '',
      atMs: safeAt,
      strokes: const [],
      timing: TelestratorTiming.freeze(startMs: safeAt),
      endMs: endMs != null && endMs > safeAt ? endMs : null,
    );
    return [for (final l in layers) if (l.isFreeze && telestratorSameFrame(l, probe)) l];
  }
}
