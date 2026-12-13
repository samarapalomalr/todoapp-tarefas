import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Senhas nunca são guardadas em texto puro.
///
/// Cada usuário recebe um "salt" aleatório e a senha passa por SHA-256
/// várias vezes (key stretching), o que deixa ataques de força bruta
/// muito mais lentos caso alguém copie o banco do celular.
class PasswordHasher {
  static const iterations = 10000;

  static String newSalt([Random? random]) {
    final rnd = random ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String hash(String password, String salt) {
    final saltBytes = utf8.encode(salt);
    var digest = sha256.convert(utf8.encode('$salt:$password')).bytes;
    for (var i = 1; i < iterations; i++) {
      digest = sha256.convert([...digest, ...saltBytes]).bytes;
    }
    return base64UrlEncode(digest);
  }

  /// Compara em tempo constante para não vazar informação pelo tempo de resposta.
  static bool verify(String password, String salt, String expectedHash) {
    final actual = hash(password, salt);
    if (actual.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }
}
