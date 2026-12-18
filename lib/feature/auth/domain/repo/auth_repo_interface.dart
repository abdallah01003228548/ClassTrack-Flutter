import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';

/// Authentication and user-profile access.
///
/// View models depend on this abstraction only; widgets never talk to
/// Firebase directly (MVVM + Repository with constructor injection).
abstract class AuthRepository {
  /// Emits the signed-in user's profile, or `null` when signed out.
  Stream<AppUser?> authStateChanges();

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? studentId,
    String? section,
  });

  Future<void> signOut();
}

/// Firebase implementation backed by Firebase Auth and the
