import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../library/data/library_database.dart';
import '../../library/library_providers.dart';
import '../clips/clip_transfers.dart';
import '../tags/tags.dart';
import 'telestrator.dart';

/// Non-destructive editor: exports a new MP4 into the same session as the original.
class ClipEditPage extends ConsumerStatefulWidget {
  const ClipEditPage({super.key, required this.clip, required this.tags});

  final SessionClip clip;
  final List<ViewerTag> tags;

  static Route<bool> route(SessionClip clip, {required List<ViewerTag> tags}) =>
      MaterialPageRoute<bool>(builder: (_) => ClipEditPage(clip: clip, tags: tags));

  @override
  ConsumerState<ClipEditPage> createState() => _ClipEditPageState();
}

class _ClipEditPageState extends ConsumerState<ClipEditPage> {
  static const _exportChannel = MethodChannel('instant_replay/export');
  static const _minimumClipMs = 300;

  VideoPlayerController? _player;
  final _drawing = TelestratorController();
  bool _drawMode = false;
  bool _saving = false;
  bool _failed = false;
  int _durationMs = 0;
  double _startMs = 0;
  double _endMs = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    final stored = widget.clip.stored;
    if (stored == null || stored.filePath == null) {
      _failed = true;
      _error = 'Este clip no tiene un archivo local que se pueda editar.';
      return;
    }
    _player = stored.createPlayer();
    _player!.addListener(_onPlayer);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final player = _player!;
      await player.initialize();
      if (!mounted) return;
      final duration = player.value.duration.inMilliseconds;
      setState(() {
        _durationMs = duration;
        _endMs = duration.toDouble();
        _error = duration <= _minimumClipMs ? 'El vídeo es demasiado corto para recortarlo.' : null;
      });
      await player.setVolume(0);
      await player.pause();
      await player.seekTo(Duration.zero);
    } catch (error) {
      if (mounted) setState(() { _failed = true; _error = 'No se pudo abrir el vídeo: $error'; });
    }
  }

  void _onPlayer() {
    final player = _player;
    if (player == null) return;
    if (player.value.hasError && !_failed && mounted) {
      setState(() { _failed = true; _error = player.value.errorDescription ?? 'Error al reproducir el vídeo.'; });
      return;
    }
    // Stop the preview at the selected out-point, just like the exported fragment.
    if (player.value.isPlaying && _endMs > _startMs &&
        player.value.position.inMilliseconds >= _endMs.round()) {
      player.pause();
      player.seekTo(Duration(milliseconds: _endMs.round()));
    }
  }

  @override
  void dispose() {
    final player = _player;
    player?.removeListener(_onPlayer);
    player?.dispose();
    _drawing.dispose();
    super.dispose();
  }

  Future<void> _togglePreview() async {
    final player = _player;
    if (player == null || !player.value.isInitialized || _saving) return;
    if (player.value.isPlaying) {
      await player.pause();
    } else {
      final position = player.value.position.inMilliseconds;
      if (position < _startMs.round() || position >= _endMs.round()) {
        await player.seekTo(Duration(milliseconds: _startMs.round()));
      }
      await player.play();
    }
    if (mounted) setState(() {});
  }

  void _changeRange(RangeValues values) {
    final start = values.start.clamp(0, _durationMs.toDouble()).toDouble();
    final end = values.end.clamp(0, _durationMs.toDouble()).toDouble();
    if (end - start < _minimumClipMs) return;
    setState(() { _startMs = start; _endMs = end; });
  }

  Future<void> _toggleDrawing() async {
    final player = _player;
    if (!_drawMode && player?.value.isPlaying == true) await player!.pause();
    if (mounted) setState(() => _drawMode = !_drawMode);
  }

  String _time(double ms) {
    final total = (ms / 1000).floor();
    final minutes = total ~/ 60;
    final seconds = total % 60;
    final tenths = ((ms % 1000) / 100).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.$tenths';
  }

  Future<void> _saveEditedClip() async {
    if (_saving || _failed || _durationMs <= 0) return;
    final startMs = _startMs.round();
    final endMs = _endMs.round();
    if (endMs - startMs < _minimumClipMs) {
      setState(() => _error = 'Selecciona al menos 0,3 segundos de vídeo.');
      return;
    }
    final sourcePath = widget.clip.stored?.filePath;
    if (sourcePath == null) return;

    setState(() { _saving = true; _error = null; });
    try {
      await _player?.pause();
      final db = ref.read(libraryDatabaseProvider);
      final sourceId = widget.clip.clipId;
      if (sourceId == null) throw StateError('No se ha encontrado el identificador del clip original.');
      final sourceRow = await db.clip(sourceId);
      if (sourceRow == null) {
        throw StateError('No se ha encontrado la sesión original en la biblioteca. Vuelve a abrir el clip desde su sesión.');
      }

      // A fresh file id guarantees the source recording is never overwritten.
      final newId = const Uuid().v4();
      final outputPath = p.join(p.dirname(sourcePath), '$newId.mp4');
      final titleBase = (widget.clip.title ?? 'Clip').trim();
      final title = titleBase.isEmpty ? 'Clip recortado' : '$titleBase (editado)';
      // Deep, growable snapshot: the editor controller exposes immutable stroke/point lists.
      // Native-channel serialization must never receive a state-owned unmodifiable collection.
      final strokes = _drawing.toJson()
          .map((stroke) => <String, Object>{
                'color': stroke['color'] as int,
                'points': [
                  for (final point in stroke['points'] as List)
                    List<double>.from(point as List),
                ],
              })
          .toList(growable: true);
      final renderedPath = await _exportChannel.invokeMethod<String>('trimAnnotate', {
        'input': sourcePath,
        'output': outputPath,
        'startMs': startMs,
        'endMs': endMs,
        // Library clips are saved clean: only the trim and the drawings are baked in. Tag labels,
        // the clip name and the brand mark are applied when the clip is exported (see export flow).
        'title': '',
        'tags': const <Object>[],
        'includeWatermark': false,
        'strokes': strokes,
      });
      if (renderedPath == null) throw StateError('El exportador no ha devuelto el vídeo generado.');
      final file = File(renderedPath);
      if (!await file.exists() || await file.length() == 0) {
        throw StateError('El vídeo recortado no existe o está vacío.');
      }

      final now = DateTime.now();
      await db.addClip(ClipsCompanion.insert(
        id: newId,
        sessionId: sourceRow.sessionId,
        requestedAt: now,
        durationMs: Value(endMs - startMs),
        filePath: renderedPath,
        sizeBytes: await file.length(),
        title: Value(title),
        notes: const Value('vincere:edited:v1'),
        trimStartMs: Value(startMs),
        trimEndMs: Value(endMs),
        createdAt: now,
        updatedAt: now,
      ));
      await db.setClipTags(newId, [for (final tag in widget.tags) tag.id]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Clip recortado y guardado como una copia nueva en la biblioteca.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = 'No se pudo guardar el clip editado: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final initialized = player?.value.isInitialized ?? false;
    final duration = _durationMs.toDouble().clamp(1, double.infinity).toDouble();
    final values = RangeValues(
      _startMs.clamp(0, duration).toDouble(),
      _endMs.clamp(_startMs, duration).toDouble(),
    );
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: const Text('Editor de clip'),
        actions: [
          IconButton(
            tooltip: 'Dibujar anotaciones',
            isSelected: _drawMode,
            icon: const Icon(Icons.draw_outlined),
            selectedIcon: const Icon(Icons.draw),
            onPressed: !initialized || _saving ? null : _toggleDrawing,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: initialized
                    ? AspectRatio(
                        aspectRatio: player!.value.aspectRatio,
                        child: Stack(fit: StackFit.expand, children: [
                          VideoPlayer(player),
                          TelestratorCanvas(controller: _drawing, enabled: _drawMode),
                        ]),
                      )
                    : _failed
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(_error ?? 'No se pudo abrir el vídeo.', textAlign: TextAlign.center),
                          )
                        : const CircularProgressIndicator(),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Fotograma anterior',
                  onPressed: initialized && !_saving ? () async {
                    await player!.pause();
                    final fps = 30.0;
                    final next = (player.value.position.inMilliseconds - (1000 / fps).round()).clamp(0, _durationMs).toInt();
                    await player.seekTo(Duration(milliseconds: next));
                  } : null,
                  icon: const Icon(Icons.skip_previous),
                ),
                IconButton.filled(
                  key: const ValueKey('clip-edit-play-pause'),
              iconSize: 38,
              onPressed: initialized && !_saving ? _togglePreview : null,
                  icon: Icon(player?.value.isPlaying == true ? Icons.pause : Icons.play_arrow),
                ),
                IconButton(
                  tooltip: 'Fotograma siguiente',
                  onPressed: initialized && !_saving ? () async {
                    await player!.pause();
                    final next = (player.value.position.inMilliseconds + (1000 / 30).round()).clamp(0, _durationMs).toInt();
                    await player.seekTo(Duration(milliseconds: next));
                  } : null,
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            ),
            if (player != null && initialized)
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: player,
                builder: (context, value, _) {
                  final position = value.position.inMilliseconds.clamp(0, _durationMs).toDouble();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: Row(children: [
                      Text(_time(position)),
                      Expanded(
                        child: Slider(
                          key: const ValueKey('clip-edit-preview-position'),
                          min: 0,
                          max: _durationMs.toDouble().clamp(1, double.infinity).toDouble(),
                          value: position.clamp(0, _durationMs.toDouble().clamp(1, double.infinity)).toDouble(),
                          onChangeStart: !_saving && !_drawMode ? (_) { player.pause(); } : null,
                          onChanged: !_saving && !_drawMode ? (ms) {
                            player.seekTo(Duration(milliseconds: ms.round()));
                          } : null,
                        ),
                      ),
                      Text(_time(_durationMs.toDouble())),
                    ]),
                  );
                },
              ),
            if (_drawMode)
              TelestratorToolbar(controller: _drawing, onDone: () => setState(() => _drawMode = false)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(children: [
                const Icon(Icons.content_cut, size: 18),
                const SizedBox(width: 8),
                const Expanded(child: Text('Selecciona el fragmento que quieres conservar')),
                Text(_time(_endMs - _startMs)),
              ]),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('Los dibujos se incorporan a todas las imágenes del clip guardado.', style: TextStyle(fontSize: 12)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text('Inicio ${_time(_startMs)}'), Text('Fin ${_time(_endMs)}')],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: RangeSlider(
                values: values,
                min: 0,
                max: duration,
                divisions: (duration / 100).round().clamp(1, 1000).toInt(),
                onChangeStart: initialized && !_saving && !_drawMode ? (_) { _player?.pause(); } : null,
                onChanged: initialized && !_saving && !_drawMode ? _changeRange : null,
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('clip-edit-save'),
                  onPressed: initialized && !_saving && !_failed && _durationMs > _minimumClipMs ? _saveEditedClip : null,
                  icon: _saving
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Guardando…' : 'Guardar como nuevo clip'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

