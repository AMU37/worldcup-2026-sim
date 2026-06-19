import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/teams_data.dart';
import '../data/rankings_data.dart';
import '../models/group_standing.dart';
import '../models/match_model.dart';
import '../models/team.dart';

class TournamentService extends ChangeNotifier {
  final Map<String, Team> _teams = {};
  final Random _random = Random();

  // ===== REAL data (API / seeded) =====
  final Map<String, List<MatchModel>> _groupMatches = {};
  final Map<String, List<GroupStanding>> _groupStandings = {};
  final Map<String, List<MatchModel>> _knockoutMatches = {};
  String _currentStage = 'group';

  // ===== SIMULATION data (completely separate) =====
  final Map<String, List<int>> _simScores = {};
  final Map<String, List<int>> _simKnockoutScores = {};
  bool _simGroupCompleted = false;
  String _simKnockoutStage = 'group';
  final Map<String, List<GroupStanding>> _simGroupStandings = {};
  final Map<String, List<MatchModel>> _simKnockoutByStage = {};

  List<String> get groupIds => List.generate(12, (i) => String.fromCharCode(65 + i));
  String get currentStage => _currentStage;

  List<Team> teamsInGroup(String groupId) =>
      _teams.values.where((t) => t.group == groupId).toList();

  Team teamById(String id) => _teams[id] ?? Team(id: id, name: id, group: '', flag: '🏳️');

  String teamName(String id) => _teams[id]?.name ?? id;

  // ===== REAL match access =====
  List<MatchModel> matchesForGroup(String groupId) =>
      List.unmodifiable(_groupMatches[groupId] ?? const []);

  List<MatchModel> matchesForGroupSorted(String groupId) {
    final matches = List<MatchModel>.from(_groupMatches[groupId] ?? const []);
    matches.sort((a, b) => a.matchDate.compareTo(b.matchDate));
    return matches;
  }

  List<GroupStanding> standingsForGroup(String groupId) {
    final standings = _groupStandings[groupId] ?? [];
    final teamMap = {for (final t in teamsInGroup(groupId)) t.id: t};
    final sorted = List<GroupStanding>.from(standings);
    sorted.sort((a, b) {
      final p = b.points.compareTo(a.points);
      if (p != 0) return p;
      final gd = b.goalDifference.compareTo(a.goalDifference);
      if (gd != 0) return gd;
      final gf = b.goalsFor.compareTo(a.goalsFor);
      if (gf != 0) return gf;
      return teamMap[a.teamId]!.name.compareTo(teamMap[b.teamId]!.name);
    });
    return sorted;
  }

  List<MatchModel> matchesForStage(String stage) =>
      List.unmodifiable(_knockoutMatches[stage] ?? const []);

  int get playedGroupMatches => _groupMatches.values.expand((e) => e).where((m) => m.played).length;
  int get totalGroupMatches => 12 * 6;

  int get totalPlayedMatches =>
      _groupMatches.values.expand((e) => e).where((m) => m.played).length +
      _knockoutMatches.values.expand((e) => e).where((m) => m.played).length;

  int get totalMatches => totalGroupMatches + 32;

  bool get groupStageCompleted => _groupMatches.values.expand((e) => e).every((m) => m.played);

  MatchModel? findMatchById(String matchId) => _findMatch(matchId);

  MatchModel? _findMatch(String matchId) {
    for (final matches in _groupMatches.values) {
      for (final m in matches) {
        if (m.id == matchId) return m;
      }
    }
    for (final matches in _knockoutMatches.values) {
      for (final m in matches) {
        if (m.id == matchId) return m;
      }
    }
    return null;
  }

  // ===== SIMULATION access =====
  int? simScoreA(String matchId) => _simScores[matchId]?[0];
  int? simScoreB(String matchId) => _simScores[matchId]?[1];
  bool isSimulated(String matchId) => _simScores.containsKey(matchId);
  bool get simGroupCompleted => _simGroupCompleted;
  String get simKnockoutStage => _simKnockoutStage;

  List<GroupStanding> simStandingsForGroup(String groupId) {
    final standings = _simGroupStandings[groupId] ?? [];
    final teamMap = {for (final t in teamsInGroup(groupId)) t.id: t};
    final sorted = List<GroupStanding>.from(standings);
    sorted.sort((a, b) {
      final p = b.points.compareTo(a.points);
      if (p != 0) return p;
      final gd = b.goalDifference.compareTo(a.goalDifference);
      if (gd != 0) return gd;
      final gf = b.goalsFor.compareTo(a.goalsFor);
      if (gf != 0) return gf;
      return teamMap[a.teamId]!.name.compareTo(teamMap[b.teamId]!.name);
    });
    return sorted;
  }

