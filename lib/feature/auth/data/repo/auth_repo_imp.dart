import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/error/firebase_error_mapper.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/auth/domain/repo/auth_repo_interface.dart';

/// Authentication and user-profile access.
///
/// View models depend on this abstraction only; widgets never talk to
/// Firebase directly (MVVM + Repository with constructor injection).
/// `users/{uid}` Firestore collection.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _authOverride = auth,
        _firestoreOverride = firestore;

  // Resolved lazily so constructing the repository never requires
  // Firebase to be initialised first (useful in tests and previews).
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Stream<AppUser?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((User? user) async {
      if (user == null) {
        return null;
      }
      return await _loadProfile(user);
    });
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? user = credential.user;
      if (user == null) {
        throw const AppException('Sign-in did not complete. Please try again.');
      }
      return await _loadProfile(user);
    } on AppException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AppException(_authMessage(error.code));
    } on FirebaseException catch (error) {
      throw AppException(
        firestoreErrorMessage(
          error,
          permissionMessage:
              'You do not have permission to do that. Please sign in again.',
        ),
      );
    }
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? studentId,
    String? section,
  }) async {
    final String trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const AppException('Please enter your name.');
    }
    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? user = credential.user;
      if (user == null) {
        throw const AppException(
          'Account creation did not complete. Please try again.',
        );
      }

      final AppUser profile = AppUser(
        uid: user.uid,
        email: user.email ?? email.trim(),
        name: trimmedName,
        role: role,
        studentId: _blankToNull(studentId),
        section: _blankToNull(section),
      );

      // Profile document; security rules only allow creating your own.
      await _users.doc(user.uid).set(<String, dynamic>{
        ...profile.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await user.updateDisplayName(trimmedName);
      return profile;
    } on AppException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AppException(_authMessage(error.code));
    } on FirebaseException catch (error) {
      throw AppException(
        firestoreErrorMessage(
          error,
          permissionMessage:
              'You do not have permission to do that. Please sign in again.',
        ),
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AppException(_authMessage(error.code));
    } on FirebaseException catch (error) {
      throw AppException(
        firestoreErrorMessage(
          error,
          permissionMessage:
              'You do not have permission to do that. Please sign in again.',
        ),
      );
    }
  }

  /// Reads `users/{uid}`. If the profile is missing or temporarily
  /// unreachable (e.g. offline right after sign-in), falls back to the
  /// Firebase Auth identity with the least-privileged role instead of
  /// leaving the app stuck on a loading screen.
  Future<AppUser> _loadProfile(User user) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _users.doc(user.uid).get();
      final Map<String, dynamic>? data = snapshot.data();
      if (snapshot.exists && data != null) {
        return AppUser.fromMap(user.uid, data);
      }
    } on FirebaseException {
      // Fall through to the Auth-only profile below.
    }
    final String email = user.email ?? '';
    final String fallbackName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : email.split('@').first;
    return AppUser(
      uid: user.uid,
      email: email,
      name: fallbackName,
      role: UserRole.student,
    );
  }

  static String? _blankToNull(String? value) {
    final String trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Friendly messages for Firebase Auth error codes; raw codes and
  /// plugin messages are never shown to the user.
  static String _authMessage(String code) {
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
}
