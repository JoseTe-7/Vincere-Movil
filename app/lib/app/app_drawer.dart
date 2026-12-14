import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/capabilities.dart';
import '../l10n/app_localizations.dart';
import '../features/club/club_providers.dart';
import '../features/cloud_sync/presentation/sync_status_chip.dart';
import '../features/profile/analyst_profile.dart';
import '../features/profile/profile_photo.dart';
import '../features/teams/active_team_provider.dart';
import '../features/teams/team_catalog.dart';
import 'navigation_leading.dart';
import 'theme.dart';
import 'ui_kit.dart';

// Decoupling contract: this file lives in lib/app and must NOT import feature pages or widgets.
// It may embed the self-contained [SyncStatusChip] and read a minimal set of public read-only
// providers (capabilities, club scope, analyst
// profile/photo, active team, team catalog). Opening a feature page is done by route: the club
// management entry navigates to [kClubRoute], which the host (router.dart) maps to the page.

/// go_router location of the club management page; registered by the host router.
const kClubRoute = '/club';

/// Who is shown in the footer card of [AppNavigationPanel].
class NavPanelIdentity {
  const NavPanelIdentity({required this.name, this.subtitle, this.initials = '', this.photo});
  final String name;
  final String? subtitle;
  final String initials;
  final ImageProvider? photo;
}

/// Navigation list with a footer pinned to the bottom (profile card + active team). Pure UI: it
/// only knows destinations, the current path and callbacks, so it can be reused by the permanent
/// sidebar, the drawer and a future host app. Use [ConnectedNavigationPanel] for the wired version.
class AppNavigationPanel extends StatelessWidget {
  const AppNavigationPanel({
    super.key,
    required this.destinations,
    required this.currentPath,
    required this.onNavigate,
    this.identity,
    this.teamName,
    this.onOpenProfile,
    this.onPickTeam,
    this.onOpenClub,
    required this.clubLabel,
    required this.teamCaption,
    required this.noTeamLabel,
    this.status,
  });

  /// (path, label, icon), as produced by [VincereNavigationLeading.destinationsFor].
  final List<(String, String, IconData)> destinations;
  final String currentPath;
  final ValueChanged<String> onNavigate;
  final NavPanelIdentity? identity;

  /// Null hides the team row.
  final String? teamName;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onPickTeam;

  /// Non-null shows the club management entry below the destinations.
  final VoidCallback? onOpenClub;
  final String clubLabel;
  final String teamCaption;
  final String noTeamLabel;

  /// Shown between the destinations and the footer card (sync state).
  final Widget? status;

