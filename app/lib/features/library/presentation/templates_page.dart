import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../../l10n/app_localizations.dart';
import '../../viewer/tags/tags.dart';
import '../../viewer/tags/tag_editor_page.dart';
import '../data/library_database.dart';
import '../data/templates.dart';
import '../labels.dart';
import '../library_providers.dart';

/// User-managed tag templates. Creation and editing are performed in the app; no JSON import is
/// offered. Built-in templates remain available and their names stay localized.
class TemplatesPage extends ConsumerWidget {
  const TemplatesPage({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const TemplatesPage());

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({String name, String sport})>(
      context: context,
      builder: (_) => const _CreateTemplateDialog(),
    );
    if (result == null || !context.mounted) return;
    final id = await ref.read(libraryDatabaseProvider).createTemplate(name: result.name, sport: result.sport);
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TemplateEditorPage(templateId: id)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final templates = ref.watch(libraryTemplatesProvider).value ?? const <TemplateRow>[];
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,title: Text(l10n.libraryTemplatesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('template-create'),
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nueva plantilla'),
      ),
      body: SafeArea(
        child: templates.isEmpty
            ? const Center(child: Text('Todavía no hay plantillas.'))
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 96, top: 8),
                itemCount: templates.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final template = templates[i];
                  return ListTile(
                    key: ValueKey('template-${template.id}'),
                    minTileHeight: 68,
                    leading: Icon(template.builtIn ? Icons.label_outline : Icons.folder_special_outlined),
                    title: Text(templateLabel(l10n, template)),
                    subtitle: Text(template.builtIn ? 'Plantilla incluida' : 'Plantilla personal'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => TemplateEditorPage(templateId: template.id)),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  );
                },
              ),
      ),
    );
  }
}

class TemplateEditorPage extends ConsumerStatefulWidget {
  const TemplateEditorPage({super.key, required this.templateId});

  final String templateId;

  @override
  ConsumerState<TemplateEditorPage> createState() => _TemplateEditorPageState();
}

class _TemplateEditorPageState extends ConsumerState<TemplateEditorPage> {
  late final Future<TemplateContent?> _load = ref.read(libraryDatabaseProvider).templateContent(widget.templateId);
  final _name = TextEditingController();
  List<LabelSpec> _tags = [];
  TemplateRow? _template;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _addTag() async {
    final result = await showTagDialog(context, color: tagPalette[_tags.length % tagPalette.length]);
    if (result == null || !mounted) return;
    setState(() => _tags.add(LabelSpec(id: const Uuid().v4(), name: result.name, color: result.color)));
  }

  Future<void> _editTag(int index) async {
    final tag = _tags[index];
    final l10n = AppLocalizations.of(context);
    final initialName = tag.name ?? builtInLabel(l10n, tag.id ?? '') ?? tag.id ?? '';
    final result = await showTagDialog(context, name: initialName, color: tag.color);
    if (result == null || !mounted) return;
    setState(() => _tags[index] = LabelSpec(id: tag.id, name: result.name, color: result.color));
  }

  Future<void> _save() async {
    final template = _template;
    if (template == null || _saving) return;
    if (!template.builtIn && _name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Escribe un nombre para la plantilla.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final db = ref.read(libraryDatabaseProvider);
      if (!template.builtIn) await db.updateTemplateName(template.id, _name.text);
      await db.replaceTags(template.id, _tags);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudieron guardar los cambios: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<TemplateContent?>(
      future: _load,
      builder: (context, snapshot) {
        if (snapshot.hasData && !_loaded) {
          _template = snapshot.data!.template;
          _name.text = snapshot.data!.template.name ?? templateLabel(l10n, snapshot.data!.template);
          _tags = [for (final tag in snapshot.data!.tags) LabelSpec(id: tag.id, name: tag.name, color: tag.color)];
          _loaded = true;
        }
        final template = _template;
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              leading: const VincereNavigationLeading(),
              leadingWidth: 104,
            ),
            body: Center(child: Text('No se pudo abrir la plantilla: ${snapshot.error}')),
          );
        }
        if (!_loaded || template == null) {
          return Scaffold(
            appBar: AppBar(
              leading: const VincereNavigationLeading(),
              leadingWidth: 104,
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
            title: Text(templateLabel(l10n, template)),
            actions: [
              TextButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando…' : 'Guardar')),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const ValueKey('template-tag-add'),
            onPressed: _addTag,
            icon: const Icon(Icons.add),
            label: const Text('Añadir etiqueta'),
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (!template.builtIn)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      key: const ValueKey('template-name'),
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Nombre de la plantilla', border: OutlineInputBorder()),
                    ),
                  ),
                Expanded(
                  child: _tags.isEmpty
                      ? const Center(child: Text('Esta plantilla no tiene etiquetas todavía. Añade la primera.'))
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.only(bottom: 96, top: 4),
                          itemCount: _tags.length,
                          onReorderItem: (oldIndex, newIndex) => setState(() {
                            _tags.insert(newIndex, _tags.removeAt(oldIndex));
                          }),
                          itemBuilder: (context, i) {
                            final tag = _tags[i];
                            final label = tag.name ?? builtInLabel(l10n, tag.id ?? '') ?? tag.id ?? '';
                            return ListTile(
                              key: ValueKey(tag.id),
                              leading: Icon(Icons.circle, color: Color(tag.color), size: 24),
                              title: Text(label),
                              onTap: () => _editTag(i),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(tooltip: 'Eliminar etiqueta', onPressed: () => setState(() => _tags.removeAt(i)), icon: const Icon(Icons.delete_outline)),
                                  ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_handle))),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CreateTemplateDialog extends StatefulWidget {
  const _CreateTemplateDialog();

  @override
  State<_CreateTemplateDialog> createState() => _CreateTemplateDialogState();
}

class _CreateTemplateDialogState extends State<_CreateTemplateDialog> {
  final _name = TextEditingController();
  String _sport = 'handball';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Nueva plantilla'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _name, autofocus: true, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Nombre'), textCapitalization: TextCapitalization.sentences),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _sport,
                decoration: const InputDecoration(labelText: 'Deporte'),
                items: const [
                  DropdownMenuItem(value: 'handball', child: Text('Balonmano')),
                  DropdownMenuItem(value: 'football', child: Text('Fútbol')),
                  DropdownMenuItem(value: 'basketball', child: Text('Baloncesto')),
                  DropdownMenuItem(value: 'hockey', child: Text('Hockey')),
                  DropdownMenuItem(value: 'generic', child: Text('Genérico / otro')),
                ],
                onChanged: (value) => setState(() => _sport = value ?? 'handball'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            key: const ValueKey('template-create-ok'),
            onPressed: _name.text.trim().isEmpty ? null : () => Navigator.pop(context, (name: _name.text.trim(), sport: _sport)),
            child: const Text('Crear'),
          ),
        ],
      );
}
