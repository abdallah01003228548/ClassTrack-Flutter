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
