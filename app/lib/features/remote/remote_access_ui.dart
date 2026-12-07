import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/server_controller.dart';
import 'relay_status.dart';
import 'remote_providers.dart';

/// Camera: local pairing is automatic. Internet access is enabled by the app administrator
/// when a relay endpoint is provisioned in the build; trainers do not configure servers.
class RemoteAccessSwitch extends ConsumerWidget {
  const RemoteAccessSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final enabled = ref.watch(remoteAccessEnabledProvider);
    final relay = ref.watch(relayUrlProvider);
    final server = ref.watch(cameraServerProvider);
    final configured = relay != null;
    final available = configured && enabled && server.relayStatus == RelayStatus.online;
    final subtitle = !configured
        ? 'Conexión local automática: conecta ambos móviles a la misma Wi-Fi o punto de acceso.'
        : !enabled
            ? 'La cámara está lista para conexiones en la misma red. Activa el acceso remoto solo cuando lo necesites.'
            : available
                ? 'Disponible desde otras redes${server.remoteViewers > 0 ? ' · ${server.remoteViewers} entrenador(es) conectado(s)' : ''}.'
                : 'Preparando la conexión remota…';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SwitchListTile.adaptive(
        key: const ValueKey('camera-remote-switch'),
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: const Text('Permitir conexión desde otras redes'),
        subtitle: Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(
          color: available ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
        )),
        value: enabled && configured,
        onChanged: configured
            ? (value) => unawaited(ref.read(remoteAccessEnabledProvider.notifier).set(value))
            : null,
      ),
    ]);
  }
}

/// Settings: simple status for the trainer. Network infrastructure is provisioned by the
/// club/app administrator, not configured on every handset.
class RelaySettingsTile extends ConsumerWidget {
  const RelaySettingsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final relay = ref.watch(relayUrlProvider);
    final theme = Theme.of(context);
    return ListTile(
      key: const ValueKey('settings-connection'),
      leading: Icon(relay == null ? Icons.wifi_rounded : Icons.public_rounded,
          color: relay == null ? theme.colorScheme.primary : theme.colorScheme.tertiary),
      title: const Text('Conexión con la cámara'),
      subtitle: Text(relay == null
          ? 'Automática dentro de la misma Wi-Fi. Para conectar desde fuera del pabellón, contacta con el administrador.'
          : 'Conexión local automática y acceso remoto preparado por el administrador.'),
    );
  }
}
