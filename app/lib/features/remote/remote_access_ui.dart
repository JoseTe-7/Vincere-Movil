import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/server_controller.dart';
import 'relay_status.dart';
import 'remote_providers.dart';

/// Camera: "Acceso por internet" switch with the relay's state. Lives in the pairing card.
class RemoteAccessSwitch extends ConsumerWidget {
  const RemoteAccessSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final enabled = ref.watch(remoteAccessEnabledProvider);
    final relay = ref.watch(relayUrlProvider);
    final server = ref.watch(cameraServerProvider);
    final status = server.relayStatus;
    final (text, color) = switch ((enabled, relay, status)) {
      (false, _, _) => ('Solo en la misma red local. Actívalo para que el entrenador se conecte desde datos móviles u otra Wi-Fi.', null),
      (true, null, _) => ('Falta la dirección del servidor relay: configúrala en Ajustes → Acceso por internet.', theme.colorScheme.error),
      (true, _, RelayStatus.online) => (
          'Disponible por internet${server.remoteViewers > 0 ? ' · ${server.remoteViewers} remoto(s) conectado(s)' : ''}. Mismo QR y mismo código.',
          theme.colorScheme.primary,
        ),
      (true, _, RelayStatus.unauthorized) => ('El relay rechazó esta cámara. Reinstala o cambia de servidor.', theme.colorScheme.error),
      (true, _, RelayStatus.error) => ('Sin conexión con el relay; reintentando…', theme.colorScheme.tertiary),
      _ => ('Conectando con el relay…', null),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SwitchListTile(
        key: const ValueKey('camera-remote-switch'),
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: const Text('Acceso por internet'),
        subtitle: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: color)),
        value: enabled,
        onChanged: (v) => unawaited(ref.read(remoteAccessEnabledProvider.notifier).set(v)),
      ),
    ]);
  }
}

/// Settings: address of the relay server used for remote access (Camera and Viewer).
class RelaySettingsTile extends ConsumerStatefulWidget {
  const RelaySettingsTile({super.key});

  @override
  ConsumerState<RelaySettingsTile> createState() => _RelaySettingsTileState();
}

class _RelaySettingsTileState extends ConsumerState<RelaySettingsTile> {
  late final _controller = TextEditingController(text: ref.read(relayUrlProvider)?.toString() ?? '');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await ref.read(relayUrlProvider.notifier).set(_controller.text);
    if (!mounted) return;
    setState(() => _error = ok ? null : 'Dirección no válida. Usa https://relay.tudominio.com');
    if (ok) {
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Servidor relay guardado')));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Para conectar desde otra red, la cámara y el entrenador usan un servidor relay '
              '(ver RELAY_SETUP.md). Escribe su dirección o déjala vacía para usar la de la compilación.'),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('settings-relay-url'),
            controller: _controller,
            keyboardType: TextInputType.url,
            autocorrect: false,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Dirección del relay',
              hintText: 'https://relay.tudominio.com',
              errorText: _error,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(icon: const Icon(Icons.save_outlined), onPressed: _save),
            ),
          ),
        ]),
      );
}
