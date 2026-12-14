import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import 'analyst_profile.dart';
import 'cloud_auth.dart';
import 'drive_folder_picker.dart';
import 'drive_provider.dart';
import 'google_cloud_auth.dart';
import 'google_sign_in_button.dart';

/// The web signs in with Google's own button; native uses ours.
final usesGoogleButtonProvider = Provider<bool>((ref) => kIsWeb);

String cloudErrorText(AppLocalizations l, Object error) {
  if (error is! CloudAuthException) return l.cloudErrFailed('$error');
  return switch (error.code) {
    CloudAuthError.canceled => l.cloudErrCanceled,
    CloudAuthError.popupBlocked => l.cloudErrPopupBlocked,
    CloudAuthError.accessDenied => l.cloudErrAccessDenied,
    CloudAuthError.accountMismatch => l.cloudErrAccountMismatch(error.email ?? ''),
    CloudAuthError.unavailable => l.cloudErrUnavailable,
    CloudAuthError.notConfigured => l.cloudErrNotConfigured,
    _ => l.cloudErrFailed(error.message),
  };
}

/// Google account and Drive permission on the Profile page: sign in, allow Drive, state, sign out.
class CloudAccountSection extends ConsumerStatefulWidget {
  const CloudAccountSection({super.key});

  @override
  ConsumerState<CloudAccountSection> createState() => _CloudAccountSectionState();
}

class _CloudAccountSectionState extends ConsumerState<CloudAccountSection> {
  bool _loading = true;
  bool _ready = false;
  bool _busy = false;
  String? _message;

  AppLocalizations get _l => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = ref.read(cloudAuthProvider);
    Object? failure;
    try {
      if (auth is GoogleCloudAuth) {
        await auth.ensureReady();
        await auth.restore();
        await auth.probe();
      }
    } catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _ready = failure == null;
      if (failure != null) _message = cloudErrorText(_l, failure);
    });
  }

  /// Runs [action] straight from the tap: the web blocks Google's popup otherwise.
  Future<void> _run(Future<void> Function() action, {String? done}) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
      HapticFeedback.lightImpact();
      if (mounted) setState(() => _message = done);
    } catch (error) {
      if (mounted) setState(() => _message = cloudErrorText(_l, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseFolder() async {
    try {
      final folder = await showDriveFolderPicker(context, ref.read(googleDriveServiceProvider), title: _l.l10nFixProfileDefaultFolder);
      if (folder == null) return;
      await ref.read(driveTargetProvider.notifier).set(folder.id, folder.name);
    } catch (error) {
      if (mounted) setState(() => _message = _l.l10nFixProfileDriveOpenFailed('$error'));
    }
  }

  Widget _padded(Widget child) => Padding(padding: const EdgeInsets.all(16), child: child);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = ref.watch(cloudAuthProvider);
    final state = ref.watch(cloudAuthStateProvider).value ?? auth.state;
    final account = state.account;
    final webButton = ref.watch(usesGoogleButtonProvider);
    final granted = state.granted;

    final List<Widget> rows;
    if (state.status == CloudAuthStatus.unavailable) {
      rows = [GroupedTile(icon: Icons.cloud_off_outlined, title: 'Google Drive', subtitle: _l.cloudAccountNotConfigured)];
    } else if (account == null) {
      rows = [
        GroupedTile(icon: Icons.cloud_off_outlined, title: 'Google Drive', subtitle: _l.l10nFixProfileConnectToSync),
        if (!_loading && (!webButton || _ready))
          _padded(webButton
              ? googleSignInButton()
              : FilledButton.icon(
                  key: const ValueKey('cloud-sign-in'),
                  onPressed: _busy ? null : () => _run(auth.signIn),
                  icon: const Icon(Icons.login),
                  label: Text(_l.l10nFixProfileConnectGoogle),
                )),
      ];
    } else {
      final ready = state.status == CloudAuthStatus.ready;
      final neverAllowed = !ready && granted.isEmpty;
      final full = granted.contains(DriveAccess.fullDrive);
      rows = [
        GroupedTile(icon: Icons.account_circle_outlined, title: account.displayName ?? account.email, subtitle: account.email),
        GroupedTile(
          key: const ValueKey('cloud-drive-status'),
          icon: ready ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
          title: ready
              ? _l.l10nFixProfileDriveConnected
              : neverAllowed
                  ? _l.cloudAccountNeedsPermission
                  : _l.cloudAccountPaused,
          subtitle: ready
              ? (full ? _l.cloudAccountDriveFull : _l.cloudAccountDriveAppFiles)
              : neverAllowed
                  ? _l.cloudAccountNeedsPermissionDetail
                  : _l.cloudAccountPausedDetail,
          trailing: ready ? Icon(Icons.check_circle, color: theme.colorScheme.primary) : null,
        ),
        // The target folder is only used by exports, which the web does not have yet.
        if (!webButton)
          GroupedTile(
            icon: Icons.folder_outlined,
            title: _l.l10nFixProfileTargetFolder,
            subtitle: ref.watch(driveTargetProvider).label,
            chevron: true,
            onTap: _busy ? null : _chooseFolder,
          ),
        _padded(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!ready) ...[
            FilledButton.icon(
              key: const ValueKey('cloud-authorize'),
              onPressed: _busy ? null : () => _run(() => auth.authorize(DriveAccess.appFiles)),
              icon: Icon(neverAllowed ? Icons.add_to_drive_outlined : Icons.sync),
              label: Text(neverAllowed ? _l.cloudAuthAllowDrive : _l.cloudAuthResume),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            key: const ValueKey('cloud-sign-out'),
            onPressed: _busy ? null : () => _run(auth.signOut, done: _l.cloudAuthSignedOutDone),
            icon: const Icon(Icons.logout),
            label: Text(_l.cloudAuthSignOut),
          ),
        ])),
      ];
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: GroupedSection(
          header: _l.l10nFixProfileAccountSync,
          footer: _l.l10nFixProfileDriveFooter,
          children: [...rows, if (_busy || _loading) const LinearProgressIndicator()],
        ),
      ),
      if (_message != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: SelectableText(_message!, style: theme.textTheme.bodySmall),
        ),
    ]);
  }
}
