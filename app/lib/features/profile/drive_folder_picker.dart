import 'package:flutter/material.dart';

import 'google_drive_service.dart';

/// Folder selection is restricted to the account connected from the app's Profile page.
Future<DriveFolder?> showDriveFolderPicker(
  BuildContext context,
  GoogleDriveService service, {
  String title = 'Elegir carpeta de Google Drive',
}) => showDialog<DriveFolder>(
      context: context,
      builder: (_) => _DriveFolderPicker(service: service, title: title),
    );

class _DriveFolderPicker extends StatefulWidget {
  const _DriveFolderPicker({required this.service, required this.title});
  final GoogleDriveService service;
  final String title;

  @override
  State<_DriveFolderPicker> createState() => _DriveFolderPickerState();
}

class _DriveFolderPickerState extends State<_DriveFolderPicker> {
  final _path = <DriveFolder>[];
  late Future<List<DriveFolder>> _folders = widget.service.listFolders(null);
  bool _creating = false;

  String get _currentName => _path.isEmpty ? 'Mi unidad' : _path.last.name;
  String? get _currentId => _path.isEmpty ? null : _path.last.id;

  Future<void> _open(DriveFolder folder) async {
    setState(() {
      _path.add(folder);
      _folders = widget.service.listFolders(folder.id);
    });
  }

  void _up() {
    if (_path.isEmpty) return;
    setState(() {
      _path.removeLast();
      _folders = widget.service.listFolders(_currentId);
    });
  }

  Future<void> _newFolder() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Nueva carpeta'),
          content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'Nombre de la carpeta')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Crear')),
          ],
        );
      },
    );
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    setState(() => _creating = true);
    try {
      final created = await widget.service.createFolder(name, parentId: _currentId);
      if (mounted) {
        setState(() {
          _path.add(created);
          _folders = widget.service.listFolders(created.id);
        });
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo crear la carpeta: $error')));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 480,
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                IconButton(tooltip: 'Volver', onPressed: _path.isEmpty ? null : _up, icon: const Icon(Icons.arrow_back)),
                Expanded(child: Text(_path.isEmpty ? 'Mi unidad' : _path.map((f) => f.name).join('  /  '), maxLines: 2, overflow: TextOverflow.ellipsis)),
                IconButton(tooltip: 'Crear carpeta', onPressed: _creating ? null : _newFolder, icon: const Icon(Icons.create_new_folder_outlined)),
              ]),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.pop(context, DriveFolder(id: _currentId, name: _currentName)),
                icon: const Icon(Icons.check),
                label: Text('Seleccionar «$_currentName»'),
              ),
              const Divider(),
              Expanded(
                child: FutureBuilder<List<DriveFolder>>(
                  future: _folders,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return Center(child: Text('No se pudieron cargar las carpetas: ${snapshot.error}'));
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final folders = snapshot.data!;
                    if (folders.isEmpty) return const Center(child: Text('No hay subcarpetas en esta ubicación.'));
                    return ListView.builder(
                      itemCount: folders.length,
                      itemBuilder: (context, index) {
                        final folder = folders[index];
                        return ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(folder.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _open(folder),
                        );
                      },
                    );
                  },
                ),
              ),
              if (_creating) const LinearProgressIndicator(),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))],
      );
}
