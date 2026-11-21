import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../core/app_info.dart';
import '../../core/preferences.dart';
import 'drive_provider.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  static const _nameKey = 'profile.name';
  static const _emailKey = 'profile.email';
  static const _photoKey = 'profile.photoBase64';

  final _name = TextEditingController();
  final _email = TextEditingController();
  GoogleSignInAccount? _account;
  String? _photoBase64;
  String? _message;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = ref.read(sharedPreferencesProvider);
    GoogleSignInAccount? account;
    try {
      account = await ref.read(googleDriveServiceProvider).restoreAccount();
    } catch (error) {
      _message = 'Google Drive todavía no está configurado: $error';
    }
    if (!mounted) return;
    _name.text = prefs.getString(_nameKey) ?? account?.displayName ?? '';
    _email.text = prefs.getString(_emailKey) ?? account?.email ?? '';
    setState(() {
      _account = account;
      _photoBase64 = prefs.getString(_photoKey);
      _loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_nameKey, _name.text.trim());
    await prefs.setString(_emailKey, _email.text.trim());
    if (mounted) {
      setState(() => _message = 'Perfil guardado en este dispositivo.');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil guardado.')));
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75, maxWidth: 512, maxHeight: 512);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      final encoded = base64Encode(bytes);
      await ref.read(sharedPreferencesProvider).setString(_photoKey, encoded);
      if (mounted) setState(() => _photoBase64 = encoded);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo cargar la foto: $error')));
    }
  }

  Future<void> _removePhoto() async {
    await ref.read(sharedPreferencesProvider).remove(_photoKey);
    if (mounted) setState(() => _photoBase64 = null);
  }

  Future<void> _connectDrive() async {
    setState(() { _busy = true; _message = null; });
    try {
      final account = await ref.read(googleDriveServiceProvider).connect();
      if (!mounted) return;
      if (_email.text.trim().isEmpty) _email.text = account.email;
      if (_name.text.trim().isEmpty) _name.text = account.displayName ?? '';
      await _save();
      setState(() { _account = account; _message = 'Google Drive conectado como ${account.email}.'; });
    } catch (error) {
      if (mounted) setState(() => _message = 'No se pudo conectar con Google Drive: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnectDrive() async {
    setState(() { _busy = true; _message = null; });
    try {
      await ref.read(googleDriveServiceProvider).disconnect();
      if (mounted) setState(() { _account = null; _message = 'Google Drive desconectado.'; });
    } catch (error) {
      if (mounted) setState(() => _message = 'No se pudo desconectar: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ImageProvider<Object>? get _avatarImage {
    final local = _photoBase64;
    if (local != null && local.isNotEmpty) {
      try { return MemoryImage(base64Decode(local)); } catch (_) { return null; }
    }
    final url = _account?.photoUrl;
    return url == null ? null : NetworkImage(url);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          leading: const VincereNavigationLeading(),
          leadingWidth: 104,
          title: const Text('Perfil'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final connected = _account != null;
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,title: const Text('Perfil de usuario')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(radius: 56, backgroundImage: _avatarImage, child: _avatarImage == null ? const Icon(Icons.person_outline, size: 54) : null),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(onPressed: _busy ? null : _pickPhoto, icon: const Icon(Icons.photo_camera_back_outlined), label: const Text('Cambiar foto')),
                          if (_photoBase64 != null) TextButton.icon(onPressed: _busy ? null : _removePhoto, icon: const Icon(Icons.delete_outline), label: const Text('Quitar')),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person_outline))),
                const SizedBox(height: 14),
                TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo electrónico', border: OutlineInputBorder(), prefixIcon: Icon(Icons.mail_outline))),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerRight, child: FilledButton.icon(onPressed: _busy ? null : _save, icon: const Icon(Icons.save_outlined), label: const Text('Guardar perfil'))),
                const Divider(height: 36),
                Text('Google Drive', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        const Icon(Icons.cloud_outlined, size: 32),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(connected ? 'Conectado' : 'No conectado', style: theme.textTheme.titleMedium),
                          Text(connected ? _account!.email : 'Conecta tu cuenta para enviar sesiones y vídeos.', style: theme.textTheme.bodySmall),
                        ])),
                        Icon(connected ? Icons.check_circle : Icons.cloud_off_outlined, color: connected ? Colors.green : theme.colorScheme.outline),
                      ]),
                      const SizedBox(height: 14),
                      if (connected)
                        OutlinedButton.icon(onPressed: _busy ? null : _disconnectDrive, icon: const Icon(Icons.link_off), label: const Text('Desconectar Google Drive'))
                      else
                        FilledButton.icon(onPressed: _busy ? null : _connectDrive, icon: const Icon(Icons.login), label: const Text('Conectar con Google')),
                      if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
                    ]),
                  ),
                ),
                if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: SelectableText(_message!, style: theme.textTheme.bodySmall)),
                const SizedBox(height: 8),
                if (defaultTargetPlatform == TargetPlatform.android)
                  _DriveDiagnostics(serverClientIdConfigured: ref.read(googleDriveServiceProvider).isConfigured),
                const SizedBox(height: 8),
                Text('La conexión de Drive permite elegir una carpeta y subir allí vídeos y entrenamientos. Tu perfil y tu foto se guardan localmente en esta tablet.', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// Shows what Google checks when signing in on Android (package + SHA-1 of this APK's signature),
/// so a tester's failure can be traced to a missing fingerprint in the Cloud Console in seconds.
class _DriveDiagnostics extends StatelessWidget {
  const _DriveDiagnostics({required this.serverClientIdConfigured});

  final bool serverClientIdConfigured;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        key: const ValueKey('drive-diagnostics'),
        leading: const Icon(Icons.fact_check_outlined),
        title: const Text('Diagnóstico de conexión con Google'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<AppIdentity?>(
            future: AppIdentity.load(),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const LinearProgressIndicator();
              final identity = snapshot.data;
              final report = identity?.report(serverClientIdConfigured: serverClientIdConfigured) ??
                  'Datos de firma no disponibles en esta plataforma.\n'
                      'GOOGLE_SERVER_CLIENT_ID incluido en esta compilación: ${serverClientIdConfigured ? 'sí' : 'NO'}';
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SelectableText(report, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                Text(
                  'Si otra persona no puede conectar, pídele que abra esta pantalla en SU móvil y registra '
                  'ESA huella SHA-1 en el cliente OAuth «Android» de Google Cloud (con el paquete indicado).',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: report));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diagnóstico copiado.')));
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Copiar diagnóstico'),
                ),
              ]);
            },
          ),
        ],
      ),
    );
  }
}