  bool _isSelected(String path) =>
      path == '/' ? currentPath == '/' : currentPath == path || currentPath.startsWith('$path/');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      right: false,
      child: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
            children: [
              for (final item in destinations)
                _PanelItem(
                  itemKey: ValueKey('sidebar-${item.$1}'),
                  label: item.$2,
                  icon: item.$3,
                  selected: _isSelected(item.$1),
                  onTap: () => onNavigate(item.$1),
                ),
              if (onOpenClub != null)
                _PanelItem(
                  itemKey: const ValueKey('sidebar-club'),
                  label: clubLabel,
                  icon: Icons.apartment_outlined,
                  selected: false,
                  onTap: onOpenClub!,
                ),
            ],
          ),
        ),
        ?status,
        if (identity != null || teamName != null || onPickTeam != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
            child: Material(
              key: const ValueKey('nav-footer'),
              color: scheme.surfaceContainerHigh,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kGroupRadius),
                side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .6)),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (identity != null) _ProfileRow(identity: identity!, onTap: onOpenProfile),
                if (identity != null && teamName != null) Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor),
                if (teamName != null || onPickTeam != null)
                  _TeamRow(caption: teamCaption, name: teamName ?? noTeamLabel, onTap: onPickTeam),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _PanelItem extends StatelessWidget {
  const _PanelItem({
    required this.itemKey,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final Key itemKey;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: itemKey,
            borderRadius: BorderRadius.circular(kChipRadius),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected ? scheme.secondaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(kChipRadius),
              ),
              child: Row(children: [
                Icon(icon, size: 22, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.identity, required this.onTap});
  final NavPanelIdentity identity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: identity.name,
      value: identity.subtitle,
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('nav-profile'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: scheme.primary.withValues(alpha: .16),
                foregroundImage: identity.photo,
                child: identity.initials.isEmpty
                    ? Icon(Icons.person_outline, size: 22, color: scheme.primary)
                    : Text(identity.initials,
                        style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(identity.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  if (identity.subtitle != null && identity.subtitle!.isNotEmpty)
                    Text(identity.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.outline),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TeamRow extends StatelessWidget {
  const _TeamRow({required this.caption, required this.name, required this.onTap});
  final String caption;
  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: caption,
      value: name,
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('nav-team'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              Icon(Icons.groups_outlined, size: 24, color: scheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(caption, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                ]),
              ),
              Icon(Icons.unfold_more_rounded, color: scheme.outline),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Closes the surface hosting the panel (Scaffold drawer or modal drawer) and navigates with
/// go_router, popping any imperatively pushed routes first.
void navigateFromPanel(BuildContext context, String path) {
  final nav = Navigator.of(context);
  final router = GoRouter.maybeOf(context);
  Scaffold.maybeOf(context)?.closeDrawer();
  nav.popUntil((route) => route.isFirst);
  router?.go(path);
}

/// Opens the club management page (route [kClubRoute]) above the current route, closing the drawer
/// first. No-op without a router.
void openClubFromPanel(BuildContext context) {
  final nav = Navigator.of(context);
  final router = GoRouter.maybeOf(context);
  Scaffold.maybeOf(context)?.closeDrawer();
  nav.popUntil((route) => route.isFirst);
  router?.push(kClubRoute);
}

/// [AppNavigationPanel] wired to the app state: capabilities, analyst profile + photo, club scope
/// and the active team (see [activeTeamIdProvider]). [onNavigate]/[onOpenClub] let the host decide
/// how to close itself and navigate.
class ConnectedNavigationPanel extends ConsumerWidget {
  const ConnectedNavigationPanel({
    super.key,
    required this.currentPath,
    required this.onNavigate,
    required this.onOpenClub,
    this.onOpenProfile,
  });

  final String currentPath;
  final ValueChanged<String> onNavigate;
  final VoidCallback onOpenClub;

  /// Defaults to [onNavigate] with `/profile`.
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = navL10n(context);
    final caps = ref.watch(capabilitiesProvider);
    final profile = ref.watch(analystProfileProvider);
    final photo = ref.watch(profilePhotoProvider);
    final scope = ref.watch(clubScopeProvider);
    final team = ref.watch(activeTeamProvider);
    final hasClub = scope.clubId != null;
    final coach = scope.coachName.trim();
    final name = hasClub && coach.isNotEmpty ? coach : profile.fullName.trim();
    final roleLabel = profile.role?.label;
    final subtitle = hasClub && profile.club.trim().isNotEmpty
        ? (roleLabel == null ? profile.club.trim() : '$roleLabel · ${profile.club.trim()}')
        : roleLabel;
    final teams = ref.watch(teamCatalogProvider).value ?? const <TeamSummary>[];
    return AppNavigationPanel(
      destinations: VincereNavigationLeading.destinationsFor(caps, l10n),
      currentPath: currentPath,
      onNavigate: onNavigate,
      identity: NavPanelIdentity(
        name: name.isEmpty ? profile.shortCode : name,
        subtitle: subtitle,
        initials: name.isEmpty ? '' : profile.copyWith(fullName: name).initials,
        photo: photo == null ? null : _cachedPhoto(photo),
      ),
      teamName: team?.name ?? (teams.isEmpty ? null : teams.first.name),
      onOpenProfile: onOpenProfile ?? () => onNavigate('/profile'),
      onPickTeam: () => _pickTeam(context, ref, l10n, teams, team?.id),
      onOpenClub: hasClub ? onOpenClub : null,
      clubLabel: l10n.navClub,
      teamCaption: l10n.navActiveTeam,
      noTeamLabel: l10n.navNoTeam,
      status: const SyncStatusChip(),
    );
  }

  Future<void> _pickTeam(BuildContext context, WidgetRef ref, AppLocalizations l10n, List<TeamSummary> teams, String? activeId) async {
    final result = await showAppPicker<String>(
      context,
      title: l10n.navActiveTeam,
      items: [for (final t in teams) PickerItem(value: t.id, label: t.name, icon: Icons.groups_outlined)],
      selected: activeId,
      emptyLabel: l10n.navNoTeamsYet,
    );
    final id = result?.value;
    if (id != null && context.mounted) await ref.read(activeTeamIdProvider.notifier).select(id);
  }
}

// Decoded photo bytes -> one MemoryImage per distinct byte buffer (not a new image per build).
Uint8List? _photoBytes;
MemoryImage? _photoImage;
MemoryImage _cachedPhoto(Uint8List bytes) {
  if (!identical(bytes, _photoBytes)) {
    _photoBytes = bytes;
    _photoImage = MemoryImage(bytes);
  }
  return _photoImage!;
}

String _currentPathOf(BuildContext context) =>
    GoRouter.maybeOf(context)?.routeInformationProvider.value.uri.path ?? '/';

double _drawerWidth(BuildContext context) => (MediaQuery.sizeOf(context).width * .86).clamp(240.0, 304.0);

/// Slides the navigation panel in from the left above everything (root navigator, root theme).
/// Used by [VincereNavigationLeading] when the page has no `Scaffold.drawer`.
Future<void> showAppDrawer(BuildContext context, {String? currentPath}) {
  HapticFeedback.selectionClick();
  final path = currentPath ?? _currentPathOf(context);
  return showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: VincerePalette.of(context).scrim,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, _, _) => Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: _drawerWidth(ctx),
        height: double.infinity,
        child: Material(
          color: Theme.of(ctx).colorScheme.surface,
          elevation: 16,
          child: ConnectedNavigationPanel(
            currentPath: path,
            onNavigate: (p) => navigateFromPanel(ctx, p),
            onOpenClub: () => openClubFromPanel(ctx),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, animation, _, child) => SlideTransition(
      position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic),
      ),
      child: child,
    ),
  );
}
