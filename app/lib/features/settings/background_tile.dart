import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/keep_alive.dart';

/// "Keep the connection alive with the screen off": explains the foreground service the Viewer
/// starts and lets the coach exempt the app from battery optimization, which some phones apply even
/// to foreground services after a while with the screen off.
class BackgroundPersistenceTile extends StatefulWidget {
  const BackgroundPersistenceTile({super.key});

  @override
  State<BackgroundPersistenceTile> createState() => _BackgroundPersistenceTileState();
}

class _BackgroundPersistenceTileState extends State<BackgroundPersistenceTile> with WidgetsBindingObserver {
  bool? _exempt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the system settings screen: show the new state.
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final exempt = await AppKeepAlive.isIgnoringBatteryOptimizations();
    if (mounted) setState(() => _exempt = exempt);
  }

  @override
  Widget build(BuildContext context) {
    final exempt = _exempt;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return const ListTile(
        key: ValueKey('settings-background'),
        leading: Icon(Icons.lock_clock_outlined),
        title: Text('Conexión con la pantalla bloqueada'),
        subtitle: Text('Mientras hay una cámara conectada, la app mantiene el enlace con la pantalla bloqueada '
            '(sesión de audio en segundo plano; verás el indicador de audio del sistema). No hace falta ajustar nada.'),
      );
    }
    return ListTile(
      key: const ValueKey('settings-background'),
      leading: Icon(exempt == false ? Icons.battery_alert_outlined : Icons.battery_charging_full_outlined),
      title: const Text('Conexión con la pantalla apagada'),
      subtitle: Text(switch (exempt) {
        null => '…',
        true => 'Activa: VincereHandball no está limitada por el ahorro de batería. '
            'Mientras haya una cámara conectada se muestra una notificación fija.',
        false => 'Mientras hay una cámara conectada la app sigue activa con la pantalla apagada. '
            'Para que ningún móvil la detenga, elige «Sin restricciones» / «No optimizar» para VincereHandball.',
      }),
      trailing: exempt == false
          ? FilledButton.tonal(
              onPressed: () async {
                await AppKeepAlive.openBatterySettings();
              },
              child: const Text('Ajustar'),
            )
          : null,
    );
  }
}
