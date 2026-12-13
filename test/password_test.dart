import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app_flutter/core/password.dart';

void main() {
  test('a mesma senha com o mesmo salt gera o mesmo hash', () {
    final salt = PasswordHasher.newSalt();
    expect(PasswordHasher.hash('segredo', salt), PasswordHasher.hash('segredo', salt));
  });

  test('salts diferentes geram hashes diferentes', () {
    expect(
      PasswordHasher.hash('segredo', PasswordHasher.newSalt()),
      isNot(PasswordHasher.hash('segredo', PasswordHasher.newSalt())),
    );
  });

  test('verify aceita a senha certa e recusa a errada', () {
    final salt = PasswordHasher.newSalt();
    final hash = PasswordHasher.hash('1234', salt);
    expect(PasswordHasher.verify('1234', salt, hash), isTrue);
    expect(PasswordHasher.verify('12345', salt, hash), isFalse);
  });

  test('o hash nunca contém a senha em texto puro', () {
    final salt = PasswordHasher.newSalt();
    expect(PasswordHasher.hash('minhasenha', salt).contains('minhasenha'), isFalse);
  });
}
