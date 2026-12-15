import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';

/// The brand splash drawn over the app while it starts. It needs no MaterialApp or Navigator, so it
/// cannot touch the initial route (web deep links).
///
/// It always leaves: once [ready], after [minimum] on screen, it fades out and calls [onDone].
class BootSplash extends StatefulWidget {
  const BootSplash({super.key, required this.ready, required this.locale, required this.onDone});

  final bool ready;
  final Locale locale;
  final VoidCallback onDone;

  /// The navy of the native launch screens and of web/index.html, whatever the appearance.
  static const background = Color(0xFF07111F);
  static const foreground = Color(0xFFFFFFFF);

  static const minimum = Duration(milliseconds: 700);
  static const loadingAfter = Duration(milliseconds: 1000);
  static const intro = Duration(milliseconds: 600);
  static const exit = Duration(milliseconds: 250);
  static const reducedFade = Duration(milliseconds: 150);

  @override
  State<BootSplash> createState() => _BootSplashState();
}

class _BootSplashState extends State<BootSplash> with TickerProviderStateMixin {
  AnimationController? _intro;
  AnimationController? _exit;
  Timer? _minimumTimer, _loadingTimer;
  bool _minimumElapsed = false;
  bool _showLoading = false;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _minimumTimer = Timer(BootSplash.minimum, () {
      _minimumElapsed = true;
      _maybeLeave();
    });
    _loadingTimer = Timer(BootSplash.loadingAfter, () => setState(() => _showLoading = true));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro != null) return;
    _reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // `preserve`: with reduced motion the short fade is the whole animation, not to be skipped.
    AnimationController controller(Duration duration) => AnimationController(
          vsync: this,
          duration: _reduced ? BootSplash.reducedFade : duration,
          animationBehavior: AnimationBehavior.preserve,
        );
    _intro = controller(BootSplash.intro)..forward();
    _exit = controller(BootSplash.exit);
  }

  @override
  void didUpdateWidget(BootSplash oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeLeave();
  }

  void _maybeLeave() {
    final exit = _exit;
    if (!widget.ready || !_minimumElapsed || exit == null || exit.status != AnimationStatus.dismissed) return;
    exit.forward().then((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _minimumTimer?.cancel();
    _loadingTimer?.cancel();
    _intro?.dispose();
    _exit?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = lookupAppLocalizations(widget.locale);
    final intro = _intro!;
    final grow = CurvedAnimation(parent: intro, curve: Curves.easeOutCubic);
    final scale = _reduced ? const AlwaysStoppedAnimation(1.0) : Tween(begin: .86, end: 1.0).animate(grow);
    final nameOpacity = CurvedAnimation(
      parent: intro,
      curve: _reduced ? Curves.linear : const Interval(.25, 1, curve: Curves.easeOut),
    );
    const style = TextStyle(
      fontFamily: 'Roboto',
      color: BootSplash.foreground,
      decoration: TextDecoration.none,
    );

    return BlockSemantics(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: FadeTransition(
          opacity: ReverseAnimation(_exit!),
          child: ColoredBox(
            color: BootSplash.background,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final side = math.min(constraints.biggest.shortestSide * .45, 240.0);
                  final pixels = (side * MediaQuery.devicePixelRatioOf(context)).round();
                  return Stack(
                    children: [
                      // Exactly centred, where the native launch screen left it.
                      Center(
                        child: ScaleTransition(
                          scale: scale,
                          child: Image.asset(
                            'assets/branding/vincere_mark.png',
                            key: const Key('boot-logo'),
                            width: side,
                            height: side,
                            cacheWidth: pixels > 0 ? math.min(pixels, 512) : null,
                            excludeFromSemantics: true,
                            errorBuilder: (_, _, _) => SizedBox.square(dimension: side),
                          ),
                        ),
                      ),
                      Positioned(
                        top: constraints.maxHeight / 2 + side / 2 + 12,
                        left: 16,
                        right: 16,
                        child: FadeTransition(
                          opacity: nameOpacity,
                          child: Text(
                            l10n.appTitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: style.copyWith(fontSize: 24, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      if (_showLoading)
                        Positioned(
                          bottom: MediaQuery.paddingOf(context).bottom + 24,
                          left: 16,
                          right: 16,
                          child: Text(
                            l10n.splashLoading,
                            textAlign: TextAlign.center,
                            style: style.copyWith(
                              fontSize: 14,
                              color: BootSplash.foreground.withValues(alpha: .72),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
