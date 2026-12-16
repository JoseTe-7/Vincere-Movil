import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../multitag/tagger_secret.dart';
import '../../remote/remote_link.dart';
import '../../remote/remote_providers.dart';
import '../data/viewer_api.dart';
import '../viewer_providers.dart';
import 'connect_view.dart' show pairErrorText;

/// The Web App's way to a Camera: over the internet (relay), with its 6-digit code or the pasted
/// link of its QR. A browser on HTTPS cannot use the local network, NSD or the QR scanner.
class WebConnectForm extends ConsumerStatefulWidget {
  const WebConnectForm({super.key});

  @override
  ConsumerState<WebConnectForm> createState() => _WebConnectFormState();
}

class _WebConnectFormState extends ConsumerState<WebConnectForm> {
  final _code = TextEditingController();
  final _link = TextEditingController();
  String? _linkError;

  @override
  void dispose() {
    _code.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _submitCode() async {
    if (_code.text.length != 6 || ref.read(viewerSetupProvider).busy) return;
    final ok = await ref.read(viewerSetupProvider.notifier).pairRemote(_code.text);
    if (!ok && mounted) _code.clear();
  }

  Future<void> _submitLink() async {
    final l10n = AppLocalizations.of(context);
    final raw = _link.text.trim();
    final link = parseScannedCameraLink(raw);
    final remote = link == null ? null : parseRemoteInfo(raw);
    setState(() => _linkError = link == null
        ? l10n.webConnectLinkInvalid
        : remote == null
            ? l10n.webConnectLinkNoRemote
            : null);
    if (link == null || remote == null) return;
    ref.read(scannedRemoteInfoProvider.notifier).set(remote);
    ref.read(scannedTaggerSecretProvider.notifier).set(parseTaggerSecret(raw));
    await ref.read(viewerSetupProvider.notifier).connectTo(link);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final setup = ref.watch(viewerSetupProvider);
    final hasRelay = ref.watch(relayUrlProvider) != null;
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius));
    final muted = theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              IconButton(
                key: const ValueKey('connect-camera-back'),
                tooltip: l10n.l10nFixConnectBackToMenu,
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(l10n.webConnectTitle,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Icon(Icons.sensors, color: scheme.primary),
            ]),
            const SizedBox(height: 12),
            Text(hasRelay ? l10n.webConnectIntro : l10n.webConnectNoRelay,
                key: ValueKey(hasRelay ? 'web-connect-intro' : 'web-connect-no-relay'), style: muted),
            if (hasRelay) ...[
              const SizedBox(height: 20),
              TextField(
                key: const ValueKey('web-connect-code'),
                controller: _code,
                enabled: !setup.busy,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(letterSpacing: 8),
                onChanged: (v) {
                  if (v.length == 6) _submitCode();
                },
                onSubmitted: (_) => _submitCode(),
                decoration: InputDecoration(
                  labelText: l10n.viewerCodeLabel,
                  counterText: '',
                  errorText: pairErrorText(l10n, setup.error),
                  errorMaxLines: 3,
                  border: border,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: setup.busy ? null : _submitCode,
                child: setup.busy
                    ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3))
                    : Text(l10n.webConnectCodeSubmit),
              ),
            ],
            const SizedBox(height: 24),
            SectionHeader.editorial(l10n.webConnectOrLink),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('web-connect-link'),
              controller: _link,
              enabled: !setup.busy,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _submitLink(),
              decoration: InputDecoration(
                labelText: l10n.webConnectLinkLabel,
                hintText: l10n.webConnectLinkHint,
                errorText: _linkError,
                errorMaxLines: 3,
                border: border,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: setup.busy ? null : _submitLink, child: Text(l10n.webConnectLinkSubmit)),
          ]),
        ),
      ),
    );
  }
}
