import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Provides the current auth state as a stream
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// Provides auth service methods
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

class AuthService {
  // Google Sign-In accepts only one initialize call for each app start
  static Future<void>? _googleReady;

  Future<GoogleSignIn> _google() async {
    await (_googleReady ??= GoogleSignIn.instance.initialize());
    return GoogleSignIn.instance;
  }

  /// Sign in with Google. Does nothing if the user closes the account picker.
  Future<void> signInWithGoogle() async {
    final google = await _google();
    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      // Google also reports some setup errors as canceled
      debugPrint('Google Sign-In: ${e.code} ${e.description}');
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      rethrow;
    }

    await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: account.authentication.idToken),
    );
  }

  /// Sign out of Firebase first, so that a Google error cannot block it
  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    await (await _google()).signOut();
  }
}
