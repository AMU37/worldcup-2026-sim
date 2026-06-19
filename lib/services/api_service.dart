import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'tournament_service.dart';

class ApiService extends ChangeNotifier {
  final TournamentService _tournament;
  bool _syncing = false;
  bool get syncing => _syncing;
  String? _lastError;
  String? get lastError => _lastError;
  DateTime? _lastSyncTime;
  DateTime? get lastSyncTime => _lastSyncTime;

  ApiService(this._tournament);

  static final Map<String, String> _teamNameToId = {
    'Mexico': 'A1', 'MEX': 'A1',
    'South Africa': 'A2', 'RSA': 'A2',
    'South Korea': 'A3', 'KOR': 'A3',
    'Czech Republic': 'A4', 'Czechia': 'A4', 'CZE': 'A4',
    'Canada': 'B1', 'CAN': 'B1',
    'Bosnia & Herzegovina': 'B2', 'Bosnia and Herzegovina': 'B2', 'Bosnia-Herzegovina': 'B2', 'BIH': 'B2',
    'Qatar': 'B3', 'QAT': 'B3',
    'Switzerland': 'B4', 'SUI': 'B4',
    'Brazil': 'C1', 'BRA': 'C1',
    'Morocco': 'C2', 'MAR': 'C2',
    'Haiti': 'C3', 'HAI': 'C3',
    'Scotland': 'C4', 'SCO': 'C4',
    'USA': 'D1', 'United States': 'D1', 'USA': 'D1',
    'Paraguay': 'D2', 'PAR': 'D2',
    'Australia': 'D3', 'AUS': 'D3',
    'Turkey': 'D4', 'Türkiye': 'D4', 'TUR': 'D4',
    'Germany': 'E1', 'GER': 'E1',
    'Curaçao': 'E2', 'CUR': 'E2',
    'Ivory Coast': 'E3', "Côte d'Ivoire": 'E3', 'Cote d\'Ivoire': 'E3', 'CIV': 'E3',
    'Ecuador': 'E4', 'ECU': 'E4',
    'Netherlands': 'F1', 'NED': 'F1',
    'Japan': 'F2', 'JPN': 'F2',
    'Sweden': 'F3', 'SWE': 'F3',
    'Tunisia': 'F4', 'TUN': 'F4',
    'Belgium': 'G1', 'BEL': 'G1',
    'Egypt': 'G2', 'EGY': 'G2',
    'Iran': 'G3', 'IR Iran': 'G3', 'IRN': 'G3',
    'New Zealand': 'G4', 'NZL': 'G4',
    'Spain': 'H1', 'ESP': 'H1',
    'Cape Verde': 'H2', 'Cabo Verde': 'H2', 'CPV': 'H2',
    'Saudi Arabia': 'H3', 'KSA': 'H3',
    'Uruguay': 'H4', 'URU': 'H4',
    'France': 'I1', 'FRA': 'I1',
    'Senegal': 'I2', 'SEN': 'I2',
    'Iraq': 'I3', 'IRQ': 'I3',
    'Norway': 'I4', 'NOR': 'I4',
    'Argentina': 'J1', 'ARG': 'J1',
    'Algeria': 'J2', 'ALG': 'J2',
    'Austria': 'J3', 'AUT': 'J3',
    'Jordan': 'J4', 'JOR': 'J4',
    'Portugal': 'K1', 'POR': 'K1',
    'DR Congo': 'K2', 'Democratic Republic of the Congo': 'K2', 'Congo DR': 'K2', 'COD': 'K2',
    'Uzbekistan': 'K3', 'UZB': 'K3',
    'Colombia': 'K4', 'COL': 'K4',
    'England': 'L1', 'ENG': 'L1',
    'Croatia': 'L2', 'CRO': 'L2',
    'Ghana': 'L3', 'GHA': 'L3',
    'Panama': 'L4', 'PAN': 'L4',
  };

  Future<void> syncFromApi() async {
    _syncing = true;
    _lastError = null;
    notifyListeners();

    try {
      final updated = await _syncFromEspn();
      if (updated > 0) {
        _tournament.saveScores();
        _lastSyncTime = DateTime.now();
        _lastError = null;
        debugPrint('ESPN sync complete: $updated matches updated');
      } else {
        final fallbackUpdated = await _syncFromWcup();
        _tournament.saveScores();
        _lastSyncTime = DateTime.now();
        _lastError = fallbackUpdated > 0 ? null : 'لا توجد نتائج جديدة';
        debugPrint('Fallback sync complete: $fallbackUpdated matches updated');
      }
    } catch (e) {
      _lastError = 'خطأ في الاتصال: تأكد من اتصال الإنترنت';
      debugPrint('API sync error: $e');
    }

    _syncing = false;
    notifyListeners();
  }

