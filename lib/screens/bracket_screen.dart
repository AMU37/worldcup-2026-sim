import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tournament_service.dart';
import '../services/prediction_service.dart';
import '../services/auth_service.dart';
import '../models/match_model.dart';
import '../models/team.dart';
import '../widgets/score_dialog.dart';

class BracketScreen extends StatefulWidget {
  const BracketScreen({super.key});

  @override
  State<BracketScreen> createState() => _BracketScreenState();
}

class _BracketScreenState extends State<BracketScreen> with SingleTickerProviderStateMixin {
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
      pred.loadAllUsersPredictions();
    });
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
        title: const Text('الأدوار الإقصائية'),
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
          _TabSimulation(),
          _TabPredictions(),
          _TabCorrectResults(),
        ],
      ),
    );
  }
}

class _TabSimulation extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final cs = Theme.of(context).colorScheme;

    if (!service.simGroupCompleted) {
      return _emptyState(Icons.lock_rounded, 'أكمل دور المجموعات أولًا', 'اضغط "محاكاة دور المجموعات" من الشاشة الرئيسية', cs);
    }

    final rounds = _allRounds();
    final simStage = service.simKnockoutStage;

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: rounds.length + (service.simChampion != null ? 2 : 1),
      itemBuilder: (context, index) {
        if (index == rounds.length) return const SizedBox(height: 8);
        if (index == rounds.length + 1) {
          final champ = service.simChampion!;
          return _champCard(champ, 'البطل (محاكاة)', cs);
        }
        final r = rounds[index];
        final matches = service.simMatchesForStage(r.$1);
        final isCur = simStage == r.$1;
        final done = matches.isNotEmpty && matches.every((m) => service.isSimKnockoutPlayed(m.id));
        return _roundCard(r, matches, isCur, done, matches.isEmpty, cs, service: service, isSim: true);
      },
    );
  }
}

class _TabPredictions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final pred = context.watch<PredictionService>();
    final auth = context.watch<AuthService>();
    final cs = Theme.of(context).colorScheme;

    if (auth.username == null) {
      return _emptyState(Icons.person_outline_rounded, 'سجل دخولك أولاً', 'أدخل اسمك لحفظ توقعاتك', cs);
    }

    final bracket = _buildPredBracket(service, pred);
    if (bracket.isEmpty) {
      return _emptyState(Icons.sports_rounded, 'لا توجد توقعات كافية', 'أضف توقعاتك لمباريات دور المجموعات أولاً', cs);
    }

    final rounds = _allRounds();
    final champId = bracket['final'] != null && bracket['final']!.isNotEmpty
        ? _predWinner(bracket['final']!.first, pred) : null;
    final champ = champId != null ? service.teamById(champId) : null;

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: rounds.length + (champ != null ? 2 : 1),
      itemBuilder: (context, index) {
        if (index == rounds.length) return const SizedBox(height: 8);
        if (index == rounds.length + 1) return _champCard(champ!, 'البطل المتوقع', cs);
        final r = rounds[index];
        final matches = bracket[r.$1] ?? [];
        final done = matches.isNotEmpty && matches.every((m) => m.played);
        return _roundCard(r, matches, false, done, false, cs, service: service, isPred: true, onSavePred: (matchId, home, away) async {
          if (auth.username != null) {
            await pred.savePrediction(auth.username!, matchId, home, away);
          }
        }, predictions: pred.predictions);
      },
    );
  }
}

class _TabCorrectResults extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = context.watch<TournamentService>();
    final cs = Theme.of(context).colorScheme;

    if (!service.groupStageCompleted) {
      final p = service.totalGroupMatches > 0 ? service.totalPlayedMatches / service.totalGroupMatches : 0.0;
      return _emptyState(Icons.lock_outline_rounded, 'لم تكتمل مباريات دور المجموعات بعد', '${service.totalPlayedMatches} / ${service.totalGroupMatches} مباراة مكتملة', cs, progress: p);
    }

    final rounds = _allRounds();
    final anyMatch = rounds.any((r) => service.matchesForStage(r.$1).isNotEmpty);
    if (!anyMatch) {
      return _emptyState(Icons.hourglass_empty_rounded, 'لم يتم إنشاء الأدوار الإقصائية بعد', 'اضغط "الانتقال للمرحلة التالية" من الشاشة الرئيسية', cs);
    }

    final curStage = service.currentStage;
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: rounds.length + (service.championTeam() != null ? 2 : 1),
      itemBuilder: (context, index) {
        if (index == rounds.length) return const SizedBox(height: 8);
        if (index == rounds.length + 1) return _champCard(service.championTeam()!, 'البطل', cs);
        final r = rounds[index];
        final matches = service.matchesForStage(r.$1);
        final isCur = curStage == r.$1;
        final done = matches.isNotEmpty && matches.every((m) => m.played);
        return _roundCard(r, matches, isCur, done, matches.isEmpty, cs, service: service);
      },
    );
  }
}

// ==================== Helpers ====================

