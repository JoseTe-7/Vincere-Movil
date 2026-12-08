import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../library/data/library_database.dart';
import '../library/data/templates.dart';
import '../library/library_providers.dart';
import '../library/presentation/session_picker_view.dart';
import '../library/labels.dart';
import '../viewer/tags/tags.dart';
import '../viewer/tags/tag_editor_page.dart';
import '../../l10n/app_localizations.dart';
import '../teams/team_catalog.dart';
import '../profile/analyst_profile.dart';

class YoutubeFinishedVideoPage extends ConsumerStatefulWidget {
  const YoutubeFinishedVideoPage({super.key});

  @override
  ConsumerState<YoutubeFinishedVideoPage> createState() => _YoutubeFinishedVideoPageState();
}

class _YoutubeFinishedVideoPageState extends ConsumerState<YoutubeFinishedVideoPage> {
  static const _youtubeChannel = MethodChannel('vincerehandball/youtube_live');
  static const _exportChannel = MethodChannel('instant_replay/export');
  static const _minimumClipMs = 300;
  static const _uuid = Uuid();
  static const _historyKey = 'vincerehandball.youtube.finished.recentUrls.v1';

  final _urlController = TextEditingController();
  VideoPlayerController? _player;
  File? _sourceFile;
  String _title = 'Vídeo de YouTube';
  String? _error;
  String? _sessionId;
  String? _sessionName;
  String? _templateId;
  String? _teamId;
  bool _loading = false;
  bool _saving = false;
  double? _downloadProgress;
  int? _downloadEtaSeconds;
  int _durationMs = 0;
  double _startMs = 0;
  double _endMs = 0;
  double _speed = 1;
  final Set<String> _selectedTags = {};
  List<ViewerTag> _availableTags = const [];
  List<String> _recentUrls = const [];

