import 'dart:async';

import 'package:flutter/material.dart';

/// Identical retrospective/manual clip controls shared by the remote-camera and YouTube modes.
class ClipCaptureControls extends StatefulWidget {
  const ClipCaptureControls({
    super.key,
    required this.enabled,
    required this.defaultSeconds,
    required this.quickSeconds,
    required this.onSave,
    required this.onManualSave,
    this.compact = false,
    this.tight = false,
    this.busy = false,
    this.onManualStateChanged,
  });

  final bool enabled;
  final bool busy;
  final int defaultSeconds;
  final List<int> quickSeconds;
  final ValueChanged<int> onSave;
  final ValueChanged<int> onManualSave;
  final bool compact;
  final bool tight;
  final ValueChanged<bool>? onManualStateChanged;

  @override
  State<ClipCaptureControls> createState() => _ClipCaptureControlsState();
}

class _ClipCaptureControlsState extends State<ClipCaptureControls> {
  static const int _maxManualSeconds = 60;
  DateTime? _manualStartedAt;
  Timer? _clock;
  Duration _manualElapsed = Duration.zero;

  bool get _manualActive => _manualStartedAt != null;

  @override
  void dispose() {
    _clock?.cancel();
    if (_manualActive) widget.onManualStateChanged?.call(false);
    super.dispose();
  }

  void _startManual() {
    if (!widget.enabled || widget.busy) return;
    setState(() {
      _manualStartedAt = DateTime.now();
      _manualElapsed = Duration.zero;
    });
    widget.onManualStateChanged?.call(true);
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final started = _manualStartedAt;
      if (started == null || !mounted) return;
      final elapsed = DateTime.now().difference(started);
      if (elapsed >= const Duration(seconds: _maxManualSeconds)) {
        _stopManual();
      } else {
        setState(() => _manualElapsed = elapsed);
      }
    });
  }

  void _stopManual() {
    final started = _manualStartedAt;
    if (started == null || widget.busy) return;
    _clock?.cancel();
    _clock = null;
    final seconds = DateTime.now().difference(started).inSeconds.clamp(1, _maxManualSeconds);
    setState(() => _manualStartedAt = null);
    widget.onManualStateChanged?.call(false);
    widget.onManualSave(seconds);
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.enabled && !widget.busy;
    final compact = widget.compact;
    final tight = widget.tight;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: tight ? 56 : (compact ? 64 : 88),
          child: FilledButton.icon(
            key: const ValueKey('viewer-save'),
            onPressed: enabled && !_manualActive ? () => widget.onSave(widget.defaultSeconds) : null,
            icon: Icon(Icons.save_alt, size: compact ? 28 : 32),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'GUARDAR ÚLTIMOS ${widget.defaultSeconds}s',
                style: TextStyle(fontSize: compact ? 22 : 26, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          for (final seconds in widget.quickSeconds) ...[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: OutlinedButton(
                  key: ValueKey('viewer-save-$seconds'),
                  onPressed: enabled && !_manualActive ? () => widget.onSave(seconds) : null,
                  child: Text('$seconds s', style: const TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 58,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _manualActive ? theme.colorScheme.error : theme.colorScheme.secondary,
              foregroundColor: _manualActive ? theme.colorScheme.onError : theme.colorScheme.onSecondary,
            ),
            onPressed: widget.busy ? null : (_manualActive ? _stopManual : (enabled ? _startManual : null)),
            icon: Icon(_manualActive ? Icons.stop : Icons.fiber_manual_record),
            label: Text(_manualActive ? 'DETENER · ${_formatDuration(_manualElapsed)}' : 'INICIAR CLIP MANUAL'),
          ),
        ),
        if (!tight) ...[
          const SizedBox(height: 4),
          Text(
            'Marca el inicio y detén al terminar la jugada. Máximo $_maxManualSeconds segundos.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ]),
    );
  }
}
