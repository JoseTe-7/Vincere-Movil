
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:vincere_handball/app/ui_kit.dart';

import '../../l10n/app_localizations.dart';
import '../remote/remote_access_ui.dart';
import '../server/server_controller.dart';

/// "6 digits as 123 456", easier to read across a field.
String spacedPairingCode(String code) => code.length == 6 ? '${code.substring(0, 3)} ${code.substring(3)}' : code;

/// Opens the quick-invitation card (QR + pairing code) over the camera viewfinder.
Future<void> showInviteSheet(BuildContext context) =>
    showAppSheet<void>(context, builder: (_) => const InviteSheet());

/// Quick invitation card of the camera HUD: a large white-framed QR next to the 6-digit code, with
/// the live viewer count and the remote-access switch below. It replaces the pairing block that
/// used to sit permanently in the setup panel.
///
/// A segmented switch picks what the invitation grants. "Viewer" (default, least privilege) carries
/// no multi-tagger secret: whoever scans it can watch and save clips. "Tagger" adds the team key,
/// so a second analyst scanning it joins the tagging session and tags alongside the host.
class InviteSheet extends ConsumerStatefulWidget {
  const InviteSheet({super.key});

  @override
  ConsumerState<InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<InviteSheet> {
  bool _tagger = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final server = ref.watch(cameraServerProvider);
    final url = server.urlFor(tagger: _tagger);

    final Widget qr = server.running && url != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(kControlRadius),
            child: QrImageView(
              key: const Key('camera-pairing-qr'),
              data: url,
              size: 200,
              padding: const EdgeInsets.all(12),
              backgroundColor: Colors.white,
              semanticsLabel: url,
            ),
          )
        : SizedBox.square(
            dimension: 200,
            child: Center(
              child: Icon(
                server.error != null ? Icons.error_outline : (server.running ? Icons.wifi_off : Icons.qr_code_2),
                size: 56,
                color: server.error != null ? scheme.error : scheme.onSurfaceVariant,
              ),
            ),
          );

    final code = spacedPairingCode(server.code);
    final details = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(l10n.cameraPairingCode, style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 4),
      Row(children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              code,
              key: const Key('camera-pairing-code'),
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.l10nFixCameraCopyCode,
          icon: const Icon(Icons.copy_rounded),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: server.code));
            messenger.showSnackBar(SnackBar(content: Text(l10n.l10nFixCameraCodeCopied)));
          },
        ),
      ]),
      const SizedBox(height: 10),
      Chip(
        avatar: Icon(Icons.people_alt_rounded, size: 18, color: scheme.primary),
        label: Text(l10n.cameraViewersConnected(server.viewers)),
      ),
      const SizedBox(height: 10),
      SegmentedButton<bool>(
        key: const Key('invite-mode'),
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: false,
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: Text(l10n.multitagFlowInviteViewer),
          ),
          ButtonSegment(
            value: true,
            icon: const Icon(Icons.groups_rounded, size: 18),
            label: Text(l10n.multitagFlowInviteTagger),
            enabled: server.taggerSecret != null,
          ),
        ],
        selected: {_tagger},
        onSelectionChanged: (v) => setState(() => _tagger = v.first),
      ),
      const SizedBox(height: 8),
      Text(
        _tagger ? l10n.multitagFlowInviteTaggerHint : l10n.multitagFlowInviteViewerHint,
        key: const Key('invite-mode-hint'),
        style: theme.textTheme.bodySmall,
      ),
      if (_tagger) ...[
        const SizedBox(height: 4),
        Text(
          l10n.multitagFlowInviteTaggerWarn,
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.tertiary),
        ),
      ],
      const SizedBox(height: 10),
      if (server.error != null)
        Text(l10n.serverStartFailed(server.error!), style: TextStyle(color: scheme.error))
      else if (!server.running)
        Text(l10n.serverStarting, style: theme.textTheme.bodySmall)
      else if (url == null)
        Text(l10n.cameraPairingNoNetwork, style: TextStyle(color: scheme.tertiary))
      else ...[
        Text(l10n.cameraPairingScanHint, style: theme.textTheme.bodySmall),
        SelectableText(url, key: const Key('camera-pairing-url'), style: theme.textTheme.bodyMedium),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('invite-copy-link'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: url));
              messenger.showSnackBar(SnackBar(content: Text(l10n.multitagFlowLinkCopied)));
            },
            icon: const Icon(Icons.link_rounded, size: 18),
            label: Text(l10n.multitagFlowCopyLink),
          ),
        ),
      ],
    ]);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
            l10n.cameraPairingTitle,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            if (c.maxWidth < 480) {
              return Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
                qr,
                const SizedBox(height: 16),
                Align(alignment: AlignmentDirectional.centerStart, child: details),
              ]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              qr,
              const SizedBox(width: 24),
              Expanded(child: details),
            ]);
          }),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const RemoteAccessSwitch(),
        ]),
    );
  }
}
