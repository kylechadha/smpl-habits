import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Connect to the local Firebase emulators and sign in a test user.
/// 10.0.2.2 is the computer, as the Android emulator sees it.
Future<User> signInTestUser(String id) async {
  await Firebase.initializeApp();
  await FirebaseAuth.instance.useAuthEmulator('10.0.2.2', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('10.0.2.2', 8080);

  // The auth emulator accepts a Google token without a signature
  final token = jsonEncode({
    'sub': id,
    'email': '$id@example.com',
    'email_verified': true,
  });
  final result = await FirebaseAuth.instance.signInWithCredential(
    GoogleAuthProvider.credential(idToken: token),
  );
  return result.user!;
}
