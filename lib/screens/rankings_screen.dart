import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math';

import '../data/rankings_data.dart';
import '../data/teams_data.dart';
import '../services/tournament_service.dart';

class RankingsScreen extends StatefulWidget {
  const RankingsScreen({super.key});

  @override
  State<RankingsScreen> createState() => _RankingsScreenState();
}

class _RankingsScreenState extends State<RankingsScreen> {
  String _searchQuery = '';
  String _selectedConfederation = 'الكل';
  bool _simMode = false;
  List<Map<String, dynamic>>? _simResults;

  static const _confederations = ['الكل', 'UEFA', 'CONMEBOL', 'CONCACAF', 'CAF', 'AFC', 'OFC'];
  static const _confedNames = {
    'UEFA': 'أوروبا', 'CONMEBOL': 'أمريكا الجنوبية', 'CONCACAF': 'أمريكا الشمالية',
    'CAF': 'أفريقيا', 'AFC': 'آسيا', 'OFC': 'أوقيانوسيا',
  };

  List<Map<String, dynamic>> get _filteredTeams {
    return RankingsData.allTeams.where((t) {
      final matchSearch = _searchQuery.isEmpty || (t['name'] as String).contains(_searchQuery);
      final matchConf = _selectedConfederation == 'الكل' || t['confederation'] == _selectedConfederation;
      return matchSearch && matchConf;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final teams = _filteredTeams;

    return Scaffold(
      appBar: AppBar(
        title: const Text('التصنيف العالمي'),
        actions: [
          IconButton(
            icon: Icon(_simMode ? Icons.close : Icons.auto_awesome_rounded),
            tooltip: _simMode ? 'إغلاق المحاكاة' : 'محاكاة حسب التصنيف',
            onPressed: () {
              setState(() {
                _simMode = !_simMode;
                _simResults = null;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن منتخب...',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withOpacity(0.3),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _confederations.length,
              itemBuilder: (context, index) {
                final conf = _confederations[index];
                final selected = conf == _selectedConfederation;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(conf == 'الكل' ? 'الكل' : (_confedNames[conf] ?? conf), style: TextStyle(fontSize: 12, color: selected ? cs.onPrimary : cs.onSurface)),
                    selected: selected,
                    selectedColor: cs.primary,
                    onSelected: (_) => setState(() => _selectedConfederation = conf),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              },
            ),
          ),
          if (_simMode) _buildSimBar(cs),
          Expanded(
            child: _simResults != null
                ? _buildSimResults(cs)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: teams.length,
                    itemBuilder: (context, index) {
                      final t = teams[index];
                      return _rankTile(t, index, cs);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimBar(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, color: cs.onPrimaryContainer, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text('محاكاة مباريات ودية بناءً على التصنيف', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer, fontSize: 13))),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _runSimulation,
            child: const Text('ابدأ'),
          ),
        ],
      ),
    );
  }

  void _runSimulation() {
    final random = Random();
    final results = <Map<String, dynamic>>[];

    final top48 = RankingsData.allTeams.take(48).toList();
    for (var i = 0; i < top48.length; i += 2) {
      if (i + 1 >= top48.length) break;
      final teamA = top48[i];
      final teamB = top48[i + 1];
      final rankA = teamA['rank'] as int;
      final rankB = teamB['rank'] as int;

      final strengthA = 1.0 / rankA;
      final strengthB = 1.0 / rankB;
      final total = strengthA + strengthB;
      final probA = strengthA / total;

      final scoreA = _simulateScore(random, probA);
      final scoreB = _simulateScore(random, 1 - probA);

      String? winner;
      if (scoreA > scoreB) winner = teamA['name'];
      else if (scoreB > scoreA) winner = teamB['name'];
      else {
        winner = random.nextBool() ? teamA['name'] : teamB['name'];
      }

      results.add({
        'teamA': teamA, 'teamB': teamB,
        'scoreA': scoreA, 'scoreB': scoreB,
        'winner': winner,
      });
    }

    setState(() => _simResults = results);
  }

  int _simulateScore(Random random, double winProb) {
    final r = random.nextDouble();
    if (r < winProb * 0.3) return 3;
    if (r < winProb * 0.6) return 2;
    if (r < winProb * 0.85) return 1;
    return 0;
  }

  Widget _buildSimResults(ColorScheme cs) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _simResults!.length,
      itemBuilder: (context, index) {
        final m = _simResults![index];
        final tA = m['teamA'] as Map<String, dynamic>;
        final tB = m['teamB'] as Map<String, dynamic>;
        final sA = m['scoreA'] as int;
        final sB = m['scoreB'] as int;
        final winner = m['winner'] as String;
        final aWin = winner == tA['name'];
        final bWin = winner == tB['name'];

        return Card(
          margin: const EdgeInsets.only(bottom: 6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Flexible(child: Text(tA['name'], textAlign: TextAlign.end, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: aWin ? FontWeight.bold : null, color: aWin ? cs.primary : null))),
                  const SizedBox(width: 6),
                  Text(tA['flag'], style: const TextStyle(fontSize: 18)),
                ])),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(8)),
                  child: Text('$sA - $sB', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                ),
                Expanded(child: Row(children: [
                  Text(tB['flag'], style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Flexible(child: Text(tB['name'], overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: bWin ? FontWeight.bold : null, color: bWin ? cs.primary : null))),
                ])),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _rankTile(Map<String, dynamic> team, int index, ColorScheme cs) {
    final rank = team['rank'] as int;
    final name = team['name'] as String;
    final flag = team['flag'] as String;
    final conf = team['confederation'] as String;
    final confName = _confedNames[conf] ?? conf;

    Color rankColor;
    if (rank <= 10) rankColor = Colors.amber;
    else if (rank <= 20) rankColor = Colors.grey;
    else if (rank <= 50) rankColor = Colors.brown;
    else rankColor = cs.onSurface.withOpacity(0.4);

    final teamInfo = TeamsData.groups.values.expand((g) => g).where((t) => t['name'] == name).isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        dense: true,
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: rankColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
          child: Center(child: Text('$rank', style: TextStyle(fontWeight: FontWeight.bold, color: rankColor, fontSize: rank <= 99 ? 14 : 12))),
        ),
        title: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(child: Text(name, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: teamInfo ? cs.primary : null))),
          ],
        ),
        subtitle: Text(confName, style: TextStyle(fontSize: 11, color: cs.onSurface.withOpacity(0.5))),
        trailing: teamInfo
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: cs.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                child: Text('في البطولة', style: TextStyle(fontSize: 10, color: cs.primary, fontWeight: FontWeight.bold)),
              )
            : null,
      ),
    );
  }
}
