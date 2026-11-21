import 'package:flutter/material.dart';

/// Shared dashboard layout for the remote-camera Viewer and YouTube direct capture.
/// Both modes keep the live picture, capture actions, and clip list in the same places.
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

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth > constraints.maxHeight && constraints.maxWidth >= 560;
        if (wide) {
          final panelWidth = constraints.maxWidth >= 1000
              ? 400.0
              : (constraints.maxWidth * 0.42).clamp(260.0, 360.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: livePanel),
              SizedBox(
                width: panelWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (recordingBar != null) recordingBar!,
                    controlsBuilder(constraints.maxHeight < 480, constraints.maxHeight < 400),
                    const Divider(height: 1),
                    Expanded(child: clipList),
                  ],
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: (constraints.maxWidth * 9 / 16).clamp(120.0, constraints.maxHeight * 0.42),
              child: livePanel,
            ),
            if (recordingBar != null) recordingBar!,
            controlsBuilder(constraints.maxHeight < 760, false),
            const Divider(height: 1),
            Expanded(child: clipList),
          ],
        );
      });
}