  int? simKnockoutScoreA(String matchId) => _simKnockoutScores[matchId]?[0];
  int? simKnockoutScoreB(String matchId) => _simKnockoutScores[matchId]?[1];
  bool isSimKnockoutPlayed(String matchId) => _simKnockoutScores.containsKey(matchId);
  List<MatchModel> simMatchesForStage(String stage) {
    return List.unmodifiable(_simKnockoutByStage[stage] ?? const []);
  }

  List<MatchModel> get simKnockoutMatches {
    final all = <MatchModel>[];
    for (final matches in _simKnockoutByStage.values) {
      all.addAll(matches);
    }
    return List.unmodifiable(all);
  }

  Team? get simChampion {
    if (!_simGroupCompleted) return null;
    final finals = (_simKnockoutByStage['final'] ?? const []).where((m) => m.stage == 'final');
    if (finals.isEmpty) return null;
    final match = finals.first;
    if (!isSimKnockoutPlayed(match.id)) return null;
    final a = simKnockoutScoreA(match.id);
    final b = simKnockoutScoreB(match.id);
    if (a == null || b == null) return null;
    return teamById(a > b ? match.teamAId : match.teamBId);
  }

  List<String> get simKnockoutQualifiedTeams {
    if (!_simGroupCompleted) return [];
    final winners = <String>[];
    final runnersUp = <String>[];
    final thirds = <MapEntry<String, GroupStanding>>[];

    for (final group in groupIds) {
      final standings = simStandingsForGroup(group);
      if (standings.length < 4) continue;
      winners.add(standings[0].teamId);
      runnersUp.add(standings[1].teamId);
      thirds.add(MapEntry(standings[2].teamId, standings[2]));
    }

    thirds.sort((a, b) {
      final p = b.value.points.compareTo(a.value.points);
      if (p != 0) return p;
      final gd = b.value.goalDifference.compareTo(a.value.goalDifference);
      if (gd != 0) return gd;
      return a.value.goalsFor.compareTo(b.value.goalsFor);
    });

    final bestThirds = thirds.take(8).map((e) => e.key).toList();
    return [...winners, ...runnersUp, ...bestThirds];
  }

  List<MatchModel> get simR32Matches {
    final teams = simKnockoutQualifiedTeams;
    if (teams.length < 32) return [];
    final matches = <MatchModel>[];
    for (var i = 0; i < 32; i += 2) {
      matches.add(MatchModel(
        id: 'sim-r32-${i ~/ 2 + 1}', stage: 'r32', label: 'دور الـ32',
        teamAId: teams[i], teamBId: teams[i + 1], matchDate: DateTime(2026, 6, 28),
      ));
    }
    return matches;
  }

  // ===== Initialization =====
  Future<void> seedDefaultTournament() async {
    _teams.clear();
    _groupMatches.clear();
    _groupStandings.clear();
    _knockoutMatches.clear();
    _currentStage = 'group';

    for (final group in groupIds) {
      final groupTeams = TeamsData.groups[group] ?? [];
      for (var i = 0; i < groupTeams.length; i++) {
        final id = '$group${i + 1}';
        _teams[id] = Team(
          id: id, name: groupTeams[i]['name'] ?? 'منتخب',
          group: group, flag: groupTeams[i]['flag'] ?? '',
        );
      }
      final ids = teamsInGroup(group).map((e) => e.id).toList();
      final dates = _matchDates[group]!;
      final pairings = _groupPairings[group]!;
      _groupMatches[group] = [
        for (var i = 0; i < 6; i++)
          MatchModel(
            id: '$group-M${i + 1}', stage: 'group',
            label: 'يوم ${i < 2 ? 1 : i < 4 ? 2 : 3}',
            teamAId: ids[pairings[i][0]], teamBId: ids[pairings[i][1]],
            matchDate: dates[i],
          ),
      ];
      _rebuildGroupStandings(group);
    }
    await _loadScores();
    await _loadSimulation();
    _updateKnockoutProgress();
    notifyListeners();
  }

