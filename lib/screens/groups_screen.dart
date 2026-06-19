import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tournament_service.dart';
import '../services/prediction_service.dart';
import '../services/auth_service.dart';
import '../models/team.dart';
import '../models/group_standing.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PredictionService>().loadAllUsersPredictions();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المجموعات'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.leaderboard_rounded), text: 'المحاكاة'),
            Tab(icon: Icon(Icons.sports_rounded), text: 'توقعاتي'),
            Tab(icon: Icon(Icons.check_circle_rounded), text: 'النتائج الصحيحة'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSimulationTab(service, cs),
          _buildPredictionsTab(service, cs),
          _buildCorrectResultsTab(service, cs),
        ],
      ),
    );
  }

  Widget _buildSimulationTab(TournamentService service, ColorScheme cs) {
    if (!service.simGroupCompleted) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome_rounded, size: 48, color: cs.onSurface.withOpacity(0.3)),
                const SizedBox(height: 12),
                Text('لا توجد نتائج محاكاة', style: TextStyle(color: cs.onSurface.withOpacity(0.5))),
                const SizedBox(height: 4),
                Text('اضغط "محاكاة دور المجموعات" من الشاشة الرئيسية', style: TextStyle(color: cs.onSurface.withOpacity(0.4), fontSize: 13)),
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
          itemCount: service.groupIds.length,
          itemBuilder: (context, index) {
            final group = service.groupIds[index];
            final standings = service.simStandingsForGroup(group);
            return _buildGroupTable(group, standings, service, cs, isSimulation: true);
          },
        ),
      ),
    );
  }

  Widget _buildPredictionsTab(TournamentService service, ColorScheme cs) {
    final pred = context.watch<PredictionService>();
    final auth = context.watch<AuthService>();

    final groupPredStandings = <String, List<Map<String, Object>>>{};
    for (final group in service.groupIds) {
      final matches = service.matchesForGroup(group);
      final teams = service.teamsInGroup(group);
      final teamPoints = <String, int>{};
      final teamPlayed = <String, int>{};
      final teamWins = <String, int>{};
      final teamDraws = <String, int>{};
      final teamLosses = <String, int>{};
      final teamGF = <String, int>{};
      final teamGA = <String, int>{};

      for (final team in teams) {
        teamPoints[team.id] = 0;
        teamPlayed[team.id] = 0;
        teamWins[team.id] = 0;
        teamDraws[team.id] = 0;
        teamLosses[team.id] = 0;
        teamGF[team.id] = 0;
        teamGA[team.id] = 0;
      }

      for (final match in matches) {
        final prediction = pred.predictions[match.id];
        if (prediction == null) continue;
        final predA = (prediction['home'] as num?)?.toInt() ?? -1;
        final predB = (prediction['away'] as num?)?.toInt() ?? -1;
        if (predA < 0 || predB < 0) continue;

        teamPlayed[match.teamAId] = (teamPlayed[match.teamAId] ?? 0) + 1;
        teamPlayed[match.teamBId] = (teamPlayed[match.teamBId] ?? 0) + 1;
        teamGF[match.teamAId] = (teamGF[match.teamAId] ?? 0) + predA;
        teamGA[match.teamAId] = (teamGA[match.teamAId] ?? 0) + predB;
        teamGF[match.teamBId] = (teamGF[match.teamBId] ?? 0) + predB;
        teamGA[match.teamBId] = (teamGA[match.teamBId] ?? 0) + predA;

        if (predA > predB) {
          teamPoints[match.teamAId] = (teamPoints[match.teamAId] ?? 0) + 3;
          teamWins[match.teamAId] = (teamWins[match.teamAId] ?? 0) + 1;
          teamLosses[match.teamBId] = (teamLosses[match.teamBId] ?? 0) + 1;
        } else if (predA < predB) {
          teamPoints[match.teamBId] = (teamPoints[match.teamBId] ?? 0) + 3;
          teamWins[match.teamBId] = (teamWins[match.teamBId] ?? 0) + 1;
          teamLosses[match.teamAId] = (teamLosses[match.teamAId] ?? 0) + 1;
        } else {
          teamPoints[match.teamAId] = (teamPoints[match.teamAId] ?? 0) + 1;
          teamPoints[match.teamBId] = (teamPoints[match.teamBId] ?? 0) + 1;
          teamDraws[match.teamAId] = (teamDraws[match.teamAId] ?? 0) + 1;
          teamDraws[match.teamBId] = (teamDraws[match.teamBId] ?? 0) + 1;
        }
      }

      final standingsList = teams.map((t) {
        final gf = teamGF[t.id] ?? 0;
        final ga = teamGA[t.id] ?? 0;
        return {
          'team': t,
          'played': teamPlayed[t.id] ?? 0,
          'wins': teamWins[t.id] ?? 0,
          'draws': teamDraws[t.id] ?? 0,
          'losses': teamLosses[t.id] ?? 0,
          'gf': gf,
          'ga': ga,
          'gd': gf - ga,
          'points': teamPoints[t.id] ?? 0,
        };
      }).toList();

      standingsList.sort((a, b) {
        final p = (b['points'] as int).compareTo(a['points'] as int);
        if (p != 0) return p;
        final gd = (b['gd'] as int).compareTo(a['gd'] as int);
        if (gd != 0) return gd;
        return (b['gf'] as int).compareTo(a['gf'] as int);
      });

      groupPredStandings[group] = standingsList;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: service.groupIds.length,
          itemBuilder: (context, index) {
            final group = service.groupIds[index];
            final standings = groupPredStandings[group] ?? [];
            final hasPredictions = standings.any((s) => (s['played'] as int) > 0);

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.15),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.sports_rounded, color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Text('المجموعة $group', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green)),
                        if (!hasPredictions) ...[
                          const Spacer(),
                          Text('لا توجد توقعات', style: TextStyle(fontSize: 12, color: Colors.green.withOpacity(0.6))),
                        ],
                      ],
                    ),
                  ),
                  if (hasPredictions)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5)),
                        columns: const [
                          DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          DataColumn(label: Text('الفريق', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          DataColumn(label: Text('ل', style: TextStyle(fontSize: 12))),
                          DataColumn(label: Text('ف', style: TextStyle(fontSize: 12))),
                          DataColumn(label: Text('ت', style: TextStyle(fontSize: 12))),
                          DataColumn(label: Text('خ', style: TextStyle(fontSize: 12))),
                          DataColumn(label: Text('له', style: TextStyle(fontSize: 12))),
                          DataColumn(label: Text('ع', style: TextStyle(fontSize: 12))),
                          DataColumn(label: Text('ف.أ', style: TextStyle(fontSize: 12))),
                          DataColumn(label: Text('ن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        ],
                        rows: standings.asMap().entries.map((entry) {
                          final i = entry.key;
                          final s = entry.value;
                          final team = s['team'] as Team;
                          final isQualified = i < 2;
                          return DataRow(
                            color: WidgetStateProperty.all(isQualified ? Colors.green.withOpacity(0.08) : null),
                            cells: [
                              DataCell(Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isQualified ? Colors.green : null))),
                              DataCell(SizedBox(width: 130, child: Row(children: [
                                Text(team.flag, style: const TextStyle(fontSize: 16)),
                                const SizedBox(width: 6),
                                Expanded(child: Text(team.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: isQualified ? FontWeight.bold : FontWeight.normal, color: isQualified ? Colors.green : null, fontSize: 13))),
                              ]))),
                              DataCell(Text('${s['played']}', style: const TextStyle(fontSize: 13))),
                              DataCell(Text('${s['wins']}', style: const TextStyle(fontSize: 13))),
                              DataCell(Text('${s['draws']}', style: const TextStyle(fontSize: 13))),
                              DataCell(Text('${s['losses']}', style: const TextStyle(fontSize: 13))),
                              DataCell(Text('${s['gf']}', style: const TextStyle(fontSize: 13))),
                              DataCell(Text('${s['ga']}', style: const TextStyle(fontSize: 13))),
                              DataCell(Text('${s['gd']}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: (s['gd'] as int) > 0 ? Colors.green : (s['gd'] as int) < 0 ? Colors.red : null))),
                              DataCell(Text('${s['points']}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 13))),
                            ],
                          );
                        }).toList(),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text('أضف توقعاتك في تبويب "توقعاتي"', style: TextStyle(color: cs.onSurface.withOpacity(0.5)))),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCorrectResultsTab(TournamentService service, ColorScheme cs) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: service.groupIds.length,
          itemBuilder: (context, index) {
            final group = service.groupIds[index];
            final standings = service.standingsForGroup(group);
            return _buildGroupTable(group, standings, service, cs, isSimulation: false);
          },
        ),
      ),
    );
  }

  Widget _buildGroupTable(String group, List standings, TournamentService service, ColorScheme cs, {required bool isSimulation}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSimulation ? Colors.blue.withOpacity(0.15) : Theme.of(context).colorScheme.primaryContainer.withOpacity(0.4),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(isSimulation ? Icons.sports_soccer_rounded : Icons.check_circle_rounded, color: isSimulation ? Colors.blue : Theme.of(context).colorScheme.onPrimaryContainer, size: 20),
                const SizedBox(width: 8),
                Text('المجموعة $group', style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16,
                  color: isSimulation ? Colors.blue : Theme.of(context).colorScheme.onPrimaryContainer,
                )),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5)),
              columns: const [
                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                DataColumn(label: Text('الفريق', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                DataColumn(label: Text('ل', style: TextStyle(fontSize: 12))),
                DataColumn(label: Text('ف', style: TextStyle(fontSize: 12))),
                DataColumn(label: Text('ت', style: TextStyle(fontSize: 12))),
                DataColumn(label: Text('خ', style: TextStyle(fontSize: 12))),
                DataColumn(label: Text('له', style: TextStyle(fontSize: 12))),
                DataColumn(label: Text('ع', style: TextStyle(fontSize: 12))),
                DataColumn(label: Text('ف.أ', style: TextStyle(fontSize: 12))),
                DataColumn(label: Text('ن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
              ],
              rows: standings.asMap().entries.map((entry) {
                final i = entry.key;
                final s = entry.value;
                final team = s is GroupStanding ? service.teamById(s.teamId) : (s['team'] as Team);
                final isQualified = i < 2;
                final played = s is GroupStanding ? s.played : s['played'];
                final wins = s is GroupStanding ? s.wins : s['wins'];
                final draws = s is GroupStanding ? s.draws : s['draws'];
                final losses = s is GroupStanding ? s.losses : s['losses'];
                final gf = s is GroupStanding ? s.goalsFor : s['gf'];
                final ga = s is GroupStanding ? s.goalsAgainst : s['ga'];
                final gd = s is GroupStanding ? s.goalDifference : s['gd'];
                final points = s is GroupStanding ? s.points : s['points'];

                return DataRow(
                  color: WidgetStateProperty.all(isQualified ? Colors.green.withOpacity(0.08) : null),
                  cells: [
                    DataCell(Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isQualified ? Colors.green : null))),
                    DataCell(SizedBox(width: 130, child: Row(children: [
                      Text(team.flag, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(team.name, overflow: TextOverflow.ellipsis, style: TextStyle(
                        fontWeight: isQualified ? FontWeight.bold : FontWeight.normal,
                        color: isQualified ? Colors.green : null,
                        fontSize: 13,
                      ))),
                    ]))),
                    DataCell(Text('$played', style: const TextStyle(fontSize: 13))),
                    DataCell(Text('$wins', style: const TextStyle(fontSize: 13))),
                    DataCell(Text('$draws', style: const TextStyle(fontSize: 13))),
                    DataCell(Text('$losses', style: const TextStyle(fontSize: 13))),
                    DataCell(Text('$gf', style: const TextStyle(fontSize: 13))),
                    DataCell(Text('$ga', style: const TextStyle(fontSize: 13))),
                    DataCell(Text('$gd', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: gd > 0 ? Colors.green : gd < 0 ? Colors.red : null))),
                    DataCell(Text('$points', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 13))),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}