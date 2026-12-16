import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:replay_capture_android/replay_capture_android.dart';

import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import 'spike_server.dart';

/// Internal diagnostic screen used while running debug builds from Android Studio.
class SpikePage extends StatefulWidget {
  const SpikePage({super.key});

  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SpikePageState extends State<SpikePage> {
  final _capture = ReplayCapture.instance;
  List<CaptureProfile> _profiles = const [];
  String? _profileId;
  StartResult? _session;
  SpikeServer? _server;
  String? _serverUrl;
  CaptureStats? _stats;
  final List<String> _log = [];
  final List<StreamSubscription<Object>> _subs = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _subs
      ..add(_capture.stats.listen((s) {
        if (mounted) setState(() => _stats = s);
      }))
      ..add(_capture.errors.listen((m) => _addLog((l) => l.labLogError(m))))
      ..add(_capture.cameraState.listen((s) => _addLog((l) => l.labLogCamera(
            s == 'streaming' ? l.cameraStateStreaming : s,
          ))))
      ..add(_capture.thermal.listen((t) => _addLog((l) => l.labLogThermal(
            _thermalStatusLabel(l, t.status),
            _thermalActionLabel(l, t.action),
          ))));
    _capture.supportedProfiles().then((p) {
      if (!mounted) return;
      setState(() {
        _profiles = p;
        _profileId = p.any((x) => x.id == '1080p30') ? '1080p30' : p.firstOrNull?.id;
      });
    });
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _stop();
    super.dispose();
  }

  void _addLog(String Function(AppLocalizations) format) {
    if (!mounted) return;
    final line = format(AppLocalizations.of(context));
    setState(() {
      _log.insert(0, '${TimeOfDay.now().format(context)}  $line');
      if (_log.length > 50) _log.removeLast();
    });
  }

  Future<void> _start() async {
    final profileId = _profileId;
    if (profileId == null) return;
    if (!await _capture.requestPermission()) {
      _addLog((l) => l.labCameraPermissionDenied);
      return;
    }
    try {
      final session = await _capture.start(profileId);
      final server = SpikeServer(stats: () => _stats, save: _save);
      final port = await server.start();
      final ip = await _localIp();
      if (!mounted) {
        await server.stop();
        await _capture.stop();
        return;
      }
      setState(() {
        _session = session;
        _server = server;
        _serverUrl = 'http://$ip:$port';
      });
      _addLog((l) => l.labLogStarted(
            profileId,
            session.encoder,
            session.highProfile ? l.labYes : l.labNo,
            '${session.sensorOrientation}',
          ));
    } catch (e) {
      _addLog((l) => l.labLogStartFailed('$e'));
    }
  }

  Future<void> _stop() async {
    await _server?.stop();
    if (_session != null) await _capture.stop();
    if (!mounted) return;
    setState(() {
      _session = null;
      _server = null;
      _serverUrl = null;
    });
  }