  // ===== Real match scoring (API) =====
  void setMatchScore(String matchId, int scoreA, int scoreB) {
    final match = _findMatch(matchId);
    if (match == null) return;
    match.scoreA = scoreA;
    match.scoreB = scoreB;
    if (scoreA > scoreB) {
      match.winnerTeamId = match.teamAId;
    } else if (scoreB > scoreA) {
      match.winnerTeamId = match.teamBId;
    } else {
      match.winnerTeamId = null;
    }
    _recalculateAllGroupStandings();
    _updateKnockoutProgress();
    notifyListeners();
    saveScores();
  }

  void setKnockoutMatchScore(String matchId, int scoreA, int scoreB) {
    final match = _findMatch(matchId);
    if (match == null) return;
    match.scoreA = scoreA;
    match.scoreB = scoreB;
    if (scoreA > scoreB) {
      match.winnerTeamId = match.teamAId;
    } else if (scoreB > scoreA) {
      match.winnerTeamId = match.teamBId;
    } else {
      match.winnerTeamId = _random.nextBool() ? match.teamAId : match.teamBId;
    }
    _updateKnockoutProgress();
    notifyListeners();
    saveScores();
  }

  // ===== SIMULATION (completely separate) =====
  int _teamRank(String teamId) {
    final team = _teams[teamId];
    if (team == null) return 100;
    return RankingsData.getRankByName(team.name);
  }

  List<int> _rankingBasedScore(String teamAId, String teamBId) {
    final rankA = _teamRank(teamAId);
    final rankB = _teamRank(teamBId);
    final strengthA = 1.0 / rankA;
    final strengthB = 1.0 / rankB;
    final total = strengthA + strengthB;
    final probA = strengthA / total;
    final sA = _simScore(_random, probA);
    final sB = _simScore(_random, 1 - probA);
    return [sA, sB];
  }

  int _simScore(Random rng, double winProb) {
    final r = rng.nextDouble();
    if (r < winProb * 0.25) return 3;
    if (r < winProb * 0.55) return 2;
    if (r < winProb * 0.80) return 1;
    return 0;
  }

  void simulateAllGroupMatches() {
    _simScores.clear();
    _simKnockoutScores.clear();
    _simKnockoutStage = 'group';
    _simKnockoutByStage.clear();

    for (final group in groupIds) {
      for (final match in _groupMatches[group] ?? const []) {
        _simScores[match.id] = _rankingBasedScore(match.teamAId, match.teamBId);
      }
      _rebuildSimGroupStandings(group);
    }

    _simGroupCompleted = true;
    _simKnockoutStage = 'r32';
    notifyListeners();
    saveSimulation();
  }

  void _rebuildSimGroupStandings(String group) {
    final teamIds = teamsInGroup(group).map((e) => e.id).toList();
    final standings = {for (final id in teamIds) id: GroupStanding(teamId: id)};

    for (final match in _groupMatches[group] ?? const []) {
      final scores = _simScores[match.id];
      if (scores == null) continue;
      final sA = scores[0];
      final sB = scores[1];
      final a = standings[match.teamAId]!;
      final b = standings[match.teamBId]!;
      a.played++;
      b.played++;
      a.goalsFor += sA;
      a.goalsAgainst += sB;
      b.goalsFor += sB;
      b.goalsAgainst += sA;
      if (sA > sB) { a.wins++; a.points += 3; b.losses++; }
      else if (sA < sB) { b.wins++; b.points += 3; a.losses++; }
      else { a.draws++; b.draws++; a.points++; b.points++; }
    }

    _simGroupStandings[group] = standings.values.toList();
  }

