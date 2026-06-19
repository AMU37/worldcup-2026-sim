import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tournament_service.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../widgets/section_card.dart';
import 'groups_screen.dart';
import 'bracket_screen.dart';
import 'qualified_teams_screen.dart';
import 'statistics_screen.dart';
import 'settings_screen.dart';
import 'predictions_screen.dart';
import 'leaderboard_screen.dart';
import 'rankings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final auth = context.watch<AuthService>();
    final api = context.watch<ApiService>();
    final champion = service.championTeam();
    final progress = service.totalMatches == 0 ? 0.0 : service.totalPlayedMatches / service.totalMatches;
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width > 800;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('⚽', style: TextStyle(fontSize: 28)),
            SizedBox(width: 8),
            Text('كأس العالم 2026'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'الإعدادات',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(Icons.sports_soccer_rounded, color: cs.onPrimaryContainer),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مرحباً ${auth.username ?? ""} 👋',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '12 مجموعة - 48 منتخباً - توقع النتائج وتنافس مع الآخرين',
                                style: TextStyle(color: cs.onSurface.withOpacity(0.6)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: cs.surfaceContainerHighest),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${(progress * 100).toStringAsFixed(1)}%', style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary)),
                        Text('${service.totalPlayedMatches} / ${service.totalMatches} مباراة', style: TextStyle(color: cs.onSurface.withOpacity(0.6))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (champion != null)
                Card(
                  color: cs.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Text('🏆', style: TextStyle(fontSize: 40)),
                        const SizedBox(width: 16),
                        Text(champion.flag, style: const TextStyle(fontSize: 32)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('البطل', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.onPrimaryContainer.withOpacity(0.7))),
                              Text(champion.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  children: [
                    Expanded(child: _NavCard(icon: Icons.sports_rounded, label: 'توقعاتي', color: Colors.green, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PredictionsScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.leaderboard_rounded, label: 'لوحة المتصدرين', color: Colors.orange, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.groups_rounded, label: 'المجموعات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupsScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.account_tree_rounded, label: 'الأدوار الإقصائية', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BracketScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.emoji_events_rounded, label: 'المتأهلين', color: Colors.purple, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QualifiedTeamsScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.leaderboard_rounded, label: 'التصنيف العالمي', color: Colors.red, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RankingsScreen())))),
                  ],
                )
              else ...[
                Row(
                  children: [
                    Expanded(child: _NavCard(icon: Icons.sports_rounded, label: 'توقعاتي', color: Colors.green, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PredictionsScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.leaderboard_rounded, label: 'لوحة المتصدرين', color: Colors.orange, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardScreen())))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _NavCard(icon: Icons.groups_rounded, label: 'المجموعات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupsScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.account_tree_rounded, label: 'الأدوار الإقصائية', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BracketScreen())))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _NavCard(icon: Icons.emoji_events_rounded, label: 'المتأهلين', color: Colors.purple, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QualifiedTeamsScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.leaderboard_rounded, label: 'التصنيف العالمي', color: Colors.red, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RankingsScreen())))),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (isWide)
                Row(
                  children: [
                    Expanded(child: _NavCard(icon: Icons.query_stats_rounded, label: 'الإحصائيات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatisticsScreen())))),
                    const SizedBox(width: 12),
                    Expanded(child: _NavCard(icon: Icons.settings_rounded, label: 'الإعدادات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())))),
                  ],
                ),
              const SizedBox(height: 24),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bolt_rounded, color: cs.primary),
                        const SizedBox(width: 8),
                        Text('أدوات سريعة', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (isWide)
                      Row(
                        children: [
                          Expanded(child: _QuickButton(icon: Icons.cloud_download_rounded, label: 'جلب النتائج من الإنترنت', onPressed: api.syncing ? null : () async {
                            await api.syncFromApi();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(api.lastError != null ? '❌ ${api.lastError}' : '✅ تم جلب النتائج بنجاح'),
                                  backgroundColor: api.lastError != null ? Colors.red : Colors.green,
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            }
                          }, isPrimary: true)),
                          const SizedBox(width: 12),
                      Expanded(child: _QuickButton(icon: Icons.auto_awesome_rounded, label: 'محاكاة دور المجموعات بالكامل', onPressed: service.simulateAllGroupMatches)),
                      const SizedBox(width: 12),
                      Expanded(child: _QuickButton(icon: Icons.sports_soccer_rounded, label: 'محاكاة ${_simStageName(service.simKnockoutStage)}', onPressed: service.simGroupCompleted && service.simKnockoutStage != 'complete' ? service.simulateNextKnockoutRound : null)),
                      const SizedBox(width: 12),
                      Expanded(child: _QuickButton(icon: Icons.skip_next_rounded, label: 'الانتقال للمرحلة التالية', onPressed: service.groupStageCompleted ? service.ensureNextKnockoutRound : null, isOutlined: true)),
                      const SizedBox(width: 12),
                      Expanded(child: _QuickButton(icon: Icons.restart_alt_rounded, label: 'إعادة المحاكاة', onPressed: service.simGroupCompleted ? () => _confirmReset(context, service) : null, isOutlined: true)),
                        ],
                      )
                    else ...[
                      _QuickButton(icon: Icons.cloud_download_rounded, label: api.syncing ? 'جاري الجلب...' : 'جلب النتائج من الإنترنت', onPressed: api.syncing ? null : () async {
                        await api.syncFromApi();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(api.lastError != null ? '❌ ${api.lastError}' : '✅ تم جلب النتائج بنجاح'),
                              backgroundColor: api.lastError != null ? Colors.red : Colors.green,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      }, isPrimary: true),
                      const SizedBox(height: 10),
                      _QuickButton(icon: Icons.auto_awesome_rounded, label: 'محاكاة دور المجموعات بالكامل', onPressed: service.simulateAllGroupMatches),
                      const SizedBox(height: 10),
                      _QuickButton(icon: Icons.sports_soccer_rounded, label: 'محاكاة ${_simStageName(service.simKnockoutStage)}', onPressed: service.simGroupCompleted && service.simKnockoutStage != 'complete' ? service.simulateNextKnockoutRound : null),
                      const SizedBox(height: 10),
                      _QuickButton(icon: Icons.skip_next_rounded, label: 'الانتقال للمرحلة التالية', onPressed: service.groupStageCompleted ? service.ensureNextKnockoutRound : null, isOutlined: true),
                      const SizedBox(height: 10),
                      _QuickButton(icon: Icons.restart_alt_rounded, label: 'إعادة المحاكاة', onPressed: service.simGroupCompleted ? () => _confirmReset(context, service) : null, isOutlined: true),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  String _simStageName(String stage) {
    return switch (stage) {
      'group' => 'دور المجموعات',
      'r32' => 'دور الـ32',
      'r16' => 'دور الـ16',
      'qf' => 'ربع النهائي',
      'sf' => 'نصف النهائي',
      'third' => 'مباراة المركز الثالث',
      'final' => 'النهائي',
      _ => 'المرحلة الحالية',
    };
  }

  void _confirmReset(BuildContext context, TournamentService service) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة المحاكاة'),
        content: const Text('هل تريد إعادة المحاكاة من البداية؟\nسيتم مسح جميع نتائج المحاكاة الحالية.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              service.resetSimulation();
              Navigator.pop(ctx);
            },
            child: const Text('إعادة'),
          ),
        ],
      ),
    );
  }
}

class _NavCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _NavCard({required this.icon, required this.label, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, size: 28, color: color ?? cs.primary),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isOutlined;

  const _QuickButton({required this.icon, required this.label, this.onPressed, this.isPrimary = false, this.isOutlined = false});

  @override
  Widget build(BuildContext context) {
    final btn = isOutlined
        ? OutlinedButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)))
        : isPrimary
            ? FilledButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)))
            : FilledButton.tonalIcon(onPressed: onPressed, icon: Icon(icon), label: Text(label), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)));
    return SizedBox(width: double.infinity, child: btn);
  }
}
