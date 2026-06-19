import 'package:flutter/material.dart';

class NameDialog extends StatefulWidget {
  final String title;
  final String initialValue;

  const NameDialog({super.key, required this.title, required this.initialValue});

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final TextEditingController ctrl;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(widget.title, textAlign: TextAlign.center),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: ctrl,
          maxLength: 30,
          decoration: InputDecoration(
            labelText: 'الاسم الجديد',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            filled: true,
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'الاسم مطلوب';
            if (v.trim().length < 2) return 'الاسم قصير جداً';
            return null;
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton.icon(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.pop(context, ctrl.text.trim());
            }
          },
          icon: const Icon(Icons.check_rounded),
          label: const Text('حفظ'),
        ),
      ],
    );
  }
}
