import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';

class UsernameScreen extends StatefulWidget {
  const UsernameScreen({super.key});

  @override
  State<UsernameScreen> createState() => _UsernameScreenState();
}

class _UsernameScreenState extends State<UsernameScreen> {
  final _ctrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('⚽', style: TextStyle(fontSize: 72)),
                const SizedBox(height: 16),
                Text('محاكي كأس العالم 2026', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('ادخل اسمك للمشاركة في التوقعات', style: TextStyle(color: cs.onSurface.withOpacity(0.6))),
                const SizedBox(height: 40),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _ctrl,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge,
                            decoration: InputDecoration(
                              hintText: 'اسم المستخدم',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                              filled: true,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return 'أدخل اسمك';
                              if (v.trim().length < 2) return 'الاسم قصير جداً';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () async {
                                if (_formKey.currentState?.validate() ?? false) {
                                  final auth = context.read<AuthService>();
                                  await auth.setUsername(_ctrl.text);
                                }
                              },
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: const Text('ابدأ التوقعات', style: TextStyle(fontSize: 16)),
                              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