  void simulateNextKnockoutRound() {
    if (!_simGroupCompleted) return;

    if (_simKnockoutStage == 'r32') {
      final matches = simR32Matches;
      _simKnockoutByStage['r32'] = matches;
      _simSimulateMatches(matches);
      _simKnockoutStage = 'r16';
      notifyListeners();
      saveSimulation();
    } else if (_simKnockoutStage == 'r16' || _simKnockoutStage == 'qf' || _simKnockoutStage == 'sf') {
      final prevStage = switch (_simKnockoutStage) {
        'r16' => 'r32', 'qf' => 'r16', 'sf' => 'qf', _ => '',
      };
      final currentMatches = _simKnockoutByStage[prevStage] ?? const [];
      if (currentMatches.isEmpty) return;
      final winners = currentMatches.map((m) => _simResolveWinner(m.id) ?? m.teamAId).toList();

      final newMatches = _simGenerateSimKnockout(winners, _simKnockoutStage);
      _simKnockoutByStage[_simKnockoutStage] = newMatches;
      _simSimulateMatches(newMatches);
      final nextStage = switch (_simKnockoutStage) {
        'r16' => 'qf', 'qf' => 'sf', 'sf' => 'third', _ => 'complete',
      };
      _simKnockoutStage = nextStage;
      notifyListeners();
      saveSimulation();
    } else if (_simKnockoutStage == 'third') {
      final sfMatches = _simKnockoutByStage['sf'] ?? const [];
      if (sfMatches.isEmpty) return;
      final sfLosers = sfMatches.map((m) {
        final winner = _simResolveWinner(m.id);
        return winner == m.teamAId ? m.teamBId : m.teamAId;
      }).toList();
      final thirdMatch = MatchModel(id: 'sim-third', stage: 'third', label: 'مباراة المركز الثالث', teamAId: sfLosers[0], teamBId: sfLosers[1], matchDate: DateTime(2026, 7, 18));
      _simKnockoutByStage['third'] = [thirdMatch];
      _simSimulateMatches([thirdMatch]);
      _simKnockoutStage = 'final';
      notifyListeners();
      saveSimulation();
    } else if (_simKnockoutStage == 'final') {
      final sfMatches = _simKnockoutByStage['sf'] ?? const [];
      if (sfMatches.isEmpty) return;
      final sfWinners = sfMatches.map((m) => _simResolveWinner(m.id) ?? m.teamAId).toList();
      final finalMatch = MatchModel(id: 'sim-final', stage: 'final', label: 'النهائي', teamAId: sfWinners[0], teamBId: sfWinners[1], matchDate: DateTime(2026, 7, 19));
      _simKnockoutByStage['final'] = [finalMatch];
      _simSimulateMatches([finalMatch]);
      _simKnockoutStage = 'complete';
      notifyListeners();
      saveSimulation();
    }
  }

  void _simSimulateMatches(List<MatchModel> matches) {
    for (final match in matches) {
      if (_simKnockoutScores.containsKey(match.id)) continue;
      _simKnockoutScores[match.id] = _rankingBasedScore(match.teamAId, match.teamBId);
    }
  }

  String? _simResolveWinner(String matchId) {
    final scores = _simKnockoutScores[matchId];
    if (scores == null) return null;
    for (final matches in _simKnockoutByStage.values) {
      for (final m in matches) {
        if (m.id == matchId) {
          if (scores[0] > scores[1]) return m.teamAId;
          if (scores[1] > scores[0]) return m.teamBId;
          return _random.nextBool() ? m.teamAId : m.teamBId;
        }
      }
    }
    return null;
  }

  List<MatchModel> _simGenerateSimKnockout(List<String> teamIds, String stage) {
    final matches = <MatchModel>[];
    final stageDate = switch (stage) {
      'r16' => DateTime(2026, 7, 4), 'qf' => DateTime(2026, 7, 9),
      'sf' => DateTime(2026, 7, 14), 'third' => DateTime(2026, 7, 18),
      'final' => DateTime(2026, 7, 19), _ => DateTime(2026, 7, 1),
    };
    final label = switch (stage) {
      'r16' => 'دور الـ16', 'qf' => 'ربع النهائي', 'sf' => 'نصف النهائي',
      'third' => 'مباراة المركز الثالث', 'final' => 'النهائي', _ => stage,
    };
    for (var i = 0; i < teamIds.length; i += 2) {
      matches.add(MatchModel(
        id: 'sim-$stage-${i ~/ 2 + 1}', stage: stage, label: label,
        teamAId: teamIds[i], teamBId: teamIds[i + 1], matchDate: stageDate,
      ));
    }
    return matches;
  }

  void resetSimulation() {
    _simScores.clear();
    _simKnockoutScores.clear();
    _simGroupCompleted = false;
    _simKnockoutStage = 'group';
    _simGroupStandings.clear();
    _simKnockoutByStage.clear();
    SharedPreferences.getInstance().then((prefs) => prefs.remove('tournament_simulation'));
    notifyListeners();
  }

  // ===== Real knockout =====
  void ensureRoundOf32() {
    if (!groupStageCompleted) return;
    if (_knockoutMatches.containsKey('r32')) return;
    final seeds = qualifiedTeams;
    if (seeds.length != 32) return;
    _knockoutMatches['r32'] = _generateKnockoutMatches(seeds, 'r32');
    _currentStage = 'r32';
    notifyListeners();
    saveScores();
  }

