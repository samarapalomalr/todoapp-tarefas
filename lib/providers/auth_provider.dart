import 'package:flutter/material.dart';
import '../data/database_helper.dart';

class AuthProvider extends ChangeNotifier {
  int? _userId;
  String? _username;

  int? get userId => _userId;
  String? get username => _username;
  bool get isAuthenticated => _userId != null;

  /// 🔐 LOGIN
  Future<bool> login(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return false;
    }

    final result =
        await DatabaseHelper.instance.validateUser(username.trim(), password);

    if (result != null) {
      _userId = result;
      _username = username.trim();
      notifyListeners();
      return true;
    }

    return false;
  }

  /// 📝 REGISTER
  Future<bool> register(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return false;
    }

    final success =
        await DatabaseHelper.instance.registerUser(username.trim(), password);

    return success;
  }

  /// 🚪 LOGOUT
  void logout() {
    _userId = null;
    _username = null;
    notifyListeners();
  }
}
