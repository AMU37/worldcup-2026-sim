import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService extends ChangeNotifier {
  String? _username;
  String? get username => _username;
  bool get isLoggedIn => _username != null && _username!.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _username = prefs.getString('username');
    notifyListeners();
  }

  Future<bool> setUsername(String name) async {
    if (name.trim().isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    _username = name.trim();
    await prefs.setString('username', _username!);
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    _username = null;
    await prefs.remove('username');
    notifyListeners();
  }
}
