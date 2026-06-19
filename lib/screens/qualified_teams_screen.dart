import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tournament_service.dart';
import '../services/prediction_service.dart';
import '../services/auth_service.dart';
import '../data/teams_data.dart';

class QualifiedTeamsScreen extends StatefulWidget {
  const QualifiedTeamsScreen({super.key});

  @override
  State<QualifiedTeamsScreen> createState() => _QualifiedTeamsScreenState();
}

class _QualifiedTeamsScreenState extends State<QualifiedTeamsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المنتخبات المتأهلة'),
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
          _SimQualifiedTab(),
          _PredQualifiedTab(),
          _RealQualifiedTab(),
        ],
      ),
    );
  }
}

// ==================== SIMULATION TAB ====================
class _SimQualifiedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final cs = Theme.of(context).colorScheme;

    if (!service.simGroupCompleted) {
      return _emptyState(Icons.lock_rounded, 'أكمل دور المجموعات أولًا', 'اضغط "محاكاة دور المجموعات" من الشاشة الرئيسية', cs);
    }

    return _buildQualifiedList(
      context: context,
      getStandings: (group) => service.simStandingsForGroup(group),
      getQualified: () => service.simKnockoutQualifiedTeams,
      cs: cs,
    );
  }
}

// ==================== PREDICTIONS TAB ====================
class _PredQualifiedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final pred = context.watch<PredictionService>();
    final auth = context.watch<AuthService>();
    final cs = Theme.of(context).colorScheme;

    if (auth.username == null) {
      return _emptyState(Icons.person_outline_rounded, 'سجل دخولك أولاً', 'أدخل اسمك لحفظ توقعاتك', cs);
    }

    return _buildPredQualified(context, service, pred, cs);
  }
}

// ==================== CORRECT RESULTS TAB ====================
class _RealQualifiedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final cs = Theme.of(context).colorScheme;

    if (!service.groupStageCompleted) {
      final p = service.totalGroupMatches > 0 ? service.totalPlayedMatches / service.totalGroupMatches : 0.0;
      return _emptyState(Icons.lock_outline_rounded, 'لم تكتمل مباريات دور المجموعات بعد', '${service.totalPlayedMatches} / ${service.totalGroupMatches} مباراة مكتملة', cs, progress: p);
    }

    return _buildQualifiedList(
      context: context,
      getStandings: (group) => service.standingsForGroup(group),
      getQualified: () => service.qualifiedTeams.map((t) => t.id).toList(),
      cs: cs,
    );
  }
}

// ==================== SHARED BUILDERS ====================

