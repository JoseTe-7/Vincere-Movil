import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:replay_capture_android/replay_capture_android.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/app/ui_kit.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

import '../library/data/library_database.dart';
import '../library/library_providers.dart';
import '../library/presentation/session_picker_view.dart';
import '../viewer/clips/clip_store.dart';
import '../quicktag/quick_tag_pad.dart';
import '../viewer/tags/tag_widgets.dart';
import '../viewer/tags/tag_editor_page.dart';
import '../viewer/tags/tags.dart';
import '../viewer/viewer_providers.dart';
import '../recording/clip_capture_controls.dart';
import '../recording/clip_capture_workspace.dart';
import '../viewer/ui/clip_list.dart';
import 'youtube_media_gateway.dart';

/// YouTube direct input: yt-dlp resolves the source on-device and the native replay plugin
/// sends Media3's decoded frames through the existing H.264 ring buffer and MP4 clip assembler.
class YoutubeLivePage extends ConsumerStatefulWidget {
  const YoutubeLivePage({super.key});

  @override
  ConsumerState<YoutubeLivePage> createState() => _YoutubeLivePageState();
}

class _YoutubeLivePageState extends ConsumerState<YoutubeLivePage> {
  static const _channel = MethodChannel('vincerehandball/youtube_live');
  static final _capture = ReplayCapture.instance;
  final _urlController = TextEditingController();
  final _uuid = const Uuid();
  int? _textureId;
  String? _title;
  String? _error;
  bool _connecting = false;
  bool _saving = false;
  bool _manualClipActive = false;
  String _cropMode = 'full';
  static const _historyKey = 'vincerehandball.youtube.recentUrls.v1';
  List<String> _recentUrls = const [];

