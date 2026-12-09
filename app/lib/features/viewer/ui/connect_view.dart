import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:replay_protocol/replay_protocol.dart';

import '../../../app/ui_kit.dart';
import '../../../core/capabilities.dart';
import '../../../l10n/app_localizations.dart';
import '../../discovery/discovered_camera.dart';
import '../../discovery/nsd.dart';
import '../data/viewer_api.dart';
import '../scan/qr_scan_page.dart';
import '../viewer_providers.dart';

String? pairErrorText(AppLocalizations l10n, PairError? error) => switch (error) {
      null => null,
      PairError.invalidAddress => l10n.viewerAddressInvalid,
      PairError.wrongCode => l10n.viewerCodeWrong,
      PairError.tooManyAttempts => l10n.viewerCodeTooManyAttempts,
      PairError.unreachable => l10n.viewerCameraUnreachable,
      PairError.sessionExpired => l10n.viewerSessionExpired,
      PairError.relayMissing => l10n.viewerRelayMissing,
      PairError.cameraNotFound => l10n.viewerCameraNotFound,
    };

class _FormFrame extends StatelessWidget {
  const _FormFrame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      );
}

/// Android: pick a Camera found over NSD, scan its QR, or type the address shown under it.
class AddressForm extends ConsumerStatefulWidget {
  const AddressForm({super.key});

  @override
  ConsumerState<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<AddressForm> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => ref.read(viewerSetupProvider.notifier).setAddress(_controller.text);

  Future<void> _scan() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final denied = AppLocalizations.of(context).viewerScanPermissionDenied;
    if (!await ref.read(qrScannerProvider).requestPermission()) {
      messenger.showSnackBar(SnackBar(content: Text(denied)));
      return;
    }
    final link = await navigator.push<CameraLink>(MaterialPageRoute(builder: (_) => const QrScanPage()));
    if (link != null && mounted) await ref.read(viewerSetupProvider.notifier).connectTo(link);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = ref.watch(viewerSetupProvider.select((s) => s.error));
    final canScan = ref.watch(qrScannerAvailableProvider).value ?? false;
    final canBrowse = ref.watch(capabilitiesProvider).canBrowseNsd;

    final back = Row(children: [
      IconButton(
        key: const ValueKey('connect-camera-back'),
        tooltip: l10n.l10nFixConnectBackToMenu,
        onPressed: () => context.go('/'),
        icon: const Icon(Icons.arrow_back),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          l10n.viewerConnectTitle,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      Icon(Icons.sensors, color: theme.colorScheme.primary),
    ]);

    Widget actionTile({
      required Key key,
      required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) =>
        Material(
          key: key,
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .5),
          borderRadius: BorderRadius.circular(kControlRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Icon(icon, color: theme.colorScheme.primary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ]),
                ),
              ]),
            ),
          ),
        );

    final actions = [
      if (canScan)
        actionTile(
          key: const ValueKey('viewer-scan-qr'),
          icon: Icons.qr_code_scanner,
          title: l10n.viewerScanQr,
          subtitle: l10n.l10nFixConnectScanHint,
          onTap: _scan,
        ),
      actionTile(
        key: const ValueKey('viewer-remote-code'),
        icon: Icons.pin_outlined,
        title: l10n.viewerRemoteCodeButton,
        subtitle: l10n.viewerCodeLabel,
        onTap: () => showDialog<void>(context: context, builder: (_) => const _RemoteCodeDialog()),
      ),
    ];

    final nearby = canBrowse
        ? const _NearbyCameras()
        : Text(l10n.l10nFixConnectScanOrType, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant));

    final manual = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (canBrowse) SectionHeader.editorial(l10n.viewerNearbyOther),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: TextField(
            controller: _controller,
            // The keyboard would hide the nearby list.
            autofocus: !canBrowse,
            keyboardType: TextInputType.url,
            autocorrect: false,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: l10n.viewerAddressLabel,
              hintText: 'http://192.168.1.20:$defaultPort',
              errorText: pairErrorText(l10n, error),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kControlRadius)),
          ),
          onPressed: _submit,
          child: Text(l10n.viewerAddressSubmit),
        ),
      ]),
    ]);

    Widget actionsColumn() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            actions[i],
          ],
        ]);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 720;
      final content = wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [nearby, const SizedBox(height: 20), manual])),
              const SizedBox(width: 24),
              Expanded(child: actionsColumn()),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              actionsColumn(),
              const SizedBox(height: 20),
              nearby,
              const SizedBox(height: 20),
              manual,
            ]);
      return Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              back,
              const SizedBox(height: 16),
              content,
            ]),
          ),
        ),
      );
    });
  }
}