  @override
  void initState() {
    super.initState();
    _youtubeChannel.setMethodCallHandler(_handleNativeCall);
    _loadRecentUrls();
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'downloadProgress' || !mounted) return;
    final values = call.arguments;
    if (values is! Map) return;
    final progress = values['progress'];
    final eta = values['etaSeconds'];
    setState(() {
      _downloadProgress = progress is num && progress >= 0 ? progress.toDouble() : null;
      _downloadEtaSeconds = eta is num && eta >= 0 ? eta.toInt() : null;
    });
  }

  Future<void> _loadRecentUrls() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_historyKey) ?? const <String>[];
    if (mounted) setState(() => _recentUrls = saved.take(10).toList(growable: false));
  }

  Future<void> _rememberUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final updated = [url, ..._recentUrls.where((item) => item != url)].take(10).toList();
    await prefs.setStringList(_historyKey, updated);
    if (mounted) setState(() => _recentUrls = updated);
  }

  bool get _ready => _player?.value.isInitialized == true;

  @override
  void dispose() {
    _youtubeChannel.setMethodCallHandler(null);
    _urlController.dispose();
    if (_loading) {
      _youtubeChannel.invokeMethod<void>('cancelDownload').catchError((_) {});
    }
    _player?.removeListener(_onPlayerChanged);
    _player?.dispose();
    final file = _sourceFile;
    if (file != null) {
      // The original download is temporary; only the exported cuts enter the library.
      file.delete().catchError((_) => file);
    }
    super.dispose();
  }

  Future<void> _selectTemplate(String templateId) async {
    final content = await ref.read(libraryDatabaseProvider).templateContent(templateId);
    if (!mounted || content == null) return;
    final nextTags = [
      for (final tag in content.tags)
        ViewerTag(id: tag.id, name: tag.name, color: tag.color),
    ];
    setState(() {
      _templateId = templateId;
      _availableTags = nextTags;
      _selectedTags.clear();
    });
  }

  Future<void> _loadVideo() async {
    if (_loading) return;
    final url = _urlController.text.trim();
    final uri = Uri.tryParse(url);
    const hosts = {'youtube.com', 'www.youtube.com', 'm.youtube.com', 'youtu.be', 'gaming.youtube.com'};
    if (uri == null || uri.scheme != 'https' || !hosts.contains(uri.host.toLowerCase())) {
      setState(() => _error = 'Introduce una URL válida de YouTube.');
      return;
    }
    setState(() { _loading = true; _error = null; _downloadProgress = null; _downloadEtaSeconds = null; });
    File? pendingFile;
    VideoPlayerController? pendingPlayer;
    try {
      final response = await _youtubeChannel.invokeMapMethod<Object?, Object?>('downloadVideo', {'url': url});
      final path = response?['path'] as String?;
      if (path == null || path.isEmpty) throw StateError('La descarga no ha devuelto un archivo de vídeo.');
      final file = File(path);
      pendingFile = file;
      if (!await file.exists() || await file.length() == 0) throw StateError('El vídeo descargado está vacío.');
      final player = VideoPlayerController.file(file);
      pendingPlayer = player;
      await player.initialize();
      await player.setVolume(1);
      await player.setPlaybackSpeed(_speed);
      await player.pause();
      if (!mounted) {
        await player.dispose();
        await file.delete();
        return;
      }
      final duration = player.value.duration.inMilliseconds;
      if (duration <= _minimumClipMs) throw StateError('El vídeo no tiene una duración válida para crear cortes.');
      final current = ref.read(activeSessionProvider);
      final templateId = current?.templateId ?? BuiltInTemplates.generic;
      final content = await ref.read(libraryDatabaseProvider).templateContent(templateId);
      final availableTags = [
        for (final tag in content?.tags ?? const <TagRow>[])
          ViewerTag(id: tag.id, name: tag.name, color: tag.color),
      ];
      if (!mounted) {
        await player.dispose();
        await file.delete();
        return;
      }
      setState(() {
        _player = player;
        _sourceFile = file;
        player.addListener(_onPlayerChanged);
        _title = response?['title'] as String? ?? 'Vídeo de YouTube';
        _durationMs = duration;
        _startMs = 0;
        _endMs = duration.toDouble();
        _sessionId = null;
        _sessionName = null;
        _templateId = templateId;
        _availableTags = availableTags;
        _selectedTags.clear();
        _loading = false;
        _downloadProgress = null;
        _downloadEtaSeconds = null;
      });
      pendingPlayer = null;
      pendingFile = null;
      try {
        await _rememberUrl(url);
      } catch (_) {
        // The video remains usable even if local history cannot be updated.
      }
    } on PlatformException catch (error) {
      await pendingPlayer?.dispose();
      if (pendingFile != null) await pendingFile.delete().catchError((_) => pendingFile!);
      if (mounted) setState(() { _loading = false; _downloadProgress = null; _downloadEtaSeconds = null; _error = error.message ?? 'No se pudo descargar el vídeo.'; });
    } catch (error) {
      await pendingPlayer?.dispose();
      if (pendingFile != null) await pendingFile.delete().catchError((_) => pendingFile!);
      if (mounted) setState(() { _loading = false; _downloadProgress = null; _downloadEtaSeconds = null; _error = error.toString(); });
    }
  }

  void _onPlayerChanged() {
    final player = _player;
    if (player == null || !player.value.isPlaying || _endMs <= _startMs) return;
    if (player.value.position.inMilliseconds >= _endMs.round()) {
      player.pause();
      player.seekTo(Duration(milliseconds: _endMs.round()));
    }
  }

  Future<void> _seekBy(int milliseconds) async {
    final player = _player;
    if (player == null || !_ready) return;
    final next = (player.value.position.inMilliseconds + milliseconds).clamp(0, _durationMs).toInt();
    await player.seekTo(Duration(milliseconds: next));
    if (mounted) setState(() {});
  }

  Future<void> _setSpeed(double speed) async {
    _speed = speed;
    await _player?.setPlaybackSpeed(speed);
    if (mounted) setState(() {});
  }

  Future<void> _togglePlayback() async {
    final player = _player;
    if (player == null || !_ready || _saving) return;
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

  void _markStart() {
    final position = (_player?.value.position.inMilliseconds ?? 0).toDouble();
    if (_endMs - position >= _minimumClipMs) setState(() => _startMs = position.clamp(0, _durationMs.toDouble()).toDouble());
  }

  void _markEnd() {
    final position = (_player?.value.position.inMilliseconds ?? 0).toDouble();
    if (position - _startMs >= _minimumClipMs) setState(() => _endMs = position.clamp(0, _durationMs.toDouble()).toDouble());
  }

  Future<void> _saveCut() async {
    final source = _sourceFile;
    if (source == null || _saving || !_ready) return;
    final start = _startMs.round();
    final end = _endMs.round();
    if (end - start < _minimumClipMs) {
      setState(() => _error = 'Selecciona un fragmento de al menos 0,3 segundos.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await _player?.pause();
      final db = ref.read(libraryDatabaseProvider);
      var sessionId = _sessionId;
      if (sessionId == null) {
        // Prefer the session explicitly selected in the same picker used by camera capture and
        // YouTube Live. Only create an automatic session as a fallback when the library is not
        // available on this platform/build.
        final activeSession = ref.read(activeSessionProvider);
        if (activeSession != null) {
          sessionId = activeSession.id;
          if (mounted) setState(() { _sessionId = activeSession.id; _sessionName = activeSession.name; });
        } else {
          final session = await db.createSession(
            name: _title.trim().isEmpty ? 'Vídeo de YouTube' : _title.trim(),
            type: SessionType.other,
            templateId: _templateId ?? BuiltInTemplates.generic,
            author: ref.read(analystProfileProvider).authorLabel,
            authorId: ref.read(analystProfileProvider).analystId,
          );
          sessionId = session.id;
          await TeamCatalog.setSessionTeam(session.id, _teamId);
          if (!mounted) return;
          ref.invalidate(sessionTeamAssignmentsProvider);
          setState(() { _sessionId = session.id; _sessionName = session.name; });
        }
      }
      final targetSessionId = sessionId;
      final id = _uuid.v4();
      final root = await ref.read(libraryRootProvider)();
      final output = p.join(root, 'clips', targetSessionId, '$id.mp4');
      final tags = _availableTags.where((tag) => _selectedTags.contains(tag.id)).toList();
      final rendered = await _exportChannel.invokeMethod<String>('trimAnnotate', {
        'input': source.path,
        'output': output,
        'startMs': start,
        'endMs': end,
        // Clean library clip: labels, name and brand mark are only added on export.
        'title': '',
        'tags': const <Object>[],
        'includeWatermark': false,
        'strokes': const <Object>[],
      });
      if (rendered == null) throw StateError('El exportador no ha devuelto el archivo generado.');
      final file = File(rendered);
      if (!await file.exists() || await file.length() == 0) throw StateError('El corte generado está vacío.');
      final now = DateTime.now();
      await db.addClip(ClipsCompanion.insert(
        id: id,
        sessionId: targetSessionId,
        requestedAt: now,
        durationMs: Value(end - start),
        filePath: rendered,
        sizeBytes: await file.length(),
        title: Value(_title),
        trimStartMs: Value(start),
        trimEndMs: Value(end),
        createdAt: now,
        updatedAt: now,
      ));
      await db.setClipTags(id, tags.map((tag) => tag.id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Corte guardado en una nueva sesión de la biblioteca.')));
      setState(() => _saving = false);
    } catch (error) {
      if (mounted) setState(() { _saving = false; _error = 'No se pudo guardar el corte: $error'; });
    }
  }

  String _time(int milliseconds) {
    final total = milliseconds ~/ 1000;
    return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tags = _availableTags;
    final player = _player;
    final templates = ref.watch(libraryTemplatesProvider).value ?? const [];
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    final hasLibrary = ref.watch(libraryEnabledProvider);
    final activeSession = ref.watch(activeSessionProvider);
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Espera a que termine de guardarse el corte.')),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: const VincereNavigationLeading(),
          leadingWidth: 104,
          title: const Text('Vídeo terminado de YouTube'),
          actions: [
            if (hasLibrary && activeSession != null && player == null)
              IconButton(
                tooltip: 'Editar etiquetas de la plantilla',
                onPressed: () => Navigator.of(context).push(TagEditorPage.route()),
                icon: const Icon(Icons.sell_outlined),
              ),
            if (hasLibrary && activeSession != null && player == null)
              IconButton(
                tooltip: 'Cambiar sesión',
                onPressed: () {
                  ref.read(activeSessionProvider.notifier).close();
                  // Do not keep the previous local session id when the trainer chooses another
                  // session from SessionPickerView.
                  setState(() {
                    _sessionId = null;
                    _sessionName = null;
                    _templateId = null;
                    _teamId = null;
                  });
                },
                icon: const Icon(Icons.event_note_outlined),
              ),
          ],
        ),
        body: SafeArea(
        child: hasLibrary && activeSession == null
            ? const SessionPickerView()
            : player == null
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('Pega la URL de un vídeo de YouTube que ya haya terminado.'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(labelText: 'URL del vídeo', hintText: 'https://www.youtube.com/watch?v=…', border: OutlineInputBorder()),
                  ),
                  if (_recentUrls.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(children: [
                      const Icon(Icons.history, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(child: Text('Vídeos recientes')),
                      TextButton(
                        onPressed: () async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.remove(_historyKey);
                          if (mounted) setState(() => _recentUrls = const []);
                        },
                        child: const Text('Borrar historial'),
                      ),
                    ]),
                    for (final recent in _recentUrls)
                      Card(
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.play_circle_outline),
                          title: Text(recent, maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () {
                            _urlController.text = recent;
                            _urlController.selection = TextSelection.collapsed(offset: recent.length);
                          },
                        ),
                      ),
                  ],
                  const SizedBox(height: 14),
                  if (_loading) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: _downloadProgress == null ? null : (_downloadProgress! / 100).clamp(0, 1).toDouble(),
                    ),
                    if (_downloadProgress != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Descarga ${_downloadProgress!.toStringAsFixed(0)}%'
                          '${_downloadEtaSeconds == null ? '' : ' · quedan aprox. ${_downloadEtaSeconds}s'}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                  FilledButton.icon(
                    onPressed: _loading ? null : _loadVideo,
                    icon: _loading ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download),
                    label: Text(_loading ? 'Descargando vídeo…' : 'Cargar vídeo'),
                  ),
                  if (_error != null) ...[const SizedBox(height: 12), _ErrorCard(message: _error!)],
                  const SizedBox(height: 12),
                  const Text('El vídeo se descarga temporalmente en el dispositivo. Solo los cortes que guardes se incorporan a la biblioteca.'),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(_title, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (_sessionName != null || activeSession != null) Text('Sesión: ${_sessionName ?? activeSession!.name}', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(
                      color: Colors.black,
                      child: Center(child: AspectRatio(aspectRatio: 16 / 9, child: VideoPlayer(player))),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(onPressed: () => _seekBy(-10000), icon: const Icon(Icons.replay_10), tooltip: 'Retroceder 10 segundos'),
                      IconButton.filled(onPressed: _togglePlayback, icon: Icon(player.value.isPlaying ? Icons.pause : Icons.play_arrow)),
                      IconButton(onPressed: () => _seekBy(10000), icon: const Icon(Icons.forward_10), tooltip: 'Avanzar 10 segundos'),
                    ],
                  ),
                  ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: player,
                    builder: (context, value, _) => Column(
                      children: [
                        Slider(
                          value: value.position.inMilliseconds.clamp(0, _durationMs).toDouble(),
                          min: 0,
                          max: _durationMs.toDouble().clamp(1, double.infinity).toDouble(),
                          onChanged: (v) => player.seekTo(Duration(milliseconds: v.round())),
                        ),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(_time(value.position.inMilliseconds)), Text(_time(_durationMs))]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(value: 0.25, label: Text('0,25×')),
                      ButtonSegment(value: 0.5, label: Text('0,5×')),
                      ButtonSegment(value: 1, label: Text('1×')),
                    ],
                    selected: {_speed},
                    onSelectionChanged: (values) => _setSpeed(values.first),
                  ),
                  const SizedBox(height: 18),
                  Text('Selecciona el corte', style: Theme.of(context).textTheme.titleMedium),
                  RangeSlider(
                    values: RangeValues(_startMs.clamp(0, _durationMs.toDouble()).toDouble(), _endMs.clamp(_startMs, _durationMs.toDouble()).toDouble()),
                    min: 0,
                    max: _durationMs.toDouble().clamp(1, double.infinity).toDouble(),
                    onChanged: _saving ? null : (values) {
                      if (values.end - values.start >= _minimumClipMs) setState(() { _startMs = values.start; _endMs = values.end; });
                    },
                  ),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Inicio ${_time(_startMs.round())}'), Text('Fin ${_time(_endMs.round())}')]),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: _saving ? null : _markStart, child: const Text('Marcar inicio aquí'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton(onPressed: _saving ? null : _markEnd, child: const Text('Marcar fin aquí'))),
                  ]),
                  const SizedBox(height: 16),
                  if (activeSession == null)
                    DropdownButtonFormField<String>(
                      key: ValueKey('youtube-finished-team-${_teamId ?? ''}'),
                      initialValue: _teamId ?? '',
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Equipo (opcional)'),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('Sin equipo')),
                        for (final team in teams) DropdownMenuItem(value: team.id, child: Text(team.name)),
                      ],
                      onChanged: (_saving || _sessionId != null)
                          ? null
                          : (value) => setState(() => _teamId = value?.isEmpty == true ? null : value),
                    ),
                  const SizedBox(height: 16),
                  Text('Plantilla de etiquetas', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: templates.any((item) => item.id == _templateId) ? _templateId : null,
                    decoration: const InputDecoration(labelText: 'Seleccionar preset'),
                    items: [
                      for (final template in templates)
                        DropdownMenuItem(value: template.id, child: Text(templateLabel(l10n, template))),
                    ],
                    onChanged: (_saving || _sessionId != null) ? null : (value) { if (value != null) _selectTemplate(value); },
                  ),
                  const SizedBox(height: 16),
                  Text('Etiquetas', style: Theme.of(context).textTheme.titleMedium),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final tag in tags)
                        FilterChip(
                          label: Text(tag.label(AppLocalizations.of(context))),
                          selected: _selectedTags.contains(tag.id),
                          onSelected: _saving ? null : (selected) => setState(() {
                            if (selected) {
                              _selectedTags.add(tag.id);
                            } else {
                              _selectedTags.remove(tag.id);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _saving ? null : _saveCut,
                    icon: _saving ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.content_cut),
                    label: Text(_saving ? 'Guardando corte…' : 'Guardar corte en la biblioteca'),
                  ),
                  if (_error != null) ...[const SizedBox(height: 12), _ErrorCard(message: _error!)],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () async {
                      await player.pause();
                      player.removeListener(_onPlayerChanged);
                      await player.dispose();
                      final oldFile = _sourceFile;
                      if (oldFile != null) await oldFile.delete().catchError((_) => oldFile);
                      setState(() { _player = null; _sourceFile = null; _sessionId = null; _sessionName = null; _templateId = null; _availableTags = const []; _selectedTags.clear(); _durationMs = 0; _error = null; });
                    },
                    icon: const Icon(Icons.link),
                    label: const Text('Cargar otro vídeo'),
                  ),
                ],
              ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
        ),
      );
}