List<(String, String, IconData)> _allRounds() => const [
  ('r32', 'دور الـ32', Icons.sports_soccer_rounded),
  ('r16', 'دور الـ16', Icons.sports_handball_rounded),
  ('qf', 'ربع النهائي', Icons.emoji_events_rounded),
  ('sf', 'نصف النهائي', Icons.military_tech_rounded),
  ('third', 'مباراة المركز الثالث', Icons.emoji_events_outlined),
  ('final', 'النهائي', Icons.stars_rounded),
];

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

Widget _champCard(Team champ, String label, ColorScheme cs) {
  return Card(
    color: cs.primaryContainer,
    margin: const EdgeInsets.only(top: 8),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 16),
          Text(champ.flag, style: const TextStyle(fontSize: 36)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 14, color: cs.onPrimaryContainer.withOpacity(0.7))),
                Text(champ.name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _roundCard(
  (String, String, IconData) round, List<MatchModel> matches, bool isCur, bool done, bool locked, ColorScheme cs, {
  required TournamentService service, bool isSim = false, bool isPred = false,
  Function(String matchId, int home, int away)? onSavePred,
  Map<String, Map<String, int>>? predictions,
}) {
  final hdrColor = isPred
      ? Colors.green.withOpacity(0.15)
      : isSim
          ? Colors.purple.withOpacity(0.1)
          : isCur
              ? cs.primaryContainer
              : done
                  ? cs.secondaryContainer
                  : cs.surfaceContainerHighest.withOpacity(0.5);

  final iconCol = isPred
      ? Colors.green
      : isSim
          ? Colors.purple
          : isCur
              ? cs.onPrimaryContainer
              : done
                  ? cs.onSecondaryContainer
                  : cs.onSurface.withOpacity(0.6);

  return Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: hdrColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              Icon(round.$3, size: 20, color: iconCol),
              const SizedBox(width: 10),
              Expanded(child: Text(round.$2, style: TextStyle(fontWeight: FontWeight.bold, color: iconCol, fontSize: 16))),
              if (done)
                Icon(Icons.check_circle_rounded, color: cs.secondary, size: 20)
              else if (isCur)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(12)),
                  child: Text('جاري', style: TextStyle(color: cs.onPrimary, fontSize: 12)),
                )
              else if (locked)
                Icon(Icons.lock_outline_rounded, color: cs.onSurface.withOpacity(0.3), size: 20),
            ],
          ),
        ),
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.hourglass_empty_rounded, size: 16),
                SizedBox(width: 8),
                Text('لم يتم إنشاؤه بعد'),
              ],
            ),
          )
        else
          for (final m in matches)
            _matchTile(m, service, cs, isSim, onSavePred: onSavePred, predictions: predictions),
      ],
    ),
  );
}

Widget _matchTile(MatchModel m, TournamentService service, ColorScheme cs, bool isSim, {Function(String matchId, int home, int away)? onSavePred, Map<String, Map<String, int>>? predictions}) {
  final tA = service.teamById(m.teamAId);
  final tB = service.teamById(m.teamBId);

  bool played;
  int? sA, sB;
  String? winId;
  bool isPredMatch = m.id.startsWith('pred-');

  if (isSim) {
    played = service.isSimKnockoutPlayed(m.id);
    sA = service.simKnockoutScoreA(m.id);
    sB = service.simKnockoutScoreB(m.id);
  } else if (isPredMatch) {
    final p = predictions?[m.id];
    if (p != null) {
      sA = p['home'];
      sB = p['away'];
      played = sA != null && sB != null;
    } else {
      played = false;
      sA = null;
      sB = null;
    }
  } else {
    played = m.played;
    sA = m.scoreA;
    sB = m.scoreB;
    winId = m.winnerTeamId;
  }

  if (isSim && played && sA != null && sB != null) {
    winId = sA > sB ? m.teamAId : (sB > sA ? m.teamBId : null);
  }

  final aWin = played && winId == m.teamAId;
  final bWin = played && winId == m.teamBId;

  return ListTile(
    dense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    title: Row(
      children: [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(child: Text(tA.name, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: aWin ? FontWeight.bold : null, color: aWin ? cs.primary : null, fontSize: 13))),
              const SizedBox(width: 6),
              Text(tA.flag, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: played ? cs.primaryContainer : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
          child: Text(played && sA != null && sB != null ? '$sA - $sB' : 'vs', style: TextStyle(fontWeight: FontWeight.bold, color: played ? cs.onPrimaryContainer : cs.onSurface.withOpacity(0.5))),
        ),
        Expanded(
          child: Row(
            children: [
              Text(tB.flag, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Flexible(child: Text(tB.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: bWin ? FontWeight.bold : null, color: bWin ? cs.primary : null, fontSize: 13))),
            ],
          ),
        ),
      ],
    ),
    trailing: !played && !isSim
        ? Builder(
            builder: (ctx) => IconButton(
              onPressed: () async {
                final result = await showDialog<List<int>>(
                  context: ctx,
                  builder: (_) => ScoreDialog(title: isPredMatch ? 'توقعك' : 'إدخال النتيجة', homeTeam: tA.name, awayTeam: tB.name, initialHome: sA ?? 0, initialAway: sB ?? 0),
                );
                if (result != null) {
                  if (isPredMatch && onSavePred != null) {
                    onSavePred(m.id, result[0], result[1]);
                  } else {
                    service.setKnockoutMatchScore(m.id, result[0], result[1]);
                  }
                }
              },
              icon: Icon(Icons.edit_calendar_rounded, color: cs.primary, size: 20),
            ),
          )
        : null,
  );
}

