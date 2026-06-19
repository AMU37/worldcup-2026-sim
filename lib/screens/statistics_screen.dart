import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tournament_service.dart';
import '../services/prediction_service.dart';
import '../services/auth_service.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthService>();
      final pred = context.read<PredictionService>();
      if (auth.username != null) {
        pred.loadMyPredictions(auth.username!);
      }
      pred.loadAllUsersPredictions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final pred = context.watch<PredictionService>();
    final auth = context.watch<AuthService>();
    final topScorers = service.topScorers();
    final bestThirds = service.bestThirdCandidates;
    final cs = Theme.of(context).colorScheme;

    // Prediction stats
    int totalExact = 0;
    int totalOneScore = 0;
    int totalCorrectWinner = 0;
    int totalWrong = 0;
    int totalScore = 0;
    int totalPredictionsMade = 0;

    if (auth.username != null) {
      final playedMatches = service.allMatches.where((m) => m.played).toList();
      for (final match in playedMatches) {
        final prediction = pred.predictions[match.id];
        if (prediction != null) {
          final predA = prediction['home'] ?? -1;
          final predB = prediction['away'] ?? -1;
          if (predA >= 0 && predB >= 0) {
            totalPredictionsMade++;
            if (predA == match.scoreA && predB == match.scoreB) {
              totalExact++;
              totalScore += 3;
            } else if ((predA > predB && match.scoreA! > match.scoreB!) ||
                (predA < predB && match.scoreA! < match.scoreB!)) {
              if (predA == match.scoreA || predB == match.scoreB) {
                totalOneScore++;
                totalScore += 2;
              } else {
                totalCorrectWinner++;
                totalScore += 1;
              }
            } else if (predA == predB && match.scoreA == match.scoreB) {
              if (predA == match.scoreA) {
                totalExact++;
                totalScore += 3;
              } else {
                totalCorrectWinner++;
                totalScore += 1;
              }
            } else {
              totalWrong++;
            }
          }
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('الإحصائيات')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // My prediction stats
              if (auth.username != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(Icons.person_rounded, size: 48, color: cs.primary),
                        const SizedBox(height: 12),
                        Text('إحصائيات توقعاتي', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(auth.username!, style: TextStyle(fontSize: 16, color: cs.primary, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatColumn(context, 'النقاط', '$totalScore', Icons.star_rounded, Colors.amber),
                            _buildStatColumn(context, 'دقائق', '$totalExact', Icons.check_circle_rounded, Colors.green),
                            _buildStatColumn(context, 'نتيجة مختلفة', '$totalOneScore', Icons.thumb_up_rounded, Colors.blue),
                            _buildStatColumn(context, 'فائز صحيح', '$totalCorrectWinner', Icons.check_rounded, Colors.teal),
                            _buildStatColumn(context, 'خاطئة', '$totalWrong', Icons.cancel_rounded, Colors.red),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (totalPredictionsMade > 0)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: totalExact / totalPredictionsMade,
                              minHeight: 8,
                              backgroundColor: cs.surfaceContainerHighest,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text('نسبة الدقة: ${totalPredictionsMade > 0 ? (totalExact / totalPredictionsMade * 100).toStringAsFixed(1) : '0'}%', 
                             style: TextStyle(fontSize: 14, color: cs.onSurface.withOpacity(0.7))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Tournament progress
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.query_stats_rounded, size: 48, color: cs.primary),
                      const SizedBox(height: 12),
                      Text('المباريات المنجزة', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text('${service.totalPlayedMatches} / ${service.totalMatches}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: service.totalMatches == 0 ? 0 : service.totalPlayedMatches / service.totalMatches,
                          minHeight: 6,
                          backgroundColor: cs.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Best thirds
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.emoji_events_rounded, color: cs.tertiary),
                          const SizedBox(width: 8),
                          Text('أفضل 8 من أصحاب المركز الثالث', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (bestThirds.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Center(child: Text('لم تُحدد بعد', style: TextStyle(color: cs.onSurface.withOpacity(0.5)))),
                        )
                      else
                        ...bestThirds.asMap().entries.map((entry) {
                          final index = entry.key;
                          final team = entry.value.key;
                          final s = entry.value.value;
                          final isQualified = index < 8;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isQualified ? cs.tertiaryContainer.withOpacity(0.3) : cs.surfaceContainerHighest.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: isQualified ? cs.tertiary : cs.surfaceContainerHighest,
                                  child: Text('${index + 1}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isQualified ? cs.onTertiary : cs.onSurface.withOpacity(0.5))),
                                ),
                                const SizedBox(width: 10),
                                Text(team.flag, style: const TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(team.name, style: TextStyle(fontWeight: isQualified ? FontWeight.bold : FontWeight.normal))),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(8)),
                                  child: Text('${s.points} ن', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Top scorers
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.leaderboard_rounded, color: cs.primary),
                          const SizedBox(width: 8),
                          Text('أعلى الفرق تسجيلاً', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (topScorers.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Center(child: Text('لم تُسجّل أهداف بعد', style: TextStyle(color: cs.onSurface.withOpacity(0.5)))),
                        )
                      else
                        ...topScorers.asMap().entries.map((entry) {
                          final index = entry.key;
                          final team = entry.value.key;
                          final goals = entry.value.value;
                          final medals = ['', '🥇', '🥈', '🥉'];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: index < 3 ? cs.primaryContainer.withOpacity(0.3) : cs.surfaceContainerHighest.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Text(index < 3 ? medals[index + 1] : '${index + 1}', style: TextStyle(fontSize: index < 3 ? 20 : 14, fontWeight: FontWeight.bold)),
                                const SizedBox(width: 10),
                                Text(team.flag, style: const TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(team.name, style: TextStyle(fontWeight: index < 3 ? FontWeight.bold : FontWeight.normal))),
                                Row(
                                  children: [
                                    const Text('⚽ ', style: TextStyle(fontSize: 14)),
                                    Text('$goals', style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatColumn(BuildContext context, String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 28, color: color),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
      ],
    );
  }
}
