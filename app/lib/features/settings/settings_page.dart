import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../l10n/app_localizations.dart';
import '../library/library_providers.dart';
import '../library/presentation/templates_page.dart';
import '../remote/remote_access_ui.dart';
import '../viewer/tags/tags.dart';
import 'appearance_picker.dart';
import 'background_tile.dart';
import 'export_settings_section.dart';
import 'permissions_panel.dart';
import 'save_presets_controls.dart';
import 'settings_panel.dart';
import 'settings_providers.dart';

/// The areas of the settings hub.
enum SettingsSection {
  appearance(Icons.palette_outlined, 'Apariencia', 'Apariencia y tema'),
  export(Icons.ios_share_rounded, 'Exportación', 'Exportación y marca'),
  recording(Icons.sensors_rounded, 'Grabación', 'Grabación y red'),
  permissions(Icons.verified_user_outlined, 'Permisos', 'Permisos del sistema'),
  teams(Icons.groups_2_outlined, 'Equipos', 'Equipos y plantillas');

  const SettingsSection(this.icon, this.shortLabel, this.title);

  final IconData icon;
  final String shortLabel;
  final String title;
}

/// Settings hub. Instead of one long list, a module picker (side rail on wide screens, pill tabs on
/// phones) opens one focused section at a time, and a floating bar confirms that every change is
/// already applied and offers the section's main action.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  /// Language names are shown in their own language, whatever the current one is.
  static const _languageNames = {'es': 'Español', 'en': 'English'};
  static const _wideBreakpoint = 840.0;

  SettingsSection _section = SettingsSection.appearance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;
    final showStorage = ref.watch(libraryEnabledProvider);
    // The permission manager talks to the OS, which a browser tab has no equivalent of.
    final sections = [
      for (final section in SettingsSection.values)
        if (!(kIsWeb && section == SettingsSection.permissions)) section,
    ];

    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: KeyedSubtree(
        key: ValueKey(_section),
        child: _SectionBody(section: _section, languageNames: _languageNames),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(l10n.settingsTitle),
      ),
      body: SafeArea(
        child: Stack(children: [
          Positioned.fill(
            child: wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 252,
                      child: _SectionRail(sections: sections, selected: _section, onSelected: _select),
                    ),
                    Expanded(child: Align(alignment: Alignment.topCenter, child: _constrained(content))),
                  ])
                : Column(children: [
                    _SectionTabs(sections: sections, selected: _section, onSelected: _select),
                    Expanded(child: content),
                  ]),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: _FloatingBar(section: _section, showStorage: showStorage),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _constrained(Widget child) => ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: child);

  void _select(SettingsSection section) => setState(() => _section = section);
}

class _SectionRail extends StatelessWidget {
  const _SectionRail({required this.sections, required this.selected, required this.onSelected});