/// Internet connection with only the 6-digit code: the relay finds the Camera showing it.
class _RemoteCodeDialog extends ConsumerStatefulWidget {
  const _RemoteCodeDialog();

  @override
  ConsumerState<_RemoteCodeDialog> createState() => _RemoteCodeDialogState();
}

class _RemoteCodeDialogState extends ConsumerState<_RemoteCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.length != 6) return;
    final navigator = Navigator.of(context);
    final ok = await ref.read(viewerSetupProvider.notifier).pairRemote(_controller.text);
    if (ok && navigator.mounted) navigator.pop();
    if (!ok && mounted) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final setup = ref.watch(viewerSetupProvider);
    return AlertDialog(
      title: Text(l10n.viewerRemoteCodeButton),
      content: TextField(
        controller: _controller,
        autofocus: true,
        enabled: !setup.busy,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 8),
        onChanged: (v) {
          if (v.length == 6) _submit();
        },
        decoration: InputDecoration(
          labelText: l10n.viewerCodeLabel,
          counterText: '',
          errorText: pairErrorText(l10n, setup.error),
          errorMaxLines: 3,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius)),
        ),
      ),
      actions: [
        TextButton(onPressed: setup.busy ? null : () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
      ],
    );
  }
}

/// Cameras announced on this network (NSD). Tapping one goes on to its code.
class _NearbyCameras extends ConsumerWidget {
  const _NearbyCameras();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cameras = ref.watch(discoveredCamerasProvider).value ?? const <DiscoveredCamera>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader.editorial(l10n.viewerNearbyTitle),
      if (cameras.isEmpty)
        ListTile(
          key: const ValueKey('viewer-nearby-searching'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.wifi_find),
          title: Text(l10n.viewerNearbySearching, style: theme.textTheme.bodyMedium),
        )
      else
        for (final camera in cameras)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
            key: ValueKey('viewer-nearby-${camera.cameraId}'),
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .5),
            borderRadius: BorderRadius.circular(kControlRadius),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              enabled: camera.compatible,
              leading: const Icon(Icons.videocam),
              title: Text(camera.name),
              subtitle: Text(camera.compatible ? cameraKey(camera.base) : l10n.viewerNearbyIncompatible),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => ref.read(viewerSetupProvider.notifier).setAddress(cameraKey(camera.base)),
            ),
            ),
          ),
    ]);
  }
}

/// Enter the 6-digit code shown on the Camera (POST /pair).
class PairForm extends ConsumerStatefulWidget {
  const PairForm({super.key});

  @override
  ConsumerState<PairForm> createState() => _PairFormState();
}

class _PairFormState extends ConsumerState<PairForm> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.length != 6) return;
    final ok = await ref.read(viewerSetupProvider.notifier).pair(_controller.text);
    if (!ok && mounted) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final setup = ref.watch(viewerSetupProvider);
    return _FormFrame(children: [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: IconButton(
          key: const ValueKey('connect-camera-back'),
          tooltip: l10n.l10nFixConnectBackToMenu,
          onPressed: setup.busy ? null : () => context.go('/'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      Text(l10n.viewerCodeTitle, style: Theme.of(context).textTheme.headlineSmall),
      if (setup.base case final base?) ...[
        const SizedBox(height: 8),
        Text(l10n.viewerCameraAt(cameraKey(base)), style: Theme.of(context).textTheme.bodyMedium),
      ],
      const SizedBox(height: 24),
      TextField(
        controller: _controller,
        autofocus: true,
        enabled: !setup.busy,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 8),
        textInputAction: TextInputAction.done,
        onChanged: (v) {
          if (v.length == 6) _submit();
        },
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: l10n.viewerCodeLabel,
          counterText: '',
          errorText: pairErrorText(l10n, setup.error),
          errorMaxLines: 3,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius)),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: setup.busy ? null : _submit,
        child: setup.busy
            ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3))
            : Text(l10n.viewerCodeSubmit),
      ),
      if (!setup.addressFixed) ...[
        const SizedBox(height: 8),
        TextButton(
          onPressed: setup.busy ? null : () => ref.read(viewerSetupProvider.notifier).changeCamera(),
          child: Text(l10n.viewerChangeCamera),
        ),
      ],
    ]);
  }
}