// ==================== Predictions helpers ====================

Map<String, List<MatchModel>> _buildPredBracket(TournamentService service, PredictionService pred) {
  final bracket = <String, List<MatchModel>>{};
  final firstPlaces = <String>[];
  final secondPlaces = <String>[];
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
      final gfCmp = (gf[b.id] ?? 0).compareTo(gf[a.id] ?? 0);
      if (gfCmp != 0) return gfCmp;
      final gaA = (gf[a.id] ?? 0) - (gd[a.id] ?? 0);
      final gaB = (gf[b.id] ?? 0) - (gd[b.id] ?? 0);
      return gaB.compareTo(gaA);
    });
    if (sorted.length >= 2) {
      firstPlaces.add(sorted[0].id);
      secondPlaces.add(sorted[1].id);
    }
    if (sorted.length >= 3) {
      thirds.add(MapEntry(sorted[2].id, pts[sorted[2].id] ?? 0));
    }
  }
  if (firstPlaces.length < 12) return bracket;

  final sortedThirds = thirds.toList()..sort((a, b) => b.value.compareTo(a.value));
  final bestThirdIds = sortedThirds.take(8).map((e) => e.key).toList();

  final qualified = [...firstPlaces, ...secondPlaces, ...bestThirdIds];
  if (qualified.length < 32) return bracket;

  bracket['r32'] = _mkPred('pred-r32', 'r32', 'دور الـ32', qualified, DateTime(2026, 6, 28));

  if (!_areAllPredicted(bracket['r32']!, pred)) return bracket;
  final w32 = bracket['r32']!.map((m) => _predWinner(m, pred)).toList();

  bracket['r16'] = _mkPred('pred-r16', 'r16', 'دور الـ16', w32, DateTime(2026, 7, 4));
  if (!_areAllPredicted(bracket['r16']!, pred)) return bracket;
  final w16 = bracket['r16']!.map((m) => _predWinner(m, pred)).toList();

  bracket['qf'] = _mkPred('pred-qf', 'qf', 'ربع النهائي', w16, DateTime(2026, 7, 9));
  if (!_areAllPredicted(bracket['qf']!, pred)) return bracket;
  final wqf = bracket['qf']!.map((m) => _predWinner(m, pred)).toList();

  bracket['sf'] = _mkPred('pred-sf', 'sf', 'نصف النهائي', wqf, DateTime(2026, 7, 14));
  if (!_areAllPredicted(bracket['sf']!, pred)) return bracket;
  final wsf = bracket['sf']!.map((m) => _predWinner(m, pred)).toList();

  final lsf = bracket['sf']!.map((m) { final w = _predWinner(m, pred); return w == m.teamAId ? m.teamBId : m.teamAId; }).toList();
  if (lsf.length >= 2) bracket['third'] = [MatchModel(id: 'pred-third', stage: 'third', label: 'مباراة المركز الثالث', teamAId: lsf[0], teamBId: lsf[1], matchDate: DateTime(2026, 7, 18))];
  if (wsf.length >= 2) bracket['final'] = [MatchModel(id: 'pred-final', stage: 'final', label: 'النهائي', teamAId: wsf[0], teamBId: wsf[1], matchDate: DateTime(2026, 7, 19))];
  return bracket;
}

bool _areAllPredicted(List<MatchModel> matches, PredictionService pred) {
  for (final m in matches) {
    final p = pred.predictions[m.id];
    if (p == null) return false;
    final pA = (p['home'] as num?)?.toInt() ?? -1;
    final pB = (p['away'] as num?)?.toInt() ?? -1;
    if (pA < 0 || pB < 0) return false;
  }
  return true;
}

List<MatchModel> _mkPred(String pfx, String stage, String label, List<String> teams, DateTime date) {
  final m = <MatchModel>[];
  for (var i = 0; i < teams.length - 1; i += 2) {
    m.add(MatchModel(id: '$pfx-${i ~/ 2 + 1}', stage: stage, label: label, teamAId: teams[i], teamBId: teams[i + 1], matchDate: date));
  }
  return m;
}

String _predWinner(MatchModel match, PredictionService pred) {
  final p = pred.predictions[match.id];
  if (p != null) {
    final pH = (p['home'] as num?)?.toInt() ?? 0;
    final pA = (p['away'] as num?)?.toInt() ?? 0;
    if (pH > pA) return match.teamAId;
    if (pA > pH) return match.teamBId;
  }
  return match.teamAId;
}
