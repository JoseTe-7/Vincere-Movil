import 'package:flutter/material.dart';

/// Shared dashboard layout for the remote-camera Viewer and YouTube direct capture.
///
/// The live preview keeps a stable aspect ratio. Controls are placed in a bounded scroll region,
/// so short phones, landscape phones and large system text cannot force a RenderFlex overflow.
class ClipCaptureWorkspace extends StatelessWidget {
  const ClipCaptureWorkspace({
    super.key,
    required this.livePanel,
    required this.controlsBuilder,
    required this.clipList,
    this.recordingBar,
  });

  final Widget livePanel;
  final Widget Function(bool compact, bool tight) controlsBuilder;
  final Widget clipList;
  final Widget? recordingBar;

  Widget _scrollableControls({required bool compact, required bool tight}) =>
      SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (recordingBar != null) recordingBar!,
            controlsBuilder(compact, tight),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth > constraints.maxHeight && constraints.maxWidth >= 560;
        final short = constraints.maxHeight < 620;
        if (wide) {
          final panelWidth = constraints.maxWidth >= 1000
              ? 400.0
              : (constraints.maxWidth * 0.42).clamp(260.0, 360.0).toDouble();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: livePanel),
              SizedBox(
                width: panelWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(
                      flex: 2,
                      child: _scrollableControls(
                        compact: short || constraints.maxHeight < 760,
                        tight: short || constraints.maxHeight < 400,
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(flex: 3, child: clipList),
                  ],
                ),
              ),
            ],
          );
        }

        // Do not set a minimum taller than the available space: on compact phones or with
        // large system insets that made num.clamp throw and could cascade into RenderFlex errors.
        final maxPreviewHeight = constraints.maxHeight * (short ? 0.30 : 0.38);
        final previewHeight = (constraints.maxWidth * 9 / 16)
            .clamp(0.0, maxPreviewHeight).toDouble();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: previewHeight, child: livePanel),
            Flexible(
              flex: short ? 3 : 2,
              child: _scrollableControls(
                compact: short || constraints.maxHeight < 760,
                tight: short,
              ),
            ),
            const Divider(height: 1),
            Expanded(flex: short ? 2 : 3, child: clipList),
          ],
        );
      });
}