  void simulateCurrentKnockoutRound() {
    final stage = _currentStage;
    final matches = _knockoutMatches[stage] ?? const [];
    for (final match in matches) {
      if (!match.played) {
        var a = _random.nextInt(6);
        var b = _random.nextInt(6);
        if (a == b) {
          setKnockoutMatchScore(match.id, a + 1, b);
        } else {
          setKnockoutMatchScore(match.id, a, b);
        }
      }
    }
  }

  void ensureNextKnockoutRound() {
    if (_currentStage == 'group' && groupStageCompleted) {
      ensureRoundOf32();
      return;
    }

    final currentMatches = _knockoutMatches[_currentStage] ?? const [];
    if (currentMatches.isEmpty || currentMatches.any((m) => !m.played)) return;

    final nextStage = switch (_currentStage) {
      'r32' => 'r16', 'r16' => 'qf', 'qf' => 'sf',
      'sf' => 'third', 'third' => 'final', 'final' => 'complete',
      _ => 'complete',
    };

    if (nextStage == 'complete') {
      _currentStage = 'complete';
      notifyListeners();
      return;
    }

    if (_knockoutMatches.containsKey(nextStage)) {
      _currentStage = nextStage;
      notifyListeners();
      return;
    }

    final winners = currentMatches.map((m) => teamById(m.winnerTeamId ?? m.teamAId)).toList();
    final losers = currentMatches.map((m) => teamById((m.winnerTeamId == m.teamAId) ? m.teamBId : m.teamAId)).toList();

    if (_currentStage == 'sf') {
      _knockoutMatches['third'] = _generateKnockoutMatches(losers, 'third');
      _knockoutMatches['final'] = _generateKnockoutMatches(winners, 'final');
      _currentStage = 'third';
      notifyListeners();
      saveScores();
      return;
    }

    _knockoutMatches[nextStage] = _generateKnockoutMatches(winners, nextStage);
    _currentStage = nextStage;
    notifyListeners();
    saveScores();
  }

