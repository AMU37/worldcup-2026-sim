import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tournament_service.dart';
import '../services/prediction_service.dart';
import '../services/auth_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PredictionService>().loadAllUsersPredictions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pred = context.watch<PredictionService>();
    final service = context.watch<TournamentService>();
    final auth = context.watch<AuthService>();
    final cs = Theme.of(context).colorScheme;

    final users = pred.allUsersPredictions;

    // Calculate scores for all users
    final userScores = <Map<String, dynamic>>[];
    for (final user in users) {
      final username = user['username'] as String;
      final predictions = user['predictions'] as Map<String, dynamic>;

      int exact = 0;
      int oneScore = 0;
      int correctWinner = 0;
      int wrong = 0;
      int score = 0;
      int totalPreds = 0;
      int playedPreds = 0;

      for (final entry in predictions.entries) {
        final matchId = entry.key;
        final predData = entry.value;
        if (predData is! Map) continue;
        final pH = (predData['home'] as num?)?.toInt() ?? -1;
        final pA = (predData['away'] as num?)?.toInt() ?? -1;
        if (pH < 0 || pA < 0) continue;
        totalPreds++;

        final match = service.findMatchById(matchId);
        if (match == null || !match.played) continue;
        playedPreds++;

        if (pH == match.scoreA && pA == match.scoreB) {
          exact++;
          score += 3;
        } else if ((pH > pA && match.scoreA! > match.scoreB!) ||
            (pH < pA && match.scoreA! < match.scoreB!)) {
          if (pH == match.scoreA || pA == match.scoreB) {
            oneScore++;
            score += 2;
          } else {
            correctWinner++;
            score += 1;
          }
        } else if (pH == pA && match.scoreA == match.scoreB) {
          if (pH == match.scoreA) {
            exact++;
            score += 3;
          } else {
            correctWinner++;
            score += 1;
          }
        } else {
          wrong++;
        }
      }

      userScores.add({
        'username': username,
        'score': score,
        'exact': exact,
        'oneScore': oneScore,
        'correctWinner': correctWinner,
        'wrong': wrong,
        'totalPreds': totalPreds,
        'playedPreds': playedPreds,
      });
    }

    // Sort by score
    userScores.sort((a, b) => b['score'].compareTo(a['score']));

    final currentUsername = auth.username;

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة المتصدرين'),
        actions: [
          IconButton(
            onPressed: () => pred.loadAllUsersPredictions(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Current user summary
              if (currentUsername != null) ...[
                _buildCurrentUserCard(context, currentUsername, userScores, cs),
                const SizedBox(height: 16),
              ],

              // Total participants
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(Icons.leaderboard_rounded, size: 40, color: cs.primary),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('إجمالي المشاركين', style: Theme.of(context).textTheme.titleMedium),
                          Text(
                            '${pred.totalPredictors} مستخدم',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.primary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              if (pred.loading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (userScores.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.people_outline_rounded, size: 48, color: cs.onSurface.withOpacity(0.3)),
                        const SizedBox(height: 12),
                        Text('لا يوجد توقعات بعد', style: TextStyle(color: cs.onSurface.withOpacity(0.5))),
                        const SizedBox(height: 4),
                        Text('كن أول من يشارك بتوقعاته!', style: TextStyle(color: cs.onSurface.withOpacity(0.4), fontSize: 13)),
                      ],
                    ),
                  ),
                )
              else
                ...userScores.asMap().entries.map((entry) {
                  final index = entry.key;
                  final userData = entry.value;
                  final username = userData['username'] as String;
                  final score = userData['score'] as int;
                  final exact = userData['exact'] as int;
                  final oneScore = userData['oneScore'] as int;
                  final correctWinner = userData['correctWinner'] as int;
                  final wrong = userData['wrong'] as int;
                  final totalPreds = userData['totalPreds'] as int;
                  final playedPreds = userData['playedPreds'] as int;

                  final medals = ['🥇', '🥈', '🥉'];
                  final medal = index < 3 ? medals[index] : '';
                  final isCurrentUser = username == currentUsername;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isCurrentUser ? cs.primaryContainer.withOpacity(0.3) : null,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: index < 3 ? cs.primaryContainer : cs.surfaceContainerHighest,
                        child: Text(
                          medal.isNotEmpty ? medal : '${index + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: index < 3 ? cs.onPrimaryContainer : cs.onSurface,
                            fontSize: medal.isNotEmpty ? 18 : 14,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(child: Text(username, style: TextStyle(fontWeight: index < 3 ? FontWeight.bold : FontWeight.normal))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text('$score ن', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                          ),
                        ],
                      ),
                      subtitle: Row(
                        children: [
                          _MiniBadge(value: '$exact', color: Colors.green, label: 'دقيقة'),
                          const SizedBox(width: 4),
                          _MiniBadge(value: '$oneScore', color: Colors.blue, label: '+2'),
                          const SizedBox(width: 4),
                          _MiniBadge(value: '$correctWinner', color: Colors.teal, label: '+1'),
                          const SizedBox(width: 4),
                          _MiniBadge(value: '$wrong', color: Colors.red, label: 'خاطئة'),
                          const SizedBox(width: 8),
                          Text('$playedPreds/$totalPreds مباراة', style: TextStyle(fontSize: 11, color: cs.onSurface.withOpacity(0.5))),
                        ],
                      ),
                      trailing: isCurrentUser ? Icon(Icons.person_rounded, color: cs.primary, size: 20) : null,
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentUserCard(BuildContext context, String username, List<Map<String, dynamic>> userScores, ColorScheme cs) {
    final currentUser = userScores.firstWhere(
      (u) => u['username'] == username,
      orElse: () => {'score': 0, 'exact': 0, 'oneScore': 0, 'correctWinner': 0, 'wrong': 0, 'totalPreds': 0, 'playedPreds': 0},
    );

    final score = currentUser['score'] as int;
    final exact = currentUser['exact'] as int;
    final oneScore = currentUser['oneScore'] as int;
    final correctWinner = currentUser['correctWinner'] as int;
    final wrong = currentUser['wrong'] as int;
    final totalPreds = currentUser['totalPreds'] as int;
    final playedPreds = currentUser['playedPreds'] as int;

    // Find rank
    final rank = userScores.indexWhere((u) => u['username'] == username) + 1;

    return Card(
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.person_rounded, size: 32, color: cs.onPrimaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('نتيحتك', style: TextStyle(color: cs.onPrimaryContainer.withOpacity(0.7))),
                      Text(username, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: cs.onPrimaryContainer.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('المركز #$rank', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CurrentUserStat(label: 'النقاط', value: '$score', icon: Icons.star_rounded, color: Colors.amber),
                _CurrentUserStat(label: 'دقيقة', value: '$exact', icon: Icons.check_circle_rounded, color: Colors.green),
                _CurrentUserStat(label: '+2', value: '$oneScore', icon: Icons.thumb_up_rounded, color: Colors.blue),
                _CurrentUserStat(label: '+1', value: '$correctWinner', icon: Icons.check_rounded, color: Colors.teal),
                _CurrentUserStat(label: 'خاطئة', value: '$wrong', icon: Icons.cancel_rounded, color: Colors.red),
              ],
            ),
            const SizedBox(height: 12),
            if (playedPreds > 0)
              Text('نسبة الدقة: ${((exact + oneScore + correctWinner) / playedPreds * 100).toStringAsFixed(1)}% من $playedPreds مباراة', style: TextStyle(color: cs.onPrimaryContainer.withOpacity(0.7))),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String value;
  final Color color;
  final String label;

  const _MiniBadge({required this.value, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text('$label $value', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }
}

class _CurrentUserStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _CurrentUserStat({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 24, color: color),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onPrimaryContainer.withOpacity(0.7))),
      ],
    );
  }
}
