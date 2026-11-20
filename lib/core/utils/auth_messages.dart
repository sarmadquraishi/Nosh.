import 'package:firebase_auth/firebase_auth.dart';

/// Turns Firebase Auth codes into sentences a student can act on.
String friendlyAuthError(Object error) {
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'invalid-email' => 'That email does not look right.',
      'user-disabled' => 'This account has been disabled. Contact staff.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Email or password is incorrect.',
      'email-already-in-use' => 'An account with this email already exists.',
      'weak-password' => 'Use at least 6 characters for your password.',
      'network-request-failed' =>
        'Network problem. Check your connection and try again.',
      'too-many-requests' => 'Too many attempts. Wait a moment and try again.',
      'operation-not-allowed' => 'Email sign-in is not enabled for CafeQ yet.',
      'invalid-password' => 'That password is not valid.',
      _ => 'Sign-in failed. Please try again.',
    };
  }
  return 'Something went wrong. Please try again.';
}