  void resetTournament() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('tournament_scores');
    seedDefaultTournament();
  }

  // ===== Team/Champion =====
  Team? championTeam() {
    final finalMatches = _knockoutMatches['final'] ?? const [];
    if (finalMatches.isEmpty) return null;
    final finalMatch = finalMatches.first;
    if (!finalMatch.played) return null;
    return teamById(finalMatch.winnerTeamId ?? finalMatch.teamAId);
  }

  List<MapEntry<Team, int>> topScorers() {
    final goals = <String, int>{for (final t in _teams.values) t.id: 0};
    for (final match in _groupMatches.values.expand((e) => e)) {
      if (!match.played) continue;
      goals[match.teamAId] = goals[match.teamAId]! + match.scoreA!;
      goals[match.teamBId] = goals[match.teamBId]! + match.scoreB!;
    }
    for (final match in _knockoutMatches.values.expand((e) => e)) {
      if (!match.played) continue;
      goals[match.teamAId] = goals[match.teamAId]! + match.scoreA!;
      goals[match.teamBId] = goals[match.teamBId]! + match.scoreB!;
    }
    final list = goals.entries.map((e) => MapEntry(teamById(e.key), e.value)).toList();
    list.sort((a, b) => b.value.compareTo(a.value));
    return list.take(10).toList();
  }

  List<MatchModel> get allMatches =>
      _groupMatches.values.expand((e) => e).toList() +
      _knockoutMatches.values.expand((e) => e).toList();

  List<MapEntry<Team, GroupStanding>> get bestThirdCandidates {
    if (!groupStageCompleted) return [];
    final thirds = <MapEntry<Team, GroupStanding>>[];

    for (final group in groupIds) {
      final standings = standingsForGroup(group);
      if (standings.length < 3) continue;
      thirds.add(MapEntry(teamById(standings[2].teamId), standings[2]));
    }

    thirds.sort((a, b) {
      final p = b.value.points.compareTo(a.value.points);
      if (p != 0) return p;
      final gd = b.value.goalDifference.compareTo(a.value.goalDifference);
      if (gd != 0) return gd;
      final gf = b.value.goalsFor.compareTo(a.value.goalsFor);
      if (gf != 0) return gf;
      return a.key.name.compareTo(b.key.name);
    });

    return thirds;
  }

  List<Team> get qualifiedTeams {
    if (!groupStageCompleted) return [];
    final winners = <Team>[];
    final runnersUp = <Team>[];
    final thirds = <MapEntry<Team, GroupStanding>>[];

    for (final group in groupIds) {
      final standings = standingsForGroup(group);
      if (standings.length < 4) continue;
      winners.add(teamById(standings[0].teamId));
      runnersUp.add(teamById(standings[1].teamId));
      thirds.add(MapEntry(teamById(standings[2].teamId), standings[2]));
    }

    thirds.sort((a, b) {
      final p = b.value.points.compareTo(a.value.points);
      if (p != 0) return p;
      final gd = b.value.goalDifference.compareTo(a.value.goalDifference);
      if (gd != 0) return gd;
      final gf = b.value.goalsFor.compareTo(a.value.goalsFor);
      if (gf != 0) return gf;
      return a.key.name.compareTo(b.key.name);
    });

    final bestThirds = thirds.take(8).map((e) => e.key).toList();
    return [...winners, ...runnersUp, ...bestThirds];
  }

  // ===== Internal helpers =====
  void _recalculateAllGroupStandings() {
    for (final group in groupIds) {
      _rebuildGroupStandings(group);
    }
  }

  void _rebuildGroupStandings(String group) {
    final teamIds = teamsInGroup(group).map((e) => e.id).toList();
    final standings = {for (final id in teamIds) id: GroupStanding(teamId: id)};
    for (final match in _groupMatches[group] ?? const []) {
      if (!match.played) continue;
      final teamA = standings[match.teamAId]!;
      final teamB = standings[match.teamBId]!;
      teamA.played++;
      teamB.played++;
      final sA = match.scoreA! as int;
      final sB = match.scoreB! as int;
      teamA.goalsFor += sA;
      teamA.goalsAgainst += sB;
      teamB.goalsFor += sB;
      teamB.goalsAgainst += sA;
      if (sA > sB) { teamA.wins++; teamA.points += 3; teamB.losses++; }
      else if (sA < sB) { teamB.wins++; teamB.points += 3; teamA.losses++; }
      else { teamA.draws++; teamB.draws++; teamA.points++; teamB.points++; }
    }
    _groupStandings[group] = standings.values.toList();
  }

  void _updateKnockoutProgress() {
    if (_currentStage == 'group' && groupStageCompleted) {
      ensureRoundOf32();
    }
  }

  List<MatchModel> _generateKnockoutMatches(List<Team> seeds, String stage) {
    final matches = <MatchModel>[];
    final stageDate = switch (stage) {
      'r32' => DateTime(2026, 6, 28), 'r16' => DateTime(2026, 7, 4),
      'qf' => DateTime(2026, 7, 9), 'sf' => DateTime(2026, 7, 14),
      'third' => DateTime(2026, 7, 18), 'final' => DateTime(2026, 7, 19),
      _ => DateTime(2026, 7, 1),
    };
    final label = switch (stage) {
      'r32' => 'دور الـ32', 'r16' => 'دور الـ16', 'qf' => 'ربع النهائي',
      'sf' => 'نصف النهائي', 'third' => 'مباراة المركز الثالث',
      'final' => 'النهائي', _ => stage,
    };
    for (var i = 0; i < seeds.length; i += 2) {
      matches.add(MatchModel(
        id: '$stage-${i ~/ 2 + 1}', stage: stage, label: label,
        teamAId: seeds[i].id, teamBId: seeds[i + 1].id, matchDate: stageDate,
      ));
    }
    return matches;
  }

  // ===== Persistence =====
  Future<void> _loadScores() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('tournament_scores');
      if (jsonStr == null) return;

      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final scores = data['scores'] as Map<String, dynamic>?;
      if (scores != null) {
        for (final entry in scores.entries) {
          final matchId = entry.key;
          final scoreData = entry.value as Map<String, dynamic>;
          final match = _findMatch(matchId);
          if (match == null || match.played) continue;

          match.scoreA = (scoreData['scoreA'] as num).toInt();
          match.scoreB = (scoreData['scoreB'] as num).toInt();
          if (scoreData['winnerTeamId'] != null) {
            match.winnerTeamId = scoreData['winnerTeamId'] as String;
          }
        }
      }

      _recalculateAllGroupStandings();

      final knockoutData = data['knockout'] as Map<String, dynamic>?;
      if (knockoutData != null) {
        for (final entry in knockoutData.entries) {
          final stage = entry.key;
          final matchList = (entry.value as List<dynamic>).map((m) {
            final md = m as Map<String, dynamic>;
            return MatchModel(
              id: md['id'] as String, stage: stage,
              label: _knockoutLabel(stage),
              teamAId: md['teamAId'] as String, teamBId: md['teamBId'] as String,
              matchDate: DateTime.parse(md['matchDate'] as String),
              scoreA: md['scoreA'] as int?,
              scoreB: md['scoreB'] as int?,
              winnerTeamId: md['winnerTeamId'] as String?,
            );
          }).toList();
          _knockoutMatches[stage] = matchList;
        }
      }

      final stage = data['currentStage'] as String?;
      if (stage != null) _currentStage = stage;
    } catch (e) {
      debugPrint('Error loading scores: $e');
    }
  }

  String _knockoutLabel(String stage) => switch (stage) {
    'r32' => 'دور الـ32', 'r16' => 'دور الـ16', 'qf' => 'ربع النهائي',
    'sf' => 'نصف النهائي', 'third' => 'مباراة المركز الثالث',
    'final' => 'النهائي', _ => stage,
  };

  Future<void> saveScores() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final scores = <String, dynamic>{};

      for (final match in _groupMatches.values.expand((e) => e)) {
        if (match.played) {
          scores[match.id] = {
            'scoreA': match.scoreA, 'scoreB': match.scoreB,
            'winnerTeamId': match.winnerTeamId,
          };
        }
      }

      final knockoutData = <String, dynamic>{};
      for (final entry in _knockoutMatches.entries) {
        knockoutData[entry.key] = entry.value.map((m) => {
          'id': m.id, 'teamAId': m.teamAId, 'teamBId': m.teamBId,
          'scoreA': m.scoreA, 'scoreB': m.scoreB,
          'winnerTeamId': m.winnerTeamId,
          'matchDate': m.matchDate.toIso8601String(),
        }).toList();
      }

      await prefs.setString('tournament_scores', json.encode({
        'scores': scores, 'currentStage': _currentStage,
        'knockout': knockoutData,
      }));
    } catch (e) {
      debugPrint('Error saving scores: $e');
    }
  }

  // ===== Simulation persistence =====
  Future<void> saveSimulation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final simScores = <String, dynamic>{};
      for (final entry in _simScores.entries) {
        simScores[entry.key] = entry.value;
      }
      final simKO = <String, dynamic>{};
      for (final entry in _simKnockoutScores.entries) {
        simKO[entry.key] = entry.value;
      }
      final simByStage = <String, dynamic>{};
      for (final entry in _simKnockoutByStage.entries) {
        simByStage[entry.key] = entry.value.map((m) => {
          'id': m.id, 'stage': m.stage,
          'teamAId': m.teamAId, 'teamBId': m.teamBId,
          'matchDate': m.matchDate.toIso8601String(),
        }).toList();
      }

      await prefs.setString('tournament_simulation', json.encode({
        'simScores': simScores,
        'simKnockoutScores': simKO,
        'simGroupCompleted': _simGroupCompleted,
        'simKnockoutStage': _simKnockoutStage,
        'simKnockoutByStage': simByStage,
      }));
    } catch (e) {
      debugPrint('Error saving simulation: $e');
    }
  }

  Future<void> _loadSimulation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('tournament_simulation');
      if (jsonStr == null) return;

      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final simScores = data['simScores'] as Map<String, dynamic>?;
      if (simScores != null) {
        for (final entry in simScores.entries) {
          _simScores[entry.key] = (entry.value as List<dynamic>).map((e) => (e as num).toInt()).toList();
        }
      }

      final simKO = data['simKnockoutScores'] as Map<String, dynamic>?;
      if (simKO != null) {
        for (final entry in simKO.entries) {
          _simKnockoutScores[entry.key] = (entry.value as List<dynamic>).map((e) => (e as num).toInt()).toList();
        }
      }

      _simGroupCompleted = data['simGroupCompleted'] as bool? ?? false;
      _simKnockoutStage = data['simKnockoutStage'] as String? ?? 'group';

      final simByStage = data['simKnockoutByStage'] as Map<String, dynamic>?;
      if (simByStage != null) {
        for (final entry in simByStage.entries) {
          _simKnockoutByStage[entry.key] = (entry.value as List<dynamic>).map((m) {
            final md = m as Map<String, dynamic>;
            return MatchModel(
              id: md['id'] as String, stage: md['stage'] as String, label: _knockoutLabel(md['stage'] as String),
              teamAId: md['teamAId'] as String, teamBId: md['teamBId'] as String,
              matchDate: DateTime.parse(md['matchDate'] as String),
            );
          }).toList();
        }
      }

      if (_simScores.isNotEmpty) {
        for (final group in groupIds) {
          _rebuildSimGroupStandings(group);
        }
      }
    } catch (e) {
      debugPrint('Error loading simulation: $e');
    }
  }

  // ===== Match dates (official FIFA schedule — Mecca time) =====
  static final Map<String, List<DateTime>> _matchDates = {
    'A': [DateTime(2026,6,11), DateTime(2026,6,12), DateTime(2026,6,18), DateTime(2026,6,19), DateTime(2026,6,25), DateTime(2026,6,25)],
    'B': [DateTime(2026,6,12), DateTime(2026,6,13), DateTime(2026,6,18), DateTime(2026,6,19), DateTime(2026,6,24), DateTime(2026,6,24)],
    'C': [DateTime(2026,6,14), DateTime(2026,6,14), DateTime(2026,6,20), DateTime(2026,6,20), DateTime(2026,6,25), DateTime(2026,6,25)],
    'D': [DateTime(2026,6,13), DateTime(2026,6,14), DateTime(2026,6,19), DateTime(2026,6,20), DateTime(2026,6,26), DateTime(2026,6,26)],
    'E': [DateTime(2026,6,14), DateTime(2026,6,15), DateTime(2026,6,20), DateTime(2026,6,21), DateTime(2026,6,25), DateTime(2026,6,25)],
    'F': [DateTime(2026,6,14), DateTime(2026,6,15), DateTime(2026,6,20), DateTime(2026,6,21), DateTime(2026,6,26), DateTime(2026,6,26)],
    'G': [DateTime(2026,6,15), DateTime(2026,6,16), DateTime(2026,6,21), DateTime(2026,6,22), DateTime(2026,6,27), DateTime(2026,6,27)],
    'H': [DateTime(2026,6,15), DateTime(2026,6,16), DateTime(2026,6,21), DateTime(2026,6,22), DateTime(2026,6,27), DateTime(2026,6,27)],
    'I': [DateTime(2026,6,16), DateTime(2026,6,17), DateTime(2026,6,22), DateTime(2026,6,22), DateTime(2026,6,26), DateTime(2026,6,26)],
    'J': [DateTime(2026,6,17), DateTime(2026,6,17), DateTime(2026,6,22), DateTime(2026,6,23), DateTime(2026,6,28), DateTime(2026,6,28)],
    'K': [DateTime(2026,6,17), DateTime(2026,6,18), DateTime(2026,6,22), DateTime(2026,6,23), DateTime(2026,6,28), DateTime(2026,6,28)],
    'L': [DateTime(2026,6,17), DateTime(2026,6,18), DateTime(2026,6,22), DateTime(2026,6,23), DateTime(2026,6,28), DateTime(2026,6,28)],
  };

  static final Map<String, List<List<int>>> _groupPairings = {
    'A': [[0,1],[2,3],[3,1],[0,2],[3,0],[1,2]],
    'B': [[0,1],[2,3],[3,1],[0,2],[3,0],[1,2]],
    'C': [[0,1],[2,3],[3,1],[0,2],[3,0],[1,2]],
    'D': [[0,1],[2,3],[0,2],[3,1],[3,0],[1,2]],
    'E': [[0,1],[2,3],[0,2],[3,1],[1,2],[3,0]],
    'F': [[0,1],[2,3],[0,2],[3,1],[1,2],[3,0]],
    'G': [[0,1],[2,3],[0,2],[3,1],[1,2],[3,0]],
    'H': [[0,1],[2,3],[0,2],[3,1],[3,0],[1,2]],
    'I': [[0,1],[2,3],[0,2],[3,1],[3,0],[1,2]],
    'J': [[0,1],[2,3],[0,2],[3,1],[3,0],[1,2]],
    'K': [[0,1],[2,3],[0,2],[3,1],[1,2],[3,0]],
    'L': [[0,1],[2,3],[0,2],[3,1],[3,0],[1,2]],
  };
}