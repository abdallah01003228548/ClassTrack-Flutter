import 'package:cloud_firestore/cloud_firestore.dart';

/// Maps Firestore / Firebase plugin exceptions into user-friendly messages.
String firestoreErrorMessage(
  Object error, {
  String notFoundMessage = 'Requested item no longer exists.',
  String permissionMessage =
      'You do not have permission to do that. Make sure you are signed in '
          'with the right account.',
}) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'unavailable' ||
      'deadline-exceeded' =>
        'You appear to be offline. Check your connection and try again.',
      'permission-denied' => permissionMessage,
      'not-found' => notFoundMessage,
      'unauthenticated' => 'Please sign in again to continue.',
      _ => 'Something went wrong. Please try again.',
    };
  }
  return 'Something went wrong. Please try again.';
}

/// Maps Firebase Auth error codes into user-friendly messages so raw codes
/// and plugin messages are never shown to the user.
String firebaseAuthErrorMessage(String code) {
  return switch (code) {
    'invalid-email' => 'That email address does not look valid.',
    'user-disabled' =>
      'This account has been disabled. Please contact your instructor.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' ||
    'invalid-login-credentials' =>
      'Email or password is incorrect. Please check and try again.',
    'email-already-in-use' =>
      'An account already exists for this email. Try signing in instead.',
    'weak-password' =>
      'That password is too weak. Use at least 6 characters.',
    'operation-not-allowed' =>
      'Email sign-in is not enabled for this app yet.',
    'network-request-failed' =>
      'You appear to be offline. Check your connection and try again.',
    'too-many-requests' =>
      'Too many attempts. Please wait a moment and try again.',
    'requires-recent-login' => 'Please sign in again to continue.',
    _ => 'Something went wrong. Please try again.',
  };
}