  bool get _connected => _textureId != null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRecentUrls());
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'playbackError' || !mounted) return;
    final message = call.arguments?.toString() ?? AppLocalizations.of(context).l10nFixYtLiveInterrupted;
    setState(() => _error = message);
    _showMessage(message);
  }

  @override
  void dispose() {
    if (!YoutubeNativeUse.downloading) _channel.setMethodCallHandler(null);
    _urlController.dispose();
    if (_connected || _connecting) unawaited(_disconnect());
    super.dispose();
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

  void _useRecentUrl(String url) {
    _urlController.text = url;
    _urlController.selection = TextSelection.collapsed(offset: url.length);
  }

  Future<void> _connect() async {
    final url = _urlController.text.trim();
    final l10n = AppLocalizations.of(context);
    final uri = Uri.tryParse(url);
    final host = uri?.host.toLowerCase();
    if (uri == null || uri.scheme != 'https' ||
        !{'youtube.com', 'www.youtube.com', 'm.youtube.com', 'youtu.be', 'gaming.youtube.com'}.contains(host)) {
      _showMessage(AppLocalizations.of(context).l10nFixYtInvalidLink);
      return;
    }
    // A clip export is downloading: connecting would cancel it (they share the native counter).
    if (YoutubeNativeUse.downloading) {
      _showMessage(l10n.ytxBlockedBusy);
      return;
    }

    setState(() {
      _connecting = true;
      _error = null;
    });
    YoutubeNativeUse.liveCapture = true;
    _channel.setMethodCallHandler(_handleNativeCall);
    try {
      final response = await _channel.invokeMapMethod<Object?, Object?>('connect', {'url': url, 'crop': _cropMode});
      final textureId = (response?['textureId'] as num?)?.toInt();
      if (textureId == null) throw StateError('La captura no ha devuelto una vista de vídeo.');
      if (!mounted) {
        await _channel.invokeMethod<void>('disconnect');
        return;
      }
      setState(() {
        _textureId = textureId;
        _title = response?['title'] as String?;
        _connecting = false;
      });
      await _rememberUrl(url);
    } on PlatformException catch (e) {
      YoutubeNativeUse.liveCapture = false;
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = e.message ?? l10n.l10nFixYtConnectFailed;
        });
      }
    } catch (e) {
      YoutubeNativeUse.liveCapture = false;
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _disconnect() async {
    try {
      await _channel.invokeMethod<void>('disconnect');
    } catch (_) {
      // Capture is also released by the plugin lifecycle if Android tears the activity down.
    }
    YoutubeNativeUse.liveCapture = false;
    if (mounted) {
      setState(() => _textureId = null);
    }
  }

  Future<String?> _saveClip(double seconds, String label) async {
    if (!_connected || _saving) return null;
    final l10n = AppLocalizations.of(context);
    final requestId = _uuid.v4();
    setState(() => _saving = true);
    try {
      final clip = await _capture.saveClip(
        requestId: requestId,
        preSeconds: seconds,
        postSeconds: 0,
      );
      final sourcePath = clip.path;
      if (sourcePath == null || clip.sha256 == null) {
        throw StateError('El clip se ha generado sin una ruta o una firma válida.');
      }
      final bytes = await File(sourcePath).readAsBytes();
      await ref.read(activeSessionProvider.notifier).ensure();
      final store = ClipStore.platform(catalog: ref.read(libraryCatalogProvider));
      final stored = await store.store(clip.id, bytes);
      // Link the direct-save request with the library item so its multiple tags are persisted
      // through the same post-save tag panel as remote-camera clips.
      await ref.read(libraryDatabaseProvider).updateClip(clip.id, ClipsCompanion(
        requestId: Value(requestId),
        durationMs: Value(clip.durationMs),
      ));
      await _capture.ackClip(clip.id, clip.sha256!);
      await stored.release();
      ref.read(postSaveTagBarProvider.notifier).show(requestId);
      _showMessage(l10n.l10nFixYtClipSaved(label));
      return requestId;
    } catch (e) {
      _showMessage(l10n.l10nFixYtClipSaveFailed('$e'));
      return null;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }


  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final presets = ref.watch(savePresetsProvider);
    final hasLibrary = ref.watch(libraryEnabledProvider);
    final activeSession = ref.watch(activeSessionProvider);
    ref.watch(liveLibrarySyncProvider);
    ref.watch(clipLabelWriterProvider);
    return PopScope(
      canPop: !_manualClipActive && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _showMessage(_manualClipActive
              ? l10n.l10nFixYtStopManualFirst
              : l10n.l10nFixYtWaitClipSaving);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
          title: Text(l10n.l10nFixYtLiveTitle),
          actions: [
            if (hasLibrary && activeSession != null)
              IconButton(
                tooltip: l10n.l10nFixYtEditTemplateTags,
                onPressed: () => Navigator.of(context).push(TagEditorPage.route()),
                icon: const Icon(Icons.sell_outlined),
              ),
            if (hasLibrary && activeSession != null && !_connected)
              IconButton(
                tooltip: l10n.l10nFixYtChangeSessionOrTemplate,
                onPressed: () => ref.read(activeSessionProvider.notifier).close(),
                icon: const Icon(Icons.event_note_outlined),
              ),
            if (_connected)
              IconButton(
                tooltip: l10n.l10nFixProfileDisconnect,
                onPressed: (_saving || _manualClipActive) ? null : _disconnect,
                icon: const Icon(Icons.link_off),
              ),
          ],
        ),
        body: SafeArea(
          child: hasLibrary && activeSession == null
              ? const SessionPickerView()
              : !_connected
                  ? _connectionForm(theme)
                  : ClipCaptureWorkspace(
                  livePanel: _YoutubeLivePanel(textureId: _textureId!, title: _title ?? l10n.l10nFixYtLiveTitle),
                  controlsBuilder: (compact, tight) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipCaptureControls(
                        enabled: _connected && !_saving,
                        busy: _saving,
                        defaultSeconds: presets.defaultSeconds,
                        quickSeconds: presets.quickSeconds,
                        compact: compact,
                        tight: tight,
                        onSave: (seconds) => _saveClip(seconds.toDouble(), l10n.l10nFixYtSecondsLabel(seconds)),
                        onManualSave: (seconds) => _saveClip(seconds.toDouble(), l10n.l10nFixYtManualClip),
                        onManualStateChanged: (active) {
                          if (mounted) setState(() => _manualClipActive = active);
                        },
                      ),
                      QuickTagPad(
                        enabled: _connected && !_saving,
                        onSave: (seconds) => _saveClip(seconds.toDouble(), l10n.l10nFixYtSecondsLabel(seconds)),
                        onDefaultSave: () => _saveClip(presets.defaultSeconds.toDouble(), l10n.l10nFixYtSecondsLabel(presets.defaultSeconds)),
                      ),
                      if (_saving)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: LinearProgressIndicator(),
                        ),
                    ],
                  ),
                  clipList: const ClipList(),
                ),
        ),
      ),
    );
  }

  Widget _connectionForm(ThemeData theme) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(AppLocalizations.of(context).l10nFixYtConnectIntro,
                    style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(kControlRadius),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      SectionHeader.editorial(AppLocalizations.of(context).l10nFixYtVideoSource),
                      TextField(
                        controller: _urlController,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context).l10nFixYtLinkLabel,
                          hintText: 'https://www.youtube.com/watch?v=…',
                          prefixIcon: const Icon(Icons.link),
                        ),
                        onSubmitted: (_) => _connecting ? null : _connect(),
                      ),
                      const SizedBox(height: 16),
                      PickerField<String>(
                        key: const ValueKey('youtube-crop-mode'),
                        label: AppLocalizations.of(context).l10nFixYtCropZone,
                        selected: _cropMode,
                        enabled: !_connecting,
                        items: [
                          PickerItem(value: 'full', label: AppLocalizations.of(context).l10nFixYtCropFull),
                          PickerItem(value: 'top_left', label: AppLocalizations.of(context).l10nFixYtCropTopLeft),
                          PickerItem(value: 'top_right', label: AppLocalizations.of(context).l10nFixYtCropTopRight),
                          PickerItem(value: 'bottom', label: AppLocalizations.of(context).l10nFixYtCropBottom),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _cropMode = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppLocalizations.of(context).l10nFixYtCropHint,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _connecting ? null : _connect,
                        icon: _connecting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.play_arrow_rounded),
                        label: Text(_connecting ? AppLocalizations.of(context).l10nFixYtConnecting : AppLocalizations.of(context).l10nFixYtConnectLive),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Icon(Icons.error_outline, color: theme.colorScheme.onErrorContainer),
                              const SizedBox(width: 12),
                              Expanded(child: Text(_error!, style: TextStyle(color: theme.colorScheme.onErrorContainer))),
                            ]),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
                if (_recentUrls.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(children: [
                        ListTile(
                          leading: Icon(Icons.history_rounded, color: theme.colorScheme.primary),
                          title: Text(AppLocalizations.of(context).l10nFixYtRecentLives, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                          trailing: TextButton(
                            onPressed: () async {
                              final prefs = await SharedPreferences.getInstance();
                              await prefs.remove(_historyKey);
                              if (mounted) setState(() => _recentUrls = const []);
                            },
                            child: Text(AppLocalizations.of(context).l10nFixYtClearHistory),
                          ),
                        ),
                        for (final recent in _recentUrls)
                          ListTile(
                            dense: true,
                            leading: Icon(Icons.play_circle_outline, color: theme.colorScheme.secondary),
                            title: Text(recent, maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () => _useRecentUrl(recent),
                            trailing: IconButton(
                              tooltip: AppLocalizations.of(context).multitagFlowCopyLink,
                              icon: const Icon(Icons.copy_outlined),
                              onPressed: () async {
                                final copied = AppLocalizations.of(context).multitagFlowLinkCopied;
                                await Clipboard.setData(ClipboardData(text: recent));
                                _showMessage(copied);
                              },
                            ),
                          ),
                      ]),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _InfoNote(
                  text: AppLocalizations.of(context).l10nFixYtLiveNote,
                ),
              ]),
            ),
          ),
        ],
      );

}


class _YoutubeLivePanel extends StatelessWidget {
  const _YoutubeLivePanel({required this.textureId, required this.title});

  final int textureId;
  final String title;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: VincerePalette.of(context).heroSurface,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Texture(textureId: textureId),
              ),
            ),
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: MediaQuery.sizeOf(context).width < 600
                  ? MediaQuery.sizeOf(context).width
                  : 440,
              child: const Align(alignment: AlignmentDirectional.topStart, child: PostSaveTagPanel()),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(AppTheme.radiusControl), border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.45))),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Row(children: [
                Icon(Icons.circle, color: AppTheme.readableOn(VincerePalette.of(context).heroSurface, Theme.of(context).colorScheme.error), size: 12),
                const SizedBox(width: 8),
                Text(AppLocalizations.of(context).youtubeLiveCaptureBadge,
                    style: TextStyle(color: VincerePalette.of(context).onHero, fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(AppLocalizations.of(context).youtubeLiveBuffer, style: TextStyle(color: VincerePalette.of(context).onHero)),
              ]),
            ),
          ],
        ),
      );
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ]),
        ),
      );
}
