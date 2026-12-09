import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/ui_kit.dart';

import '../../core/app_info.dart';
import '../../core/preferences.dart';
import '../club/presentation/club_profile_section.dart';
import '../../l10n/app_localizations.dart';
import 'analyst_profile.dart';
import 'drive_folder_picker.dart';
import 'drive_provider.dart';
import 'profile_photo.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  AppLocalizations get _l => AppLocalizations.of(context);
  static const _photoKey = 'profile.photoBase64';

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

  Future<void> _load() async {
    final prefs = ref.read(sharedPreferencesProvider);
    GoogleSignInAccount? account;
    try {
      account = await ref.read(googleDriveServiceProvider).restoreAccount();
    } catch (error) {
      if (mounted) _message = _l.l10nFixProfileDriveNotConfigured('$error');
    }
    if (!mounted) return;
    setState(() {
      _account = account;
      _photoBase64 = prefs.getString(_photoKey);
      _loading = false;
    });
  }

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickPhoto() async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75, maxWidth: 512, maxHeight: 512);
      if (image == null) return;
      final encoded = base64Encode(await image.readAsBytes());
      await ref.read(sharedPreferencesProvider).setString(_photoKey, encoded);
      ref.read(profilePhotoProvider.notifier).reload();
      if (mounted) setState(() => _photoBase64 = encoded);
    } catch (error) {
      if (mounted) _snack(_l.l10nFixProfilePhotoFailed('$error'));
    }
  }

  Future<void> _removePhoto() async {
    await ref.read(sharedPreferencesProvider).remove(_photoKey);
    ref.read(profilePhotoProvider.notifier).reload();
    if (mounted) setState(() => _photoBase64 = null);
  }

  Future<void> _connectDrive() async {
    setState(() { _busy = true; _message = null; });
    try {
      final account = await ref.read(googleDriveServiceProvider).connect();
      if (!mounted) return;
      final profile = ref.read(analystProfileProvider);
      if (profile.fullName.isEmpty && (account.displayName ?? '').isNotEmpty) {
        await ref.read(analystProfileProvider.notifier).save(fullName: account.displayName!, club: profile.club, role: profile.role);
      }
      setState(() { _account = account; _message = _l.l10nFixProfileDriveConnectedAs(account.email); });
    } catch (error) {
      if (mounted) setState(() => _message = _l.l10nFixProfileDriveConnectFailed('$error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnectDrive() async {
    setState(() { _busy = true; _message = null; });
    try {
      await ref.read(googleDriveServiceProvider).disconnect();
      if (mounted) setState(() { _account = null; _message = _l.l10nFixProfileDriveDisconnected; });
    } catch (error) {
      if (mounted) setState(() => _message = _l.l10nFixProfileDisconnectFailed('$error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseFolder() async {
    final drive = ref.read(googleDriveServiceProvider);
    try {
      final folder = await showDriveFolderPicker(context, drive, title: _l.l10nFixProfileDefaultFolder);
      if (folder == null) return;
      await ref.read(driveTargetProvider.notifier).set(folder.id, folder.name);
    } catch (error) {
      if (mounted) _snack(_l.l10nFixProfileDriveOpenFailed('$error'));
    }
  }

  Future<void> _editIdentity() async {
    final current = ref.read(analystProfileProvider);
    final name = TextEditingController(text: current.fullName);
    StaffRole? role = current.role;
    final saved = await showAppSheet<bool>(context, builder: (ctx) {
      return StatefulBuilder(builder: (ctx, setSheet) {
        final theme = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(_l.l10nFixProfileIdentityTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: _l.l10nFixProfileFullName, border: OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius)))),
            const SizedBox(height: 16),
            Text(_l.l10nFixProfileStaffRole, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final r in StaffRole.values)
                ChoiceChip(
                  label: Text(r.label),
                  selected: role == r,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setSheet(() => role = r),
                ),
            ]),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_l.libraryDialogSave)),
          ]),
        );
      });
    });
    if (saved == true) {
      await ref.read(analystProfileProvider.notifier).save(fullName: name.text, club: current.club, role: role);
      HapticFeedback.lightImpact();
    }
    name.dispose();
  }

  Future<void> _avatarOptions() => showAppSheet<void>(context, builder: (ctx) {
        return Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            minTileHeight: 56,
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(_l.l10nFixProfileChoosePhoto),
            onTap: () { Navigator.pop(ctx); _pickPhoto(); },
          ),
          if (_photoBase64 != null)
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.delete_outline),
              title: Text(_l.l10nFixProfileUseInitials),
              onTap: () { Navigator.pop(ctx); _removePhoto(); },
            ),
        ]);
      });

  ImageProvider<Object>? get _avatarImage {
    final local = _photoBase64;
    if (local != null && local.isNotEmpty) {
      try { return MemoryImage(base64Decode(local)); } catch (_) { return null; }
    }
    final url = _account?.photoUrl;
    return url == null ? null : NetworkImage(url);
  }

  Future<void> _copyCode(AnalystProfile profile) async {
    await Clipboard.setData(ClipboardData(text: profile.shortCode));
    HapticFeedback.lightImpact();
    if (mounted) _snack(_l.l10nFixProfileCodeCopied(profile.shortCode));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final appBar = AppBar(
      leading: const VincereNavigationLeading(),
      leadingWidth: 104,
      title: Text(_l.l10nFixProfileTitle),
    );
    if (_loading) return Scaffold(appBar: appBar, body: const Center(child: CircularProgressIndicator()));

    final profile = ref.watch(analystProfileProvider);
    final target = ref.watch(driveTargetProvider);
    final summary = ref.watch(activitySummaryProvider);
    final connected = _account != null;
    final avatar = _avatarImage;

    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                // Identity header
                Column(children: [
                  Semantics(
                    button: true,
                    label: _l.l10nFixProfileChangePhoto,
                    child: GestureDetector(
                      onTap: _busy ? null : _avatarOptions,
                      child: CircleAvatar(
                        radius: 48,
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer,
                        backgroundImage: avatar,
                        child: avatar == null
                            ? (profile.initials.isEmpty
                                ? const Icon(Icons.person_outline, size: 44)
                                : Text(profile.initials, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600, color: scheme.onPrimaryContainer)))
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(profile.fullName.isEmpty ? _l.l10nFixProfileNoName : profile.fullName, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    [if (profile.role != null) profile.role!.label, if (profile.club.isNotEmpty) profile.club].join(' · ').isEmpty
                        ? _l.l10nFixProfileCompleteIdentity
                        : [if (profile.role != null) profile.role!.label, if (profile.club.isNotEmpty) profile.club].join(' · '),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ]),

                GroupedSection(
                  header: _l.l10nFixProfileIdentity,
                  footer: _l.l10nFixProfileIdentityFooter,
                  children: [
                    GroupedTile(icon: Icons.person_outline, title: _l.viewerTagName, subtitle: profile.fullName.isEmpty ? _l.l10nFixProfileUndefined : profile.fullName, chevron: true, onTap: _editIdentity),
                    GroupedTile(icon: Icons.badge_outlined, title: _l.l10nFixProfileRole, subtitle: profile.role?.label ?? _l.l10nFixProfileUndefined, chevron: true, onTap: _editIdentity),
                    GroupedTile(
                      icon: Icons.fingerprint,
                      title: _l.l10nFixProfileAnalystId,
                      subtitle: profile.shortCode,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          tooltip: _l.l10nFixCameraCopyCode,
                          icon: const Icon(Icons.copy_rounded),
                          onPressed: () => _copyCode(profile),
                        ),
                        IconButton(
                          tooltip: _l.l10nFixProfileShareCode,
                          icon: const Icon(Icons.ios_share_rounded),
                          onPressed: () => _copyCode(profile),
                        ),
                      ]),
                    ),
                  ],
                ),

                const ClubProfileSection(),

                // Activity
                SectionHeader.editorial(_l.l10nFixProfileActivity),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(kControlRadius),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
                    child: summary.when(
                      loading: () => const SizedBox(height: 56, child: Center(child: CircularProgressIndicator())),
                      error: (_, _) => Center(child: Text(_l.l10nFixProfileActivityFailed, style: theme.textTheme.bodySmall)),
                      data: (a) => Row(children: [
                        _Metric(value: a.sessions, label: _l.l10nFixProfileSessions),
                        _Metric(value: a.clips, label: _l.l10nFixProfileClips),
                        _Metric(value: a.playlists, label: _l.l10nFixProfilePlaylists),
                      ]),
                    ),
                  ),
                ),

                // Account & Drive
                GroupedSection(
                  header: _l.l10nFixProfileAccountSync,
                  footer: _l.l10nFixProfileDriveFooter,
                  children: [
                    GroupedTile(
                      icon: connected ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                      title: connected ? _l.l10nFixProfileDriveConnected : 'Google Drive',
                      subtitle: connected ? _account!.email : _l.l10nFixProfileConnectToSync,
                      trailing: connected ? Icon(Icons.check_circle, color: scheme.primary) : null,
                    ),
                    if (connected) ...[
                      GroupedTile(
                        icon: Icons.verified_user_outlined,
                        title: _l.l10nFixProfilePermissions,
                        subtitle: _l.l10nFixProfileDriveGranted,
                      ),
                      GroupedTile(
                        icon: Icons.folder_outlined,
                        title: _l.l10nFixProfileTargetFolder,
                        subtitle: target.label,
                        chevron: true,
                        onTap: _busy ? null : _chooseFolder,
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: connected
                          ? OutlinedButton.icon(onPressed: _busy ? null : _disconnectDrive, icon: const Icon(Icons.link_off), label: Text(_l.l10nFixProfileDisconnect))
                          : FilledButton.icon(onPressed: _busy ? null : _connectDrive, icon: const Icon(Icons.login), label: Text(_l.l10nFixProfileConnectGoogle)),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                  ],
                ),
                if (_message != null) Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: SelectableText(_message!, style: theme.textTheme.bodySmall)),
                if (defaultTargetPlatform == TargetPlatform.android) ...[
                  const SizedBox(height: 16),
                  _DriveDiagnostics(serverClientIdConfigured: ref.read(googleDriveServiceProvider).isConfigured),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(children: [
        Text('$value', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ]),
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
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(kControlRadius),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        key: const ValueKey('drive-diagnostics'),
        leading: const Icon(Icons.fact_check_outlined),
        title: Text(AppLocalizations.of(context).l10nFixProfileDiagTitle),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<AppIdentity?>(
            future: AppIdentity.load(),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const LinearProgressIndicator();
              final identity = snapshot.data;
              final report = identity?.report(serverClientIdConfigured: serverClientIdConfigured) ??
                  AppLocalizations.of(context).l10nFixProfileDiagUnavailable(serverClientIdConfigured ? AppLocalizations.of(context).l10nFixYes : 'NO');
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SelectableText(report, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context).l10nFixProfileDiagHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: report));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).l10nFixProfileDiagCopied)));
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: Text(AppLocalizations.of(context).l10nFixProfileDiagCopy),
                ),
              ]);
            },
          ),
        ],
      ),
    );
  }
}
