import 'package:flutter/material.dart';

/// Shows a text-entry dialog whose controller is owned by the dialog widget.
///
/// Keeping the controller's lifetime inside the route prevents it from being disposed as soon
/// as [showDialog] returns, while the dialog's reverse transition may still be rebuilding its
/// TextField/AnimatedDefaultTextStyle subtree.
Future<String?> showTextInputDialog({
  required BuildContext context,
  required String title,
  required String label,
  required String initialValue,
  String? suffixText,
  String cancelLabel = 'Cancelar',
  String confirmLabel = 'Continuar',
  TextCapitalization textCapitalization = TextCapitalization.none,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextInputDialog(
      title: title,
      label: label,
      initialValue: initialValue,
      suffixText: suffixText,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      textCapitalization: textCapitalization,
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.cancelLabel,
    required this.confirmLabel,
    this.suffixText,
    required this.textCapitalization,
  });

  final String title;
  final String label;
  final String initialValue;
  final String? suffixText;
  final String cancelLabel;
  final String confirmLabel;
  final TextCapitalization textCapitalization;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop(_controller.text.trim());
  }

  void _cancel() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }


  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _controller,
          autofocus: true,
          textCapitalization: widget.textCapitalization,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: widget.label, suffixText: widget.suffixText),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(
            onPressed: _cancel,
            child: Text(widget.cancelLabel),
          ),
          FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
        ],
      );
}