  final List<SettingsSection> sections;
  final SettingsSection selected;
  final ValueChanged<SettingsSection> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.fromLTRB(12, 8, 8, 100), children: [
      for (final section in sections)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            key: ValueKey('settings-section-${section.name}'),
            color: section == selected ? scheme.secondaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onSelected(section),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(children: [
                  Icon(section.icon, color: section == selected ? scheme.primary : scheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      section.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: section == selected ? FontWeight.w800 : FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({required this.sections, required this.selected, required this.onSelected});

  final List<SettingsSection> sections;
  final SettingsSection selected;
  final ValueChanged<SettingsSection> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final section = sections[index];
          final isSelected = section == selected;
          return Material(
            key: ValueKey('settings-section-${section.name}'),
            color: isSelected ? scheme.primary : scheme.surfaceContainerHigh,
            shape: StadiumBorder(side: BorderSide(color: isSelected ? scheme.primary : scheme.outlineVariant)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onSelected(section),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(section.icon, size: 20, color: isSelected ? scheme.onPrimary : scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text(
                    section.shortLabel,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isSelected ? scheme.onPrimary : scheme.onSurface,
                        ),
                  ),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Status pill shared by every section: confirms the instant save and offers the main action.
class _FloatingBar extends ConsumerWidget {
  const _FloatingBar({required this.section, required this.showStorage});

  final SettingsSection section;
  final bool showStorage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final VoidCallback? action;
    final String? actionLabel;
    switch (section) {
      case SettingsSection.teams:
        actionLabel = 'Abrir equipos';
        action = () => context.push('/teams');
      default:
        actionLabel = null;
        action = null;
    }
    return Material(
      key: const ValueKey('settings-savebar'),
      color: scheme.surfaceContainerHigh,
      elevation: 6,
      shadowColor: Colors.black54,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
        child: Row(children: [
          Icon(Icons.cloud_done_outlined, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Todo guardado', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
              Text('Los cambios se aplican al instante', style: theme.textTheme.bodySmall),
            ]),
          ),
          if (action != null && actionLabel != null)
            FilledButton.tonal(
              key: const ValueKey('settings-bar-action'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: action,
              child: Text(actionLabel),
            ),
        ]),
      ),
    );
  }
}

class _SectionBody extends ConsumerWidget {
  const _SectionBody({required this.section, required this.languageNames});

  final SettingsSection section;
  final Map<String, String> languageNames;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final showStorage = ref.watch(libraryEnabledProvider);
    final children = switch (section) {
      SettingsSection.appearance => _appearance(context, ref, l10n),
      SettingsSection.export => _export(context, ref, l10n, showStorage),
      SettingsSection.recording => _recording(l10n, showStorage),
      SettingsSection.permissions => const <Widget>[PermissionsPanel()],
      SettingsSection.teams => _teams(context, showStorage),
    };
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 110), children: children);
  }

  List<Widget> _appearance(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final locale = ref.watch(localeProvider);
    final libraryGrid = ref.watch(libraryGridViewProvider);
    final libraryClipSort = ref.watch(libraryClipSortProvider);
    return [
      SettingsPanel(
        icon: Icons.palette_outlined,
        title: l10n.settingsTheme,
        child: const AppearancePicker(),
      ),
      SettingsPanel(
        icon: Icons.translate_rounded,
        title: l10n.settingsLanguage,
        child: SegmentedButton<String>(
          key: const ValueKey('settings-language'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: '', label: Text(l10n.settingsSystem)),
            for (final MapEntry(:key, :value) in languageNames.entries) ButtonSegment(value: key, label: Text(value)),
          ],
          selected: {locale?.languageCode ?? ''},
          onSelectionChanged: (s) => ref.read(localeProvider.notifier).set(s.single.isEmpty ? null : Locale(s.single)),
        ),
      ),
      SettingsPanel(
        icon: Icons.video_library_outlined,
        title: l10n.settingsDisplaySection,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Vista predeterminada de la biblioteca', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            key: const ValueKey('settings-library-view'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, icon: Icon(Icons.grid_view_rounded), label: Text('Cuadrícula')),
              ButtonSegment(value: false, icon: Icon(Icons.view_list_rounded), label: Text('Lista')),
            ],
            selected: {libraryGrid},
            onSelectionChanged: (selection) => ref.read(libraryGridViewProvider.notifier).set(selection.single),
          ),
          const SizedBox(height: 16),
          Text('Orden predeterminado de los clips', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          DropdownButtonFormField<LibraryClipSortOrder>(
            key: const ValueKey('settings-library-sort'),
            initialValue: libraryClipSort,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              DropdownMenuItem(value: LibraryClipSortOrder.newest, child: Text(l10n.librarySortNewest)),
              DropdownMenuItem(value: LibraryClipSortOrder.oldest, child: Text(l10n.librarySortOldest)),
              DropdownMenuItem(value: LibraryClipSortOrder.title, child: Text(l10n.librarySortTitle)),
            ],
            onChanged: (value) {
              if (value != null) ref.read(libraryClipSortProvider.notifier).set(value);
            },
          ),
        ]),
      ),
    ];
  }

  List<Widget> _export(BuildContext context, WidgetRef ref, AppLocalizations l10n, bool showStorage) {
    final libraryLabels = showStorage
        ? ref.watch(libraryLabelsProvider).value?.values.toList() ?? const <ViewerTag>[]
        : const <ViewerTag>[];
    return [
      SettingsPanel(
        icon: Icons.bookmark_add_outlined,
        title: l10n.settingsSaveSection,
        subtitle: 'Cuánto vídeo guarda cada botón de la consola de etiquetado.',
        child: const SavePresetsControls(),
      ),
      // All export defaults live here, on the same screen: no second menu to open.
      ExportSettingsSection(availableTags: libraryLabels),
    ];
  }

  List<Widget> _recording(AppLocalizations l10n, bool showStorage) => [
        const SettingsPanel(icon: Icons.router_outlined, title: 'Conexión remota', child: RelaySettingsTile()),
        if (showStorage) ...[
          const SettingsPanel(icon: Icons.layers_outlined, title: 'Segundo plano', child: BackgroundPersistenceTile()),
          SettingsPanel(icon: Icons.sd_storage_outlined, title: l10n.settingsStorageSection, child: const _StorageTile()),
        ],
      ];

  List<Widget> _teams(BuildContext context, bool showStorage) => [
        SettingsPanel(
          icon: Icons.groups_2_outlined,
          title: 'Equipos y jugadores',
          subtitle: 'Plantillas de jugadores, escudos y colores que se usan en las intros y en las recopilaciones.',
          child: OutlinedButton.icon(
            key: const ValueKey('settings-open-teams'),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Gestionar equipos'),
            onPressed: () => context.push('/teams'),
          ),
        ),
        if (showStorage)
          SettingsPanel(
            icon: Icons.label_outline_rounded,
            title: 'Plantillas de etiquetas',
            subtitle: 'Carpetas de etiquetas que se asignan a cada sesión de la biblioteca.',
            child: OutlinedButton.icon(
              key: const ValueKey('settings-open-templates'),
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Gestionar plantillas'),
              onPressed: () => Navigator.of(context).push(TemplatesPage.route()),
            ),
          ),
      ];
}

class _StorageTile extends ConsumerWidget {
  const _StorageTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final usage = ref.watch(storageUsageProvider);
    final localeName = Localizations.localeOf(context).toLanguageTag();
    return ListTile(
      key: const ValueKey('settings-storage'),
      leading: const Icon(Icons.sd_storage_outlined),
      title: Text(l10n.settingsStorageClips),
      subtitle: Text(switch (usage) {
        AsyncData(value: final u?) => l10n.settingsStorageUsage(formatBytes(u.bytes, localeName), u.clips),
        AsyncError() || AsyncData() => l10n.settingsStorageUnavailable,
        _ => '…',
      }),
    );
  }
}

/// `850 KB`, `12.3 MB`, `1.4 GB` with the locale's decimal separator.
String formatBytes(int bytes, String locale) {
  const units = ['B', 'KB', 'MB', 'GB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  final number = NumberFormat.decimalPattern(locale)..maximumFractionDigits = unit < 2 ? 0 : 1;
  return '${number.format(value)} ${units[unit]}';
}
