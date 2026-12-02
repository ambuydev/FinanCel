import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:financel/features/auth/data/auth_repository.dart';

void main() {
  group('AuthRepository Enhancements Tests', () {
    test('translates firebase auth error code user-not-found to Spanish', () {
      final exc = FirebaseAuthException(code: 'user-not-found');
      final msg = AuthRepository.getSpanishErrorMessage(exc);
      expect(msg, contains('No existe ninguna cuenta registrada'));
    });

    test('translates firebase auth error code wrong-password to Spanish', () {
      final exc = FirebaseAuthException(code: 'wrong-password');
      final msg = AuthRepository.getSpanishErrorMessage(exc);
      expect(msg, contains('La contraseña ingresada es incorrecta'));
    });

    test('translates firebase auth error code email-already-in-use to Spanish', () {
      final exc = FirebaseAuthException(code: 'email-already-in-use');
      final msg = AuthRepository.getSpanishErrorMessage(exc);
      expect(msg, contains('Este correo electrónico ya está registrado'));
    });

    test('fallback to in-memory sign in anonymously when auth is null', () async {
      final repository = AuthRepository(auth: null);
      final user = await repository.signInAnonymously();

      expect(user.isAnonymous, isTrue);
      expect(user.displayName, equals('Usuario Demo'));
    });
  });
}
