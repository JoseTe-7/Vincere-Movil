import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// Asks for the words of a text overlay. Returns the typed text (possibly blank: the caller treats a
/// blank new text as "nothing" and a blank edit as "remove") or null when cancelled.
Future<String?> showTelestratorTextDialog(BuildContext context, {String initial = ''}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextDialog(initial: initial),
  );
}

class _TextDialog extends StatefulWidget {
  const _TextDialog({required this.initial});

  final String initial;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final editing = widget.initial.isNotEmpty;
    return AlertDialog(
      key: const ValueKey('draw-text-dialog'),
      title: Text(editing ? l10n.viewerTextDialogEdit : l10n.viewerTextDialogNew),
      content: TextField(
        key: const ValueKey('draw-text-field'),
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: 4,
        maxLength: 140,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.newline,
        decoration: InputDecoration(hintText: l10n.viewerTextFieldHint),
      ),
      actions: [
        TextButton(
          key: const ValueKey('draw-text-cancel'),
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.viewerTextCancel),
        ),
        FilledButton(
          key: const ValueKey('draw-text-accept'),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.viewerTextAccept),
        ),
      ],
    );
  }
}
