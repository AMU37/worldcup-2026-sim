import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tournament_service.dart';
import '../services/theme_service.dart';
import '../services/auth_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final themeService = context.watch<ThemeService>();
    final auth = context.watch<AuthService>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              value: themeService.isDark,
              onChanged: (_) => themeService.toggleTheme(),
              title: const Text('الوضع الليلي'),
              subtitle: Text(themeService.isDark ? 'مفعّل' : 'معطّل'),
              secondary: Icon(
                themeService.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                color: cs.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.storage_rounded, color: cs.primary),
              title: const Text('إحصائيات البطولة'),
              subtitle: Text(
                '${service.totalPlayedMatches} مباراة من أصل ${service.totalMatches} تم لعبها',
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (auth.username != null)
            Card(
              child: ListTile(
                leading: Icon(Icons.person_rounded, color: cs.primary),
                title: Text('الحساب', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('المستخدم: ${auth.username}'),
              ),
            ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline_rounded, color: cs.primary),
              title: const Text('معلومة'),
              subtitle: const Text('بياناتك محفوظة محلياً على جهازك. لا يمكن حذف حسابك.'),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'محاكي كأس العالم 2026\nالإصدار 1.0.0',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: cs.onSurface.withOpacity(0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