  Future<ClipInfo> _save(double pre, double post) async {
    setState(() => _saving = true);
    final watch = Stopwatch()..start();
    try {
      final clip = await _capture.saveClip(
        requestId: 'lab-${DateTime.now().microsecondsSinceEpoch}',
        preSeconds: pre,
        postSeconds: post,
      );
      _addLog((l) => l.labLogSaved(
            clip.id.substring(0, 8),
            ((clip.durationMs ?? 0) / 1000).toStringAsFixed(1),
            ((clip.bytes ?? 0) / 1e6).toStringAsFixed(1),
            '${clip.assemblyMs}',
            '${watch.elapsedMilliseconds}',
          ));
      return clip;
    } catch (e) {
      _addLog((l) => l.labLogSaveFailed('$e'));
      rethrow;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<String> _localIp() async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    for (final i in interfaces) {
      for (final a in i.addresses) {
        if (!a.isLoopback) return a.address;
      }
    }
    return '0.0.0.0';
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: session == null
                      ? const ColoredBox(color: Color(0xFF1A1A1A))
                      : Texture(textureId: session.textureId),
                ),
              ),
            ),
            SizedBox(width: 340, child: _panel(session, AppLocalizations.of(context))),
          ],
        ),
      ),
    );
  }

  Widget _panel(StartResult? session, AppLocalizations l10n) {
    final s = _stats;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(children: [
          Flexible(
            child: PickerField<String>(
              label: l10n.labProfileLabel,
              items: [for (final p in _profiles) PickerItem<String>(value: p.id, label: p.id)],
              selected: _profileId,
              enabled: session == null,
              onChanged: (id) => setState(() => _profileId = id),
            ),
          ),
          const Spacer(),
          FilledButton(
            onPressed: session == null ? _start : _stop,
            child: Text(session == null ? l10n.labStart : l10n.labStop),
          ),
        ]),
        if (_serverUrl != null)
          SelectableText(l10n.labServerLabel(_serverUrl!), style: const TextStyle(color: Colors.amber)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final pre in [10, 20, 30, 60])
            FilledButton.tonal(
              onPressed: session == null || _saving ? null : () => _save(pre.toDouble(), 2),
              child: Text(l10n.labSaveSeconds('$pre')),
            ),
        ]),
        const Divider(),
        if (s != null) ...[
          _stat(l10n.labFpsLabel, s.fps.toStringAsFixed(1)),
          _stat(l10n.labEncodedFrames, s.encodedFrames),
          _stat(
            l10n.labFrameGaps,
            '${s.gaps} (${l10n.cameraStatCamera.toLowerCase()} ${s.cameraGaps}, GL ${s.glGaps})',
          ),
          _stat(l10n.cameraStatBuffer,
              '${s.bufferMs ~/ 1000} s · ${(s.bufferBytes / 1e6).toStringAsFixed(0)} MB'),
          _stat(l10n.cameraStatOutbox,
              '${s.outboxClips} · ${(s.outboxBytes / 1e6).toStringAsFixed(0)} MB'),
          _stat(l10n.labThermalLabel,
              '${_thermalStatusLabel(l10n, s.thermalStatus)} · ${l10n.labHeadroomLabel} ${s.thermalHeadroom ?? '–'}'),
          _stat(
            l10n.cameraStatBattery,
            '${s.batteryTempC ?? '–'} °C · ${s.batteryPercent ?? '–'} % · '
                '${s.plugged ? l10n.labPlugged : l10n.labUnplugged}',
          ),
        ],
        const Divider(),
        for (final line in _log) Text(line, style: const TextStyle(fontSize: 11, color: Colors.white70)),
      ],
    );
  }

  Widget _stat(String label, Object? value) => Row(children: [
        SizedBox(width: 130, child: Text(label, style: const TextStyle(color: Colors.white54))),
        Expanded(child: Text('${value ?? '–'}', style: const TextStyle(color: Colors.white))),
      ]);
}

String _thermalStatusLabel(AppLocalizations l10n, int status) => switch (status) {
      0 => l10n.thermalNone,
      1 => l10n.thermalLight,
      2 => l10n.thermalModerate,
      3 => l10n.thermalSevere,
      4 => l10n.thermalCritical,
      5 => l10n.thermalEmergency,
      _ => l10n.thermalShutdown,
    };

String _thermalActionLabel(AppLocalizations l10n, ThermalAction action) => switch (action) {
      ThermalAction.none => l10n.labThermalActionNone,
      ThermalAction.previewOff => l10n.labThermalActionPreviewOff,
      ThermalAction.reduceLiveBitrate => l10n.labThermalActionReduceLiveBitrate,
      ThermalAction.reduceFps => l10n.labThermalActionReduceFps,
      ThermalAction.reduceResolution => l10n.labThermalActionReduceResolution,
      ThermalAction.stopLive => l10n.labThermalActionStopLive,
    };
