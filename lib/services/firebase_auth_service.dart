import 'package:firebase_auth/firebase_auth.dart';

/// Firebase Authentication service: sign in, sign up, sign out, and auth state.
/// Ensure Email/Password is enabled in Firebase Console → Authentication → Sign-in method.
class FirebaseAuthService {
  FirebaseAuthService._();
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;
  static String? get currentUserId => _auth.currentUser?.uid;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Sign out.
  static Future<void> signOut() => _auth.signOut();

  /// Sign up with email and password.
  static Future<User?> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user;
  }

  /// Sign in with email and password.
  static Future<User?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user;
  }

  /// Send password reset email.
  static Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());
}
