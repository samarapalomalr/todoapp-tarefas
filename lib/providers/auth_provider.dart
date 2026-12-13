import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/password.dart';
import '../data/database_helper.dart';

/// Login, cadastro e sessão (o usuário continua logado ao reabrir o app).
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._prefs);

  final SharedPreferences _prefs;
  static const _kUserId = 'session_user_id';
  static const _kUsername = 'session_username';

  int? _userId;
  String? _username;

  int? get userId => _userId;
  String get username => _username ?? '';
  bool get isAuthenticated => _userId != null;

  /// Restaura a sessão salva (chamado uma vez ao abrir o app).
  Future<void> restoreSession() async {
    final id = _prefs.getInt(_kUserId);
    final name = _prefs.getString(_kUsername);
    if (id == null || name == null) return;
    if (await DatabaseHelper.instance.userExists(id)) {
      _userId = id;
      _username = name;
    } else {
      await _clearSession();
    }
  }

  /// Retorna uma mensagem de erro, ou `null` se deu certo.
  Future<String?> login(String username, String password) async {
    final user = username.trim();
    if (user.isEmpty || password.isEmpty) return 'Preencha usuário e senha.';

    final row = await DatabaseHelper.instance.findUser(user);
    if (row == null) return 'Usuário não encontrado.';

    final ok = PasswordHasher.verify(
      password,
      row['salt'] as String,
      row['password_hash'] as String,
    );
    if (!ok) return 'Senha incorreta.';

    await _startSession(row['id'] as int, row['username'] as String);
    return null;
  }

  /// Cria a conta e já entra. Retorna uma mensagem de erro, ou `null`.
  Future<String?> register(String username, String password) async {
    final user = username.trim();
    final usernameError = validateUsername(user);
    if (usernameError != null) return usernameError;
    final passwordError = validatePassword(password);
    if (passwordError != null) return passwordError;

    final salt = PasswordHasher.newSalt();
    final id = await DatabaseHelper.instance.createUser(user, PasswordHasher.hash(password, salt), salt);
    if (id == null) return 'Esse nome de usuário já está em uso.';

    await _startSession(id, user);
    return null;
  }

  Future<void> logout() async {
    await _clearSession();
    notifyListeners();
  }

  static String? validateUsername(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Escolha um nome de usuário.';
    if (v.length < 3) return 'Use pelo menos 3 caracteres.';
    if (v.contains(' ')) return 'Sem espaços, por favor.';
    return null;
  }

  static String? validatePassword(String value) {
    if (value.isEmpty) return 'Crie uma senha.';
    if (value.length < 4) return 'A senha precisa de pelo menos 4 caracteres.';
    return null;
  }

  Future<void> _startSession(int id, String name) async {
    _userId = id;
    _username = name;
    await _prefs.setInt(_kUserId, id);
    await _prefs.setString(_kUsername, name);
    notifyListeners();
  }

  Future<void> _clearSession() async {
    _userId = null;
    _username = null;
    await _prefs.remove(_kUserId);
    await _prefs.remove(_kUsername);
  }
}