Widget _buildQualifiedList({
  required BuildContext context,
  required dynamic Function(String group) getStandings,
  required List<String> Function() getQualified,
  required ColorScheme cs,
}) {
  final qualified = getQualified();
  final qualifiedSet = qualified.toSet();

  return ListView.builder(
    padding: const EdgeInsets.all(12),
    itemCount: 12 + 2,
    itemBuilder: (context, index) {
      if (index == 12) return const SizedBox(height: 8);

      if (index == 13) {
        final best3rdIds = _getBestThirdIds(getStandings, qualifiedSet);
        if (best3rdIds.isEmpty) return const SizedBox.shrink();
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.star_rounded, color: cs.tertiary, size: 20),
                    const SizedBox(width: 8),
                    Text('أفضل 8 ثوالث', style: TextStyle(fontWeight: FontWeight.bold, color: cs.tertiary, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: best3rdIds.map((teamId) {
                    final team = _teamById(teamId);
                    return Chip(
                      avatar: Text(team['flag'] ?? '🏳️', style: const TextStyle(fontSize: 16)),
                      label: Text(team['name'] ?? teamId, style: const TextStyle(fontSize: 12)),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      }

      final group = String.fromCharCode(65 + index);
      final standings = getStandings(group);
      final qualifiedInGroup = <MapEntry<int, Map<String, String>>>[];

      for (var i = 0; i < standings.length && i < 3; i++) {
        final s = standings[i];
        if (qualifiedSet.contains(s.teamId)) {
          final team = _teamById(s.teamId);
          qualifiedInGroup.add(MapEntry(i + 1, team));
        }
      }

      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('المجموعة $group', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                  ),
                  const SizedBox(width: 8),
                  Text('${qualifiedInGroup.length} متأهل', style: TextStyle(color: cs.onSurface.withOpacity(0.6), fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              if (qualifiedInGroup.isEmpty)
                Text('لا يوجد متأهلين بعد', style: TextStyle(color: cs.onSurface.withOpacity(0.4)))
              else
                ...qualifiedInGroup.map((entry) {
                  final pos = entry.key;
                  final team = entry.value;
                  final posLabel = pos == 1 ? 'أول' : pos == 2 ? 'ثاني' : 'ثالث';
                  final posColor = pos == 1 ? Colors.amber : pos == 2 ? Colors.grey : Colors.brown;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(color: posColor.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                          child: Center(child: Text('$pos', style: TextStyle(fontWeight: FontWeight.bold, color: posColor, fontSize: 12))),
                        ),
                        const SizedBox(width: 8),
                        Text(team['flag'] ?? '🏳️', style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(team['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w500))),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: posColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                          child: Text(posLabel, style: TextStyle(fontSize: 11, color: posColor, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildPredQualified(BuildContext context, TournamentService service, PredictionService pred, ColorScheme cs) {
  final qualifiedSet = <String>{};
  final thirds = <MapEntry<String, int>>{};

  for (final group in service.groupIds) {
    final matches = service.matchesForGroup(group);
    final teams = service.teamsInGroup(group);
    if (teams.length < 4) continue;

    final pts = <String, int>{};
    final gd = <String, int>{};
    final gf = <String, int>{};
    for (final t in teams) { pts[t.id] = 0; gd[t.id] = 0; gf[t.id] = 0; }

    int pc = 0;
    for (final m in matches) {
      final p = pred.predictions[m.id];
      if (p == null) continue;
      final pA = (p['home'] as num?)?.toInt() ?? -1;
      final pB = (p['away'] as num?)?.toInt() ?? -1;
      if (pA < 0 || pB < 0) continue;
      pc++;
      gd[m.teamAId] = (gd[m.teamAId] ?? 0) + (pA - pB);
      gd[m.teamBId] = (gd[m.teamBId] ?? 0) + (pB - pA);
      gf[m.teamAId] = (gf[m.teamAId] ?? 0) + pA;
      gf[m.teamBId] = (gf[m.teamBId] ?? 0) + pB;
      if (pA > pB) { pts[m.teamAId] = (pts[m.teamAId] ?? 0) + 3; }
      else if (pA < pB) { pts[m.teamBId] = (pts[m.teamBId] ?? 0) + 3; }
      else { pts[m.teamAId] = (pts[m.teamAId] ?? 0) + 1; pts[m.teamBId] = (pts[m.teamBId] ?? 0) + 1; }
    }
    if (pc < 2) continue;

    final sorted = teams.toList()..sort((a, b) {
      final p2 = (pts[b.id] ?? 0).compareTo(pts[a.id] ?? 0);
      if (p2 != 0) return p2;
      final g = (gd[b.id] ?? 0).compareTo(gd[a.id] ?? 0);
      if (g != 0) return g;
      return (gf[b.id] ?? 0).compareTo(gf[a.id] ?? 0);
    });

    if (sorted.isNotEmpty) qualifiedSet.add(sorted[0].id);
    if (sorted.length > 1) qualifiedSet.add(sorted[1].id);
    if (sorted.length > 2) thirds.add(MapEntry(sorted[2].id, pts[sorted[2].id] ?? 0));
  }

  final sortedThirds = thirds.toList()..sort((a, b) => b.value.compareTo(a.value));
  final bestThirdIds = sortedThirds.take(8).map((e) => e.key).toList();
  for (final id in bestThirdIds) {
    qualifiedSet.add(id);
  }

  if (qualifiedSet.isEmpty) {
    return _emptyState(Icons.sports_rounded, 'لا توجد توقعات كافية', 'أضف توقعاتك لمباريات دور المجموعات أولاً', cs);
  }

  return _buildQualifiedList(
    context: context,
    getStandings: (group) {
      final teams = service.teamsInGroup(group);
      final pts = <String, int>{};
      final gd = <String, int>{};
      final gf = <String, int>{};
      for (final t in teams) { pts[t.id] = 0; gd[t.id] = 0; gf[t.id] = 0; }
      for (final m in service.matchesForGroup(group)) {
        final p = pred.predictions[m.id];
        if (p == null) continue;
        final pA = (p['home'] as num?)?.toInt() ?? -1;
        final pB = (p['away'] as num?)?.toInt() ?? -1;
        if (pA < 0 || pB < 0) continue;
        gd[m.teamAId] = (gd[m.teamAId] ?? 0) + (pA - pB);
        gd[m.teamBId] = (gd[m.teamBId] ?? 0) + (pB - pA);
        gf[m.teamAId] = (gf[m.teamAId] ?? 0) + pA;
        gf[m.teamBId] = (gf[m.teamBId] ?? 0) + pB;
        if (pA > pB) { pts[m.teamAId] = (pts[m.teamAId] ?? 0) + 3; }
        else if (pA < pB) { pts[m.teamBId] = (pts[m.teamBId] ?? 0) + 3; }
        else { pts[m.teamAId] = (pts[m.teamAId] ?? 0) + 1; pts[m.teamBId] = (pts[m.teamBId] ?? 0) + 1; }
      }
      final sorted = teams.toList()..sort((a, b) {
        final p2 = (pts[b.id] ?? 0).compareTo(pts[a.id] ?? 0);
        if (p2 != 0) return p2;
        final g = (gd[b.id] ?? 0).compareTo(gd[a.id] ?? 0);
        if (g != 0) return g;
        return (gf[b.id] ?? 0).compareTo(gf[a.id] ?? 0);
      });
      return sorted.map((t) {
        return _FakeStanding(t.id, pts[t.id] ?? 0, gd[t.id] ?? 0, gf[t.id] ?? 0);
      }).toList();
    },
    getQualified: () => qualifiedSet.toList(),
    cs: cs,
  );
}

class _FakeStanding {
  final String teamId;
  final int points;
  final int goalDiff;
  final int goalsFor;
  _FakeStanding(this.teamId, this.points, this.goalDiff, this.goalsFor);
}

List<String> _getBestThirdIds(dynamic Function(String) getStandings, Set<String> qualifiedSet) {
  final thirds = <MapEntry<String, dynamic>>[];

  for (final group in ['A','B','C','D','E','F','G','H','I','J','K','L']) {
    final standings = getStandings(group);
    if (standings.length < 3) continue;
    final third = standings[2];
    if (qualifiedSet.contains(third.teamId)) {
      thirds.add(MapEntry(third.teamId, third));
    }
  }

  thirds.sort((a, b) {
    final pa = a.value.points.compareTo(b.value.points);
    if (pa != 0) return pa;
    final ga = a.value.goalDifference.compareTo(b.value.goalDifference);
    if (ga != 0) return ga;
    return a.value.goalsFor.compareTo(b.value.goalsFor);
  });

  return thirds.take(8).map((e) => e.key).toList();
}

Map<String, String> _teamById(String id) {
  for (final group in ['A','B','C','D','E','F','G','H','I','J','K','L']) {
    final teams = TeamsData.groups[group] ?? [];
    for (var i = 0; i < teams.length; i++) {
      final gid = '$group${i + 1}';
      if (gid == id) return teams[i];
    }
  }
  return {'name': id, 'flag': '🏳️'};
}

Widget _emptyState(IconData icon, String title, String subtitle, ColorScheme cs, {double? progress}) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: cs.onSurface.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurface.withOpacity(0.6))),
          if (progress != null) ...[
            const SizedBox(height: 16),
            SizedBox(width: 200, child: LinearProgressIndicator(value: progress, minHeight: 6)),
          ],
        ],
      ),
    ),
  );
}
