import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ScoreDialog extends StatefulWidget {
  final String title;
  final String? homeTeam;
  final String? awayTeam;
  final int initialHome;
  final int initialAway;

  const ScoreDialog({
    super.key,
    required this.title,
    this.homeTeam,
    this.awayTeam,
    this.initialHome = 0,
    this.initialAway = 0,
  });

  @override
  State<ScoreDialog> createState() => _ScoreDialogState();
}

class _ScoreDialogState extends State<ScoreDialog> {
  late final TextEditingController homeCtrl;
  late final TextEditingController awayCtrl;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    homeCtrl = TextEditingController(text: widget.initialHome > 0 ? widget.initialHome.toString() : '');
    awayCtrl = TextEditingController(text: widget.initialAway > 0 ? widget.initialAway.toString() : '');
  }

  @override
  void dispose() {
    homeCtrl.dispose();
    awayCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(widget.title, textAlign: TextAlign.center),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.homeTeam != null || widget.awayTeam != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.homeTeam ?? '',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('ضد', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.primary)),
                    ),
                    Expanded(
                      child: Text(
                        widget.awayTeam ?? '',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: homeCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                    decoration: InputDecoration(
                      labelText: widget.homeTeam ?? 'فريق 1',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      filled: true,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'أدخل أهداف';
                      final n = int.tryParse(v.trim());
                      if (n == null || n < 0) return 'رقم غير صالح';
                      if (n > 20) return 'هدف غير واقعي';
                      return null;
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('-', style: Theme.of(context).textTheme.headlineMedium),
                ),
                Expanded(
                  child: TextFormField(
                    controller: awayCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                    decoration: InputDecoration(
                      labelText: widget.awayTeam ?? 'فريق 2',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      filled: true,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'أدخل أهداف';
                      final n = int.tryParse(v.trim());
                      if (n == null || n < 0) return 'رقم غير صالح';
                      if (n > 20) return 'هدف غير واقعي';
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton.icon(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              final h = int.tryParse(homeCtrl.text.trim()) ?? 0;
              final a = int.tryParse(awayCtrl.text.trim()) ?? 0;
              Navigator.pop(context, [h, a]);
            }
          },
          icon: const Icon(Icons.check_rounded),
          label: const Text('حفظ'),
        ),
      ],
    );
  }
}
