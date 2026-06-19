import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/tournament_service.dart';
import '../services/prediction_service.dart';
import '../services/auth_service.dart';
import '../widgets/score_dialog.dart';

class PredictionsScreen extends StatefulWidget {
  const PredictionsScreen({super.key});

  @override
  State<PredictionsScreen> createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends State<PredictionsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthService>();
      final pred = context.read<PredictionService>();
      if (auth.username != null) {
        pred.loadMyPredictions(auth.username!);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('توقعاتي'),
        actions: [
          if (auth.username != null)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Center(
                child: Chip(
                  avatar: const Icon(Icons.person_rounded, size: 18),
                  label: Text(auth.username!),
                ),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.sports_rounded), text: 'إضافة توقعات'),
            Tab(icon: Icon(Icons.sports_football_rounded), text: 'توقعاتي'),
            Tab(icon: Icon(Icons.analytics_rounded), text: 'المقارنة'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAddPredictionsTab(),
          _buildMyPredictionsTab(),
          _buildComparisonTab(),
        ],
      ),
    );
  }

  Widget _buildAddPredictionsTab() {
    final service = context.watch<TournamentService>();
    final pred = context.watch<PredictionService>();
    final auth = context.watch<AuthService>();
    final cs = Theme.of(context).colorScheme;

    final allMatches = <MapEntry<String, dynamic>>[];
    for (final group in service.groupIds) {
      final matches = service.matchesForGroupSorted(group);
      for (final match in matches) {
        final prediction = pred.predictions[match.id];
        final hasPrediction = prediction != null && (prediction['home'] ?? -1) >= 0;
        if (!match.played || !hasPrediction) {
          allMatches.add(MapEntry(group, match));
        }
      }
    }

    if (allMatches.isEmpty) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sports_soccer_rounded, size: 48, color: cs.onSurface.withOpacity(0.3)),
                const SizedBox(height: 12),
                Text('تم التوقع على جميع المباريات', style: TextStyle(color: cs.onSurface.withOpacity(0.5))),
              ],
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: allMatches.length,
          itemBuilder: (context, index) {
            final group = allMatches[index].key;
            final match = allMatches[index].value;
            final teamA = service.teamById(match.teamAId);
            final teamB = service.teamById(match.teamBId);
            final prediction = pred.predictions[match.id];
            final predA = prediction?['home'] ?? -1;
            final predB = prediction?['away'] ?? -1;
            final hasPrediction = predA >= 0 && predB >= 0;
            final dateStr = DateFormat('EEEE d MMMM', 'ar').format(match.matchDate);

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: 12, color: match.played ? cs.onSurface.withOpacity(0.5) : cs.primary),
                        const SizedBox(width: 4),
                        Text('المجموعة $group - $dateStr', style: TextStyle(fontSize: 11, color: match.played ? cs.onSurface.withOpacity(0.5) : cs.primary, fontWeight: FontWeight.w600)),
                        if (match.isToday) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(8)),
                            child: const Text('اليوم', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ],
                        if (match.played) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(8)),
                            child: const Text('انتهت', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ],
                        const Spacer(),
                        if (hasPrediction)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(color: Colors.green.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                            child: Text('تم التوقع', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(child: Text(teamA.name, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                              const SizedBox(width: 6),
                              Text(teamA.flag, style: const TextStyle(fontSize: 18)),
                            ],
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: hasPrediction ? Colors.green.withOpacity(0.15) : cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            hasPrediction ? '$predA - $predB' : '—',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: hasPrediction ? Colors.green : cs.onSurface.withOpacity(0.5)),
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              Text(teamB.flag, style: const TextStyle(fontSize: 18)),
                              const SizedBox(width: 6),
                              Flexible(child: Text(teamB.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: match.played ? null : () async {
                            final result = await showDialog<List<int>>(
                              context: context,
                              builder: (_) => ScoreDialog(
                                title: 'توقعك', homeTeam: teamA.name, awayTeam: teamB.name,
                                initialHome: predA >= 0 ? predA : 0, initialAway: predB >= 0 ? predB : 0,
                              ),
                            );
                            if (result != null && auth.username != null) {
                              await pred.savePrediction(auth.username!, match.id, result[0], result[1]);
                            }
                          },
                          icon: Icon(
                            match.played ? Icons.check_circle_outline : (hasPrediction ? Icons.edit_rounded : Icons.add_circle_outline_rounded),
                            color: match.played ? Colors.grey : cs.primary, size: 22,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMyPredictionsTab() {
    final service = context.watch<TournamentService>();
    final pred = context.watch<PredictionService>();
    final auth = context.watch<AuthService>();
    final cs = Theme.of(context).colorScheme;

    final myPredictions = <MapEntry<String, dynamic>>[];
    for (final group in service.groupIds) {
      final matches = service.matchesForGroupSorted(group);
      for (final match in matches) {
        final prediction = pred.predictions[match.id];
        final hasPrediction = prediction != null && (prediction['home'] ?? -1) >= 0;
        if (hasPrediction) {
          myPredictions.add(MapEntry(group, match));
        }
      }
    }

    if (myPredictions.isEmpty) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sports_football_rounded, size: 48, color: cs.onSurface.withOpacity(0.3)),
                const SizedBox(height: 12),
                Text('لا توجد توقعات بعد', style: TextStyle(color: cs.onSurface.withOpacity(0.5))),
                const SizedBox(height: 4),
                Text('أضف توقعاتك في تبويب "إضافة توقعات"', style: TextStyle(color: cs.onSurface.withOpacity(0.4), fontSize: 13)),
              ],
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: myPredictions.length,
          itemBuilder: (context, index) {
            final group = myPredictions[index].key;
            final match = myPredictions[index].value;
            final teamA = service.teamById(match.teamAId);
            final teamB = service.teamById(match.teamBId);
            final prediction = pred.predictions[match.id];
            final predA = prediction?['home'] ?? -1;
            final predB = prediction?['away'] ?? -1;
            final hasPrediction = predA >= 0 && predB >= 0;

            String resultType = '';
            Color resultColor = cs.onSurface;
            int points = 0;

            if (match.played && hasPrediction) {
              if (predA == match.scoreA && predB == match.scoreB) {
                resultType = 'نتيجة دقيقة! +3'; resultColor = Colors.amber; points = 3;
              } else if ((predA > predB && match.scoreA! > match.scoreB!) || (predA < predB && match.scoreA! < match.scoreB!)) {
                bool oneScoreCorrect = (predA == match.scoreA || predB == match.scoreB);
                if (oneScoreCorrect) { resultType = 'فائز صحيح +2'; resultColor = Colors.blue; points = 2; }
                else { resultType = 'فائز صحيح +1'; resultColor = Colors.green; points = 1; }
              } else if (predA == predB && match.scoreA == match.scoreB) {
                if (predA == match.scoreA) { resultType = 'نتيجة دقيقة! +3'; resultColor = Colors.amber; points = 3; }
                else { resultType = 'فائز صحيح +1'; resultColor = Colors.green; points = 1; }
              } else {
                resultType = 'خطأ +0'; resultColor = Colors.red; points = 0;
              }
            }

            final dateStr = DateFormat('EEEE d MMMM', 'ar').format(match.matchDate);

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: 12, color: cs.onSurface.withOpacity(0.5)),
                        const SizedBox(width: 4),
                        Text('المجموعة $group - $dateStr', style: TextStyle(fontSize: 11, color: cs.onSurface.withOpacity(0.5), fontWeight: FontWeight.w600)),
                        if (match.played) ...[
                          const SizedBox(width: 6),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(8)),
                            child: const Text('انتهت', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
                        ] else ...[
                          const SizedBox(width: 6),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(8)),
                            child: const Text('لم تلعب بعد', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
                        ],
                        const Spacer(),
                        if (match.played && hasPrediction)
                          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: resultColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                            child: Text(resultType, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: resultColor)))
                        else if (!match.played)
                          Icon(Icons.access_time_rounded, color: Colors.orange, size: 18)
                        else
                          Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          Flexible(child: Text(teamA.name, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: match.played && match.scoreA! > match.scoreB! ? FontWeight.bold : FontWeight.w600))),
                          const SizedBox(width: 6), Text(teamA.flag, style: const TextStyle(fontSize: 18)),
                        ])),
                        Column(children: [
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 10), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(color: match.played ? cs.primaryContainer : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
                            child: Text(
                              match.played ? '${match.scoreA} - ${match.scoreB}' : (hasPrediction ? '$predA - $predB' : '—'),
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: match.played ? cs.onPrimaryContainer : (hasPrediction ? Colors.green : cs.onSurface.withOpacity(0.5))),
                            ),
                          ),
                          if (match.played && hasPrediction)
                            Text('توقعك: $predA - $predB', style: TextStyle(fontSize: 11, color: resultColor, fontWeight: FontWeight.w600)),
                        ]),
                        Expanded(child: Row(children: [
                          Text(teamB.flag, style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 6),
                          Flexible(child: Text(teamB.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: match.played && match.scoreB! > match.scoreA! ? FontWeight.bold : FontWeight.w600))),
                        ])),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildComparisonTab() {
    final service = context.watch<TournamentService>();
    final pred = context.watch<PredictionService>();
    final cs = Theme.of(context).colorScheme;

    int totalPreds = 0;
    int exactScore = 0;
    int oneScoreCorrect = 0;
    int correctWinner = 0;
    int wrong = 0;
    int totalScore = 0;
    int totalAllPreds = 0;

    for (final entry in pred.predictions.entries) {
      final predData = entry.value;
      if (predData is Map) {
        final pH = (predData['home'] as num?)?.toInt() ?? -1;
        final pA = (predData['away'] as num?)?.toInt() ?? -1;
        if (pH >= 0 && pA >= 0) totalAllPreds++;
      }
    }

    for (final group in service.groupIds) {
      final matches = service.matchesForGroup(group);
      for (final match in matches) {
        if (!match.played) continue;
        final prediction = pred.predictions[match.id];
        if (prediction == null) continue;
        final predA = (prediction['home'] as num?)?.toInt() ?? -1;
        final predB = (prediction['away'] as num?)?.toInt() ?? -1;
        if (predA < 0 || predB < 0) continue;

        totalPreds++;

        if (predA == match.scoreA && predB == match.scoreB) {
          exactScore++; totalScore += 3;
        } else if ((predA > predB && match.scoreA! > match.scoreB!) || (predA < predB && match.scoreA! < match.scoreB!)) {
          if (predA == match.scoreA || predB == match.scoreB) { oneScoreCorrect++; totalScore += 2; }
          else { correctWinner++; totalScore += 1; }
        } else if (predA == predB && match.scoreA == match.scoreB) {
          if (predA == match.scoreA) { exactScore++; totalScore += 3; }
          else { correctWinner++; totalScore += 1; }
        } else {
          wrong++;
        }
      }
    }

    if (totalPreds == 0) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.analytics_rounded, size: 48, color: cs.onSurface.withOpacity(0.3)),
                const SizedBox(height: 12),
                Text('لا توجد مباريات منجزة مع توقعات', style: TextStyle(color: cs.onSurface.withOpacity(0.5))),
                const SizedBox(height: 4),
                Text('ستظهر المقارنة بعد لعب المباريات التي توقعتها', style: TextStyle(color: cs.onSurface.withOpacity(0.4), fontSize: 13)),
              ],
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: cs.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.analytics_rounded, size: 48, color: cs.onPrimaryContainer),
                    const SizedBox(height: 12),
                    Text('نتيجة توقعاتك', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                    const SizedBox(height: 8),
                    Text('$totalScore نقطة', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('إحصائيات التوقعات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cs.primary)),
                    const SizedBox(height: 16),
                    _StatRow(label: 'إجمالي التوقعات', value: '$totalAllPreds', color: cs.primary),
                    _StatRow(label: 'مباريات منجزة مع توقعات', value: '$totalPreds', color: cs.onSurface),
                    const Divider(height: 24),
                    _StatRow(label: 'نتيجة دقيقة (+3)', value: '$exactScore', color: Colors.amber),
                    _StatRow(label: 'فائز صحيح ونتيجة مختلفة (+2)', value: '$oneScoreCorrect', color: Colors.blue),
                    _StatRow(label: 'فائز صحيح فقط (+1)', value: '$correctWinner', color: Colors.green),
                    _StatRow(label: 'خطأ (+0)', value: '$wrong', color: Colors.red),
                    const Divider(height: 24),
                    _StatRow(label: 'نسبة الدقة', value: totalPreds > 0 ? '${((exactScore + oneScoreCorrect + correctWinner) / totalPreds * 100).toStringAsFixed(1)}%' : '0%', color: cs.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('تفاصيل النقاط', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cs.primary)),
                    const SizedBox(height: 16),
                    _PointBreakdownRow(label: 'نتيجة دقيقة', count: exactScore, points: 3, total: exactScore * 3, color: Colors.amber),
                    _PointBreakdownRow(label: 'فائز صحيح + نتيجة مختلفة', count: oneScoreCorrect, points: 2, total: oneScoreCorrect * 2, color: Colors.blue),
                    _PointBreakdownRow(label: 'فائز صحيح فقط', count: correctWinner, points: 1, total: correctWinner * 1, color: Colors.green),
                    _PointBreakdownRow(label: 'خطأ', count: wrong, points: 0, total: 0, color: Colors.red),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurface)),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class _PointBreakdownRow extends StatelessWidget {
  final String label;
  final int count;
  final int points;
  final int total;
  final Color color;
  const _PointBreakdownRow({required this.label, required this.count, required this.points, required this.total, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Text('$count × $points = ', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
          Text('$total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}