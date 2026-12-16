import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/theme.dart';
import '../../core/gallery_permissions.dart';
import '../../l10n/app_localizations.dart';
import 'settings_panel.dart';

/// What the app knows about one permission right now.
enum AppPermissionState {
  granted(Icons.check_circle_rounded),
  limited(Icons.adjust_rounded),
  denied(Icons.cancel_rounded),
  permanent(Icons.block_rounded),
  notNeeded(Icons.verified_outlined),
  unknown(Icons.help_outline_rounded);

  const AppPermissionState(this.icon);

  final IconData icon;

  String label(AppLocalizations l) => switch (this) {
        granted => l.l10nFixPermGranted,
        limited => l.l10nFixPermLimited,
        denied => l.l10nFixPermDenied,
        permanent => l.l10nFixPermPermanent,
        notNeeded => l.l10nFixPermNotNeeded,
        unknown => l.l10nFixPermUnknown,
      };

  /// Tapping it can still show the system dialog.
  bool get canAsk => this == denied || this == unknown;

  /// Only the system settings can change it now.
  bool get needsSettings => this == permanent;

  static AppPermissionState of(PermissionStatus status) => switch (status) {
        PermissionStatus.granted || PermissionStatus.provisional => granted,
        PermissionStatus.limited => limited,
        PermissionStatus.denied => denied,
        PermissionStatus.permanentlyDenied || PermissionStatus.restricted => permanent,
      };
}

/// One row of the permissions card.
class _Entry {
  const _Entry({
    required this.id,
    required this.icon,
    required this.title,
    required this.why,
    required this.settingsPath,
    required this.read,
    required this.request,
  });

  final String id;
  final IconData icon;
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) why;

  /// Where the permission lives inside the system settings, for the guide.
  final String Function(AppLocalizations) settingsPath;
  final Future<AppPermissionState> Function() read;
  final Future<AppPermissionState> Function() request;
}

Future<AppPermissionState> _readPermission(Permission? permission) async {
  if (permission == null) return AppPermissionState.notNeeded;
  try {
    return AppPermissionState.of(await permission.status);
  } catch (_) {
    return AppPermissionState.unknown;
  }
}

Future<AppPermissionState> _requestPermission(Permission? permission) async {
  if (permission == null) return AppPermissionState.notNeeded;
  try {
    return AppPermissionState.of(await permission.request());
  } catch (_) {
    return AppPermissionState.unknown;
  }
}

List<_Entry> _entries() {
  final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  return [
    _Entry(
      id: 'camera',
      icon: Icons.photo_camera_outlined,
      title: (l) => l.l10nFixPermCameraTitle,
      why: (l) => l.l10nFixPermCameraWhy,
      settingsPath: (l) => l.l10nFixPermCameraPath,
      read: () => _readPermission(Permission.camera),
      request: () => _requestPermission(Permission.camera),
    ),
    _Entry(
      id: 'microphone',
      icon: Icons.mic_none_rounded,
      title: (l) => l.l10nFixPermMicTitle,
      why: (l) => l.l10nFixPermMicWhy,
      settingsPath: (l) => l.l10nFixPermMicPath,
      read: () => _readPermission(Permission.microphone),
      request: () => _requestPermission(Permission.microphone),
    ),
    _Entry(
      id: 'gallery',
      icon: Icons.photo_library_outlined,
      title: (l) => l.l10nFixPermGalleryTitle,
      why: (l) => l.l10nFixPermGalleryWhy,
      settingsPath: (l) => ios ? l.l10nFixPermGalleryPathIos : l.l10nFixPermGalleryPath,
      read: () async => _readPermission(await galleryPermissionToInspect()),
      request: () async {
        await requestGalleryPermissions(forVideo: true);
        return _readPermission(await galleryPermissionToInspect());
      },
    ),
    // iOS does not use notifications: the lock-screen link runs on a background audio session.
    if (!ios)
      _Entry(
        id: 'notifications',
        icon: Icons.notifications_none_rounded,
        title: (l) => l.l10nFixPermNotifTitle,
        why: (l) => l.l10nFixPermNotifWhy,
        settingsPath: (l) => l.l10nFixPermNotifPath,
        read: () => _readPermission(Permission.notification),
        request: () => _requestPermission(Permission.notification),
      ),
    _Entry(
      id: 'local-network',
      icon: Icons.wifi_tethering_rounded,
      title: (l) => l.l10nFixPermLanTitle,
      why: (l) => l.l10nFixPermLanWhy,
      settingsPath: (l) => l.l10nFixPermLanPath,
      // Android needs no runtime permission for this (only INTERNET, declared in the manifest). iOS
      // asks on first use and exposes no way to read the answer, so it is left to the system.
      read: () async => ios ? AppPermissionState.unknown : AppPermissionState.notNeeded,
      request: () async => ios ? AppPermissionState.unknown : AppPermissionState.notNeeded,
    ),
  ];
}

/// System permissions at a glance: state of each critical permission, a tap to ask again when the
/// system still allows it, and a short visual guide to the app settings when it does not.
class PermissionsPanel extends StatefulWidget {
  const PermissionsPanel({super.key});

  @override
  State<PermissionsPanel> createState() => _PermissionsPanelState();
}

