import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vincere_handball/app/theme.dart';

/// Shared height of every button in the one-screen strip: the main Save button and the secondary
/// ones (quick durations, manual clip) are exactly this tall.
const double kClipStripButtonHeight = 58;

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
    this.strip = false,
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

  /// One-screen console layout: the Save button on top and, under it, the quick durations and the
  /// manual clip in a single row, with no explanatory text.
  final bool strip;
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
    final notify = widget.onManualStateChanged;
    if (_manualActive && notify != null) {
      // Deferred so the parent never calls setState while the tree is being unmounted.
      WidgetsBinding.instance.addPostFrameCallback((_) => notify(false));
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(ClipCaptureControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled && _manualActive) {
      _clock?.cancel();
      _clock = null;
      _manualStartedAt = null;
      _manualElapsed = Duration.zero;
      final notify = widget.onManualStateChanged;
      if (notify != null) WidgetsBinding.instance.addPostFrameCallback((_) => notify(false));
    }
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
    if (started == null) return;
    _clock?.cancel();
    _clock = null;
    final seconds = DateTime.now().difference(started).inSeconds.clamp(1, _maxManualSeconds);
    final canSave = widget.enabled && !widget.busy;
    setState(() => _manualStartedAt = null);
    widget.onManualStateChanged?.call(false);
    if (canSave) widget.onManualSave(seconds);
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }


  Widget _buildStrip(BuildContext context, bool enabled) {
    final theme = Theme.of(context);
    final palette = VincerePalette.of(context);
    final canSave = enabled && !_manualActive;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.heroColors,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.heroBorder.withValues(alpha: .7)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: kClipStripButtonHeight,
            child: FilledButton.icon(
              key: const ValueKey('viewer-save'),
              onPressed: canSave ? () => widget.onSave(widget.defaultSeconds) : null,
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.bolt_rounded, size: 26),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Guardar últimos ${widget.defaultSeconds}s',
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: kClipStripButtonHeight,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final seconds in widget.quickSeconds) ...[
                Expanded(
                  child: OutlinedButton(
                    key: ValueKey('viewer-save-$seconds'),
                    onPressed: canSave ? () => widget.onSave(seconds) : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, kClipStripButtonHeight),
                      fixedSize: const Size.fromHeight(kClipStripButtonHeight),
                      padding: EdgeInsets.zero,
                      foregroundColor: palette.onHero,
                      backgroundColor: Colors.white.withValues(alpha: .08),
                      side: BorderSide(color: palette.onHeroMuted.withValues(alpha: .55)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('$seconds s', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: const ValueKey('viewer-manual-clip'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, kClipStripButtonHeight),
                    fixedSize: const Size.fromHeight(kClipStripButtonHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    backgroundColor: _manualActive ? theme.colorScheme.error : theme.colorScheme.secondary,
                    foregroundColor: _manualActive ? theme.colorScheme.onError : theme.colorScheme.onSecondary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: widget.busy ? null : (_manualActive ? _stopManual : (enabled ? _startManual : null)),
                  icon: Icon(_manualActive ? Icons.stop_rounded : Icons.fiber_manual_record_rounded, size: 20),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _manualActive ? 'Parar · ${_formatDuration(_manualElapsed)}' : 'Clip manual',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = VincerePalette.of(context);
    final enabled = widget.enabled && !widget.busy;
    final compact = widget.compact;
    final tight = widget.tight;
    if (widget.strip) return _buildStrip(context, enabled);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.heroColors,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.heroBorder.withValues(alpha: .7)),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: tight ? 56 : (compact ? 62 : 72),
            child: FilledButton.icon(
              key: const ValueKey('viewer-save'),
              onPressed: enabled && !_manualActive ? () => widget.onSave(widget.defaultSeconds) : null,
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              icon: Icon(Icons.save_rounded, size: compact ? 25 : 28),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Guardar últimos ${widget.defaultSeconds}s',
                  style: TextStyle(fontSize: compact ? 20 : 23, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
          if (widget.quickSeconds.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final seconds in widget.quickSeconds)
                  OutlinedButton(
                    key: ValueKey('viewer-save-$seconds'),
                    onPressed: enabled && !_manualActive ? () => widget.onSave(seconds) : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(84, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      foregroundColor: palette.onHero,
                      backgroundColor: Colors.white.withValues(alpha: .08),
                      side: BorderSide(color: palette.onHeroMuted.withValues(alpha: .55)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    ),
                    child: Text('$seconds s', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _manualActive ? theme.colorScheme.error : theme.colorScheme.secondary,
                foregroundColor: _manualActive ? theme.colorScheme.onError : theme.colorScheme.onSecondary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: widget.busy ? null : (_manualActive ? _stopManual : (enabled ? _startManual : null)),
              icon: Icon(_manualActive ? Icons.stop_rounded : Icons.fiber_manual_record_rounded),
              label: Text(
                _manualActive ? 'Detener · ${_formatDuration(_manualElapsed)}' : 'Iniciar clip manual',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          if (!tight) ...[
            const SizedBox(height: 6),
            Text(
              'Marca el inicio y detén al terminar la jugada. Máximo $_maxManualSeconds segundos.',
              style: theme.textTheme.bodySmall?.copyWith(color: palette.onHeroMuted),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ]),
      ),
    );
  }
}
