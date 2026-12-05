import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Reusable rename dialog that owns and safely disposes its [TextEditingController]
/// after the closing route animation finishes.
class RenameValueDialog extends StatefulWidget {
  const RenameValueDialog({
    super.key,
    required this.title,
    required this.labelText,
    required this.initialValue,
    this.hintText,
  });

  final String title;
  final String labelText;
  final String initialValue;
  final String? hintText;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String labelText,
    required String initialValue,
    String? hintText,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => RenameValueDialog(
        title: title,
        labelText: labelText,
        initialValue: initialValue,
        hintText: hintText,
      ),
    );
  }

  @override
  State<RenameValueDialog> createState() => _RenameValueDialogState();
}

class _RenameValueDialogState extends State<RenameValueDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cardBackground,
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
