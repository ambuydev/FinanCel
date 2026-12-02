import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../domain/app_user.dart';

class AuthRepository {
  final FirebaseAuth? _auth;

  AuthRepository({FirebaseAuth? auth})
      : _auth = auth ?? (Firebase.apps.isNotEmpty ? FirebaseAuth.instance : null);

  Stream<AppUser?> get authStateChanges {
    final auth = _auth;
    if (auth == null) {
      return Stream.value(null);
    }
    try {
      return auth.authStateChanges().map((user) {
        if (user == null) return null;
        return AppUser(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName,
          isAnonymous: user.isAnonymous,
        );
      });
    } catch (e) {
      return Stream.value(null);
    }
  }

  AppUser? get currentUser {
    final auth = _auth;
    if (auth == null) return null;
    final user = auth.currentUser;
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      isAnonymous: user.isAnonymous,
    );
  }

  static String getSpanishErrorMessage(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
          return 'No existe ninguna cuenta registrada con este correo electrónico.';
        case 'wrong-password':
          return 'La contraseña ingresada es incorrecta.';
        case 'email-already-in-use':
          return 'Este correo electrónico ya está registrado. Por favor inicia sesión.';
        case 'weak-password':
          return 'La contraseña debe tener al menos 6 caracteres.';
        case 'invalid-email':
          return 'El formato del correo electrónico no es válido.';
        case 'invalid-credential':
          return 'Credenciales inválidas. Verifica tu correo y contraseña.';
        case 'network-request-failed':
          return 'Error de conexión a Internet. Verifica tu conectividad.';
        case 'too-many-requests':
          return 'Demasiados intentos fallidos. Por favor reintenta en unos minutos.';
        default:
          return e.message ?? 'Error de autenticación (${e.code}).';
      }
    }
    return e.toString().replaceAll('Exception: ', '');
  }

  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final auth = _auth;
    if (auth == null) {
      return AppUser(
        uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
        email: email,
        displayName: displayName,
      );
    }
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user!;
      if (displayName != null && displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }
      return AppUser(
        uid: user.uid,
        email: user.email,
        displayName: displayName ?? user.displayName,
      );
    } catch (e) {
      throw Exception(getSpanishErrorMessage(e));
    }
  }

  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      return AppUser(
        uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
        email: email,
      );
    }
    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user!;
      return AppUser(
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
      );
    } catch (e) {
      throw Exception(getSpanishErrorMessage(e));
    }
  }

  Future<AppUser?> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      return AppUser(
        uid: 'google_user_${DateTime.now().millisecondsSinceEpoch}',
        email: 'google_user@gmail.com',
        displayName: 'Usuario Google',
      );
    }

    try {
      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider();
        final credential = await auth.signInWithPopup(googleProvider);
        final user = credential.user!;
        return AppUser(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName,
        );
      } else {
        final GoogleSignIn googleSignIn = GoogleSignIn();
        try {
          await googleSignIn.signOut();
        } catch (_) {}

        final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
        if (googleUser == null) {
          // El usuario canceló la selección de cuenta
          return null;
        }
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final UserCredential userCredential = await auth.signInWithCredential(credential);
        final user = userCredential.user!;
        return AppUser(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName,
        );
      }
    } catch (e) {
      debugPrint('Google Sign-In Exception: $e');
      throw Exception(getSpanishErrorMessage(e));
    }
  }

  Future<AppUser> signInAnonymously() async {
    final auth = _auth;
    if (auth == null) {
      return AppUser(
        uid: 'demo_user_${DateTime.now().millisecondsSinceEpoch}',
        email: 'demo@financel.app',
        displayName: 'Usuario Demo',
        isAnonymous: true,
      );
    }
    try {
      final credential = await auth.signInAnonymously();
      final user = credential.user!;
      return AppUser(
        uid: user.uid,
        email: user.email ?? 'demo@financel.app',
        displayName: 'Usuario Demo',
        isAnonymous: true,
      );
    } catch (e) {
      throw Exception(getSpanishErrorMessage(e));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final auth = _auth;
    if (auth == null) return;
    try {
      await auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception(getSpanishErrorMessage(e));
    }
  }

  Future<void> signOut() async {
    final auth = _auth;
    if (auth != null) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      await auth.signOut();
    }
  }
}
