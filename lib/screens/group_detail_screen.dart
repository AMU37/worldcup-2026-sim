import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/tournament_service.dart';
import '../services/prediction_service.dart';
import '../services/auth_service.dart';
import '../widgets/score_dialog.dart';

class GroupDetailScreen extends StatelessWidget {
  final String groupId;

  const GroupDetailScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final teams = service.teamsInGroup(groupId);
    final matches = service.matchesForGroupSorted(groupId);
    final standings = service.standingsForGroup(groupId);
    final pred = context.watch<PredictionService>();
    final auth = context.watch<AuthService>();
    final cs = Theme.of(context).colorScheme;

    final groupedMatches = <String, List<dynamic>>{};
    for (final match in matches) {
      final dayLabel = match.label;
      groupedMatches.putIfAbsent(dayLabel, () => []).add(match);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('المجموعة $groupId'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionHeader(icon: Icons.groups_rounded, title: 'المنتخبات'),
              const SizedBox(height: 8),
              ...teams.map((team) {
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.primaryContainer,
                      child: Text(team.flag, style: const TextStyle(fontSize: 20)),
                    ),
                    title: Text(team.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('الرمز: ${team.id}', style: TextStyle(color: cs.onSurface.withOpacity(0.5))),
                  ),
                );
              }),
              const SizedBox(height: 24),
              _SectionHeader(icon: Icons.sports_soccer_rounded, title: 'المباريات'),
              const SizedBox(height: 8),
              ...matches.map((match) {
                final isPlayed = match.played;
                final isUpcoming = match.isUpcoming;
                final teamA = service.teamById(match.teamAId);
                final teamB = service.teamById(match.teamBId);
                final dateStr = DateFormat('EEEE d MMMM', 'ar').format(match.matchDate);

                final prediction = pred.predictions[match.id];
                final predA = prediction?['home'] ?? -1;
                final predB = prediction?['away'] ?? -1;
                final hasPrediction = predA >= 0 && predB >= 0;

                String? resultLabel;
                Color? resultColor;
                if (isPlayed && hasPrediction) {
                  if (predA == match.scoreA && predB == match.scoreB) {
                    resultLabel = 'دقيقة! +3';
                    resultColor = Colors.amber;
                  } else if ((predA > predB && match.scoreA! > match.scoreB!) ||
                      (predA < predB && match.scoreA! < match.scoreB!) ||
                      (predA == predB && match.scoreA == match.scoreB)) {
                    resultLabel = 'صحيح +1';
                    resultColor = Colors.green;
                  } else {
                    resultLabel = 'خطأ';
                    resultColor = Colors.red;
                  }
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 12, color: cs.primary),
                            const SizedBox(width: 4),
                            Text(dateStr, style: TextStyle(fontSize: 11, color: cs.primary, fontWeight: FontWeight.w600)),
                            if (match.isToday) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(8)),
                                child: const Text('اليوم', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            ],
                            const Spacer(),
                            if (resultLabel != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: resultColor!.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(resultLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: resultColor)),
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
                                  Flexible(child: Text(teamA.name, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: TextStyle(fontSize: 13, fontWeight: isPlayed && match.scoreA! > match.scoreB! ? FontWeight.bold : FontWeight.w600))),
                                  const SizedBox(width: 6),
                                  Text(teamA.flag, style: const TextStyle(fontSize: 18)),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 10),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isPlayed ? cs.primaryContainer : cs.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    isPlayed ? '${match.scoreA} - ${match.scoreB}' : 'vs',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isPlayed ? cs.onPrimaryContainer : cs.onSurface.withOpacity(0.5)),
                                  ),
                                ),
                                if (isPlayed && hasPrediction)
                                  Text(
                                    'توقعك: $predA - $predB',
                                    style: TextStyle(fontSize: 11, color: resultColor, fontWeight: FontWeight.w600),
                                  ),
                              ],
                            ),
                            Expanded(
                              child: Row(
                                children: [
                                  Text(teamB.flag, style: const TextStyle(fontSize: 18)),
                                  const SizedBox(width: 6),
                                  Flexible(child: Text(teamB.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: isPlayed && match.scoreB! > match.scoreA! ? FontWeight.bold : FontWeight.w600))),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            if (!isPlayed)
                              IconButton(
                                onPressed: () async {
                                  final result = await showDialog<List<int>>(
                                    context: context,
                                    builder: (_) => ScoreDialog(
                                      title: 'إدخال النتيجة',
                                      homeTeam: teamA.name,
                                      awayTeam: teamB.name,
                                      initialHome: match.scoreA ?? 0,
                                      initialAway: match.scoreB ?? 0,
                                    ),
                                  );
                                  if (result != null) {
                                    service.setMatchScore(match.id, result[0], result[1]);
                                  }
                                },
                                icon: Icon(Icons.add_circle_outline_rounded, color: cs.primary, size: 20),
                              )
                            else
                              Icon(Icons.check_circle_rounded, color: Colors.green, size: 20),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),
              _SectionHeader(icon: Icons.leaderboard_rounded, title: 'الترتيب'),
              const SizedBox(height: 8),
              Card(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(cs.primaryContainer.withOpacity(0.3)),
                    columns: const [
                      DataColumn(label: Text('#')),
                      DataColumn(label: Text('الفريق')),
                      DataColumn(label: Text('ل')),
                      DataColumn(label: Text('ف')),
                      DataColumn(label: Text('ت')),
                      DataColumn(label: Text('خ')),
                      DataColumn(label: Text('له')),
                      DataColumn(label: Text('ع')),
                      DataColumn(label: Text('ف.أ')),
                      DataColumn(label: Text('ن')),
                    ],
                    rows: standings.asMap().entries.map((entry) {
                      final index = entry.key;
                      final s = entry.value;
                      final team = service.teamById(s.teamId);
                      final isQualified = index < 2;
                      return DataRow(
                        color: WidgetStateProperty.all(
                          isQualified ? cs.primaryContainer.withOpacity(0.15) : index == 2 ? cs.tertiaryContainer.withOpacity(0.1) : null,
                        ),
                        cells: [
                          DataCell(Text('${index + 1}', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(
                            SizedBox(
                              width: 120,
                              child: Row(
                                children: [
                                  Text(team.flag, style: const TextStyle(fontSize: 14)),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(team.name, overflow: TextOverflow.ellipsis, style: TextStyle(
                                      fontWeight: isQualified ? FontWeight.bold : FontWeight.normal,
                                      color: isQualified ? cs.primary : null,
                                      fontSize: 12,
                                    )),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(Text('${s.played}', style: const TextStyle(fontSize: 12))),
                          DataCell(Text('${s.wins}', style: const TextStyle(fontSize: 12))),
                          DataCell(Text('${s.draws}', style: const TextStyle(fontSize: 12))),
                          DataCell(Text('${s.losses}', style: const TextStyle(fontSize: 12))),
                          DataCell(Text('${s.goalsFor}', style: const TextStyle(fontSize: 12))),
                          DataCell(Text('${s.goalsAgainst}', style: const TextStyle(fontSize: 12))),
                          DataCell(Text('${s.goalDifference}', style: TextStyle(fontSize: 12, color: s.goalDifference > 0 ? Colors.green : s.goalDifference < 0 ? Colors.red : null))),
                          DataCell(Text('${s.points}', style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary, fontSize: 12))),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: cs.primary),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