  Future<int> _syncFromEspn() async {
    int updated = 0;
    final now = DateTime.now();
    final startDate = DateTime(2026, 6, 11);

    for (var date = startDate; !date.isAfter(now); date = date.add(const Duration(days: 1))) {
      final dateStr = '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
      try {
        final response = await http.get(
          Uri.parse('https://site.api.espn.com/apis/site/v2/sports/soccer/fifa.world/scoreboard?dates=$dateStr'),
          headers: {'User-Agent': 'Mozilla/5.0'},
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode != 200) continue;

        final data = json.decode(response.body) as Map<String, dynamic>;
        final events = data['events'] as List<dynamic>?;
        if (events == null) continue;

        for (final event in events) {
          final comps = event['competitions'] as List<dynamic>?;
          if (comps == null || comps.isEmpty) continue;
          final comp = comps[0];

          final status = comp['status']?['type']?['name'] as String?;
          if (status != 'STATUS_FULL_TIME') continue;

          final competitors = comp['competitors'] as List<dynamic>?;
          if (competitors == null || competitors.length < 2) continue;

          final c1 = competitors[0];
          final c2 = competitors[1];
          final team1Name = c1['team']?['displayName'] as String?;
          final team2Name = c2['team']?['displayName'] as String?;
          final score1Str = c1['score'] as String?;
          final score2Str = c2['score'] as String?;
          if (team1Name == null || team2Name == null || score1Str == null || score2Str == null) continue;

          final altNote = comp['altGameNote'] as String? ?? '';
          final groupMatch = RegExp(r'Group ([A-L])').firstMatch(altNote);
          if (groupMatch == null) continue;
          final groupId = groupMatch.group(1)!;

          final team1Id = _teamNameToId[team1Name];
          final team2Id = _teamNameToId[team2Name];
          if (team1Id == null || team2Id == null) {
            debugPrint('ESPN: Unknown team: "$team1Name" or "$team2Name"');
            continue;
          }

          final matchId = _findMatchId(groupId, team1Id, team2Id);
          if (matchId == null) continue;

          final existingMatch = _tournament.findMatchById(matchId);
          if (existingMatch == null || existingMatch.played) continue;

          final scoreA = int.tryParse(score1Str) ?? 0;
          final scoreB = int.tryParse(score2Str) ?? 0;
          debugPrint('ESPN: Setting $matchId ($team1Name vs $team2Name): $scoreA-$scoreB');
          _tournament.setMatchScore(matchId, scoreA, scoreB);
          updated++;
        }
      } catch (e) {
        debugPrint('ESPN fetch error for $dateStr: $e');
      }
    }
    return updated;
  }

  Future<int> _syncFromWcup() async {
    int updated = 0;
    try {
      final response = await http.get(
        Uri.parse('https://wcup2026.org/api/data.php?action=all'),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/137.0.0.0 Safari/537.36',
          'Accept': 'application/json, text/plain, */*',
          'Referer': 'https://wcup2026.org/',
          'Origin': 'https://wcup2026.org',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) return 0;

      final data = json.decode(response.body) as Map<String, dynamic>;
      final matches = data['matches'] as List<dynamic>?;
      if (matches == null || matches.isEmpty) return 0;

      for (final apiMatch in matches) {
        final status = apiMatch['status'] as String?;
        if (status != 'finished') continue;

        final score = apiMatch['score'];
        if (score == null || score is! List || score.length < 2) continue;

        final team1Name = apiMatch['team1'] as String?;
        final team2Name = apiMatch['team2'] as String?;
        if (team1Name == null || team2Name == null) continue;

        final team1Id = _teamNameToId[team1Name];
        final team2Id = _teamNameToId[team2Name];
        if (team1Id == null || team2Id == null) continue;

        final group = apiMatch['group'] as String?;
        if (group == null || group.isEmpty) continue;

        final groupId = group.replaceAll('Group ', '');
        if (groupId.length != 1 || groupId.codeUnitAt(0) < 65 || groupId.codeUnitAt(0) > 76) continue;

        final matchId = _findMatchId(groupId, team1Id, team2Id);
        if (matchId == null) continue;

        final existingMatch = _tournament.findMatchById(matchId);
        if (existingMatch == null || existingMatch.played) continue;

        final now = DateTime.now();
        final matchDate = existingMatch.matchDate;
        final matchDateTime = DateTime(matchDate.year, matchDate.month, matchDate.day, 23, 59);
        if (matchDateTime.isAfter(now)) continue;

        final scoreA = (score[0] as num).toInt();
        final scoreB = (score[1] as num).toInt();
        _tournament.setMatchScore(matchId, scoreA, scoreB);
        updated++;
      }
    } catch (e) {
      debugPrint('wcup2026.org fetch error: $e');
    }
    return updated;
  }

  String? _findMatchId(String groupId, String team1Id, String team2Id) {
    final matches = _tournament.matchesForGroup(groupId);
    for (final match in matches) {
      if ((match.teamAId == team1Id && match.teamBId == team2Id) ||
          (match.teamAId == team2Id && match.teamBId == team1Id)) {
        return match.id;
      }
    }
    return null;
  }
}
