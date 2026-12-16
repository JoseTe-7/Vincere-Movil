import 'package:flutter/material.dart';

import '../../../app/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../live_match_controller.dart';

/// Asks, then makes this device the owner of the match in progress [id]. True when it now is.
Future<bool> confirmTakeControl(BuildContext context, LiveMatchNotifier match, String id) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showConfirmDialog(
    context,
    title: l10n.livetagTakeControlTitle,
    message: l10n.livetagTakeControlBody,
    confirmLabel: l10n.livetagTakeControl,
    cancelLabel: l10n.livetagCancel,
    confirmKey: const Key('live-take-control-confirm'),
  );
  if (!ok) return false;
  final taken = await match.takeControl(id);
  if (!taken) messenger.showSnackBar(SnackBar(content: Text(l10n.livetagOneActive)));
  return taken;
}