class _PermissionsPanelState extends State<PermissionsPanel> with WidgetsBindingObserver {
  late final List<_Entry> _items = _entries();
  final Map<String, AppPermissionState> _states = {};
  bool _asking = false;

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
    // Back from the system settings: show what the coach just changed.
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    for (final item in _items) {
      final state = await item.read();
      if (!mounted) return;
      setState(() => _states[item.id] = state);
    }
  }

  Future<void> _onTap(_Entry item) async {
    if (_asking) return;
    final current = _states[item.id] ?? AppPermissionState.unknown;
    if (current.canAsk) {
      setState(() => _asking = true);
      final next = await item.request();
      if (!mounted) return;
      setState(() {
        _asking = false;
        _states[item.id] = next;
      });
      // The system refused to show its dialog again, or the coach said "don't ask again".
      if (next.needsSettings) await _showGuide(item);
      return;
    }
    if (current == AppPermissionState.notNeeded) {
      await _showInfo(item);
      return;
    }
    // Granted, partial or permanently denied: the only place to change it is the system settings.
    await _showGuide(item);
  }

  Future<void> _showInfo(_Entry item) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(item.title(AppLocalizations.of(context)), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(item.why(AppLocalizations.of(context))),
            const SizedBox(height: 8),
            Text(AppLocalizations.of(context).l10nFixPermNoExtraNeeded),
          ]),
        ),
      );

  Future<void> _showGuide(_Entry item) async {
    final open = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _GuideSheet(item: item, state: _states[item.id] ?? AppPermissionState.unknown),
    );
    if (open == true) unawaited(openAppSettings());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final granted = _items.where((i) => _states[i.id] == AppPermissionState.granted || _states[i.id] == AppPermissionState.notNeeded).length;
    return SettingsPanel(
      key: const ValueKey('settings-permissions'),
      icon: Icons.verified_user_outlined,
      title: l10n.l10nFixPermPanelTitle,
      subtitle: l10n.l10nFixPermPanelSubtitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Summary(done: granted, total: _items.length, ready: _states.length == _items.length),
        const SizedBox(height: 8),
        for (final item in _items)
          _PermissionTile(
            key: ValueKey('permission-${item.id}'),
            item: item,
            state: _states[item.id],
            onTap: () => _onTap(item),
          ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            key: const ValueKey('permissions-open-settings'),
            onPressed: () => unawaited(openAppSettings()),
            icon: const Icon(Icons.settings_outlined),
            label: Text(l10n.l10nFixPermOpenAppSettings),
          ),
        ),
      ]),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.done, required this.total, required this.ready});

  final int done;
  final int total;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final all = ready && done == total;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: (all ? scheme.primary : scheme.tertiary).withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Icon(all ? Icons.shield_outlined : Icons.info_outline_rounded, color: all ? scheme.primary : scheme.tertiary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              !ready
                  ? l10n.l10nFixPermChecking
                  : all
                      ? l10n.l10nFixPermAllReady
                      : l10n.l10nFixPermSomeReady(done, total),
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({super.key, required this.item, required this.state, required this.onTap});

  final _Entry item;
  final AppPermissionState? state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final s = state ?? AppPermissionState.unknown;
    final color = switch (s) {
      AppPermissionState.granted || AppPermissionState.notNeeded => VincerePalette.of(context).success,
      AppPermissionState.limited => VincerePalette.of(context).warn,
      AppPermissionState.denied => scheme.error,
      AppPermissionState.permanent => scheme.error,
      AppPermissionState.unknown => scheme.onSurfaceVariant,
    };
    final action = switch (s) {
      AppPermissionState.denied || AppPermissionState.unknown => l10n.l10nFixPermAsk,
      AppPermissionState.permanent => l10n.l10nFixPermSettings,
      AppPermissionState.limited => l10n.l10nFixPermSettings,
      _ => null,
    };
    return Semantics(
      button: true,
      label: '${item.title(l10n)}: ${s.label(l10n)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(children: [
            DecoratedBox(
              decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
              child: Padding(padding: const EdgeInsets.all(10), child: Icon(item.icon, color: scheme.onSurface)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title(l10n), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                Text(item.why(l10n), style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withValues(alpha: .6)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(s.icon, size: 15, color: color),
                    const SizedBox(width: 4),
                    Text(s.label(l10n), style: theme.textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ),
              if (action != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(action, style: theme.textTheme.labelSmall?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800)),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Three illustrated steps to turn a permission back on from the system settings.
class _GuideSheet extends StatelessWidget {
  const _GuideSheet({required this.item, required this.state});

  final _Entry item;
  final AppPermissionState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final blocked = state.needsSettings;
    final steps = <(IconData, String)>[
      (Icons.settings_outlined, l10n.l10nFixPermStep1),
      (Icons.list_alt_rounded, l10n.l10nFixPermStep2(item.settingsPath(l10n))),
      (Icons.toggle_on_rounded, blocked ? l10n.l10nFixPermStep3Blocked : l10n.l10nFixPermStep3Free),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(item.icon, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(item.title(l10n), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 6),
          Text(
            blocked
                ? l10n.l10nFixPermBlockedBody
                : l10n.l10nFixPermCurrentState(state.label(l10n).toLowerCase()),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: scheme.primary,
                  child: Text('${i + 1}', style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 12),
                Icon(steps[i].$1, color: scheme.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(child: Text(steps[i].$2)),
              ]),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const ValueKey('permission-guide-open'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.open_in_new_rounded),
            label: Text(l10n.l10nFixPermOpenSettings),
          ),
        ]),
      ),
    );
  }
}
