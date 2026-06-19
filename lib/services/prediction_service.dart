import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PredictionService extends ChangeNotifier {
  Map<String, Map<String, int>> _predictions = {};
  Map<String, Map<String, int>> get predictions => _predictions;

  List<Map<String, dynamic>> _allUsersPredictions = [];
  List<Map<String, dynamic>> get allUsersPredictions => _allUsersPredictions;

  bool _loading = false;
  bool get loading => _loading;

  Future<void> loadMyPredictions(String username) async {
    _loading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('predictions_$username');
      if (jsonStr != null) {
        final decoded = json.decode(jsonStr) as Map<String, dynamic>;
        _predictions = {};
        for (final entry in decoded.entries) {
          if (entry.value is Map) {
            _predictions[entry.key] = Map<String, int>.from(
                entry.value.map((k, v) => MapEntry(k.toString(), (v as num).toInt())));
          }
        }
      } else {
        _predictions = {};
      }
    } catch (e) {
      _predictions = {};
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> savePrediction(String username, String matchId, int homeScore, int awayScore) async {
    if (username.isEmpty) return;
    _predictions[matchId] = {'home': homeScore, 'away': awayScore};

    final prefs = await SharedPreferences.getInstance();
    final jsonMap = _predictions.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v)));
    await prefs.setString('predictions_$username', json.encode(jsonMap));
    notifyListeners();
  }

  Future<void> loadAllUsersPredictions() async {
    _loading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith('predictions_')).toList();
      _allUsersPredictions = [];
      for (final key in keys) {
        final username = key.replaceFirst('predictions_', '');
        final jsonStr = prefs.getString(key);
        if (jsonStr != null && username.isNotEmpty) {
          final decoded = json.decode(jsonStr) as Map<String, dynamic>;
          _allUsersPredictions.add({
            'username': username,
            'predictions': decoded,
          });
        }
      }
    } catch (e) {
      _allUsersPredictions = [];
    }
    _loading = false;
    notifyListeners();
  }

  int get totalPredictors => _allUsersPredictions.length;

  int calculateScore(Map<String, dynamic> userPredictions, Map<String, Map<String, dynamic>> actualResults) {
    int score = 0;
    for (final entry in userPredictions.entries) {
      final matchId = entry.key;
      final pred = entry.value;
      final actual = actualResults[matchId];
      if (pred is Map && actual != null) {
        final pH = (pred['home'] as num?)?.toInt() ?? 0;
        final pA = (pred['away'] as num?)?.toInt() ?? 0;
        final aH = (actual['home'] as num?)?.toInt() ?? 0;
        final aA = (actual['away'] as num?)?.toInt() ?? 0;

        if (pH == aH && pA == aA) {
          score += 3;
        } else if ((pH > pA && aH > aA) || (pH < pA && aH < aA) || (pH == pA && aH == aA)) {
          score += 1;
        }
      }
    }
    return score;
  }
}
