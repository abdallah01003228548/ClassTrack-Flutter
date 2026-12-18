import 'dart:async';

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/auth/domain/repo/auth_repo_interface.dart';
import 'package:flutter/foundation.dart';

/// ViewModel for authentication (MVVM).
///
/// The view only talks to this class; all Firebase work stays in
/// [AuthRepository]. Call [start] once (done in `app.dart`) to subscribe to
/// the auth state stream.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;
  StreamSubscription<AppUser?>? _subscription;

  /// The signed-in user, or null when signed out.
  AppUser? user;

  /// True while a sign-in / sign-up request is running.
  bool isLoading = false;

  /// True until the first auth-state event arrives. `AuthGate` shows a
  /// loading spinner while this is true.
  bool isInitializing = true;

  /// Last user-friendly error message, if any.
  String? error;

  /// Subscribes to auth state changes. Safe to call more than once; only
  /// the first call creates a subscription.
  void start() {
    if (_subscription != null) {
      return;
    }
    _subscription = _repository.authStateChanges().listen(
      (AppUser? currentUser) {
        user = currentUser;
        isInitializing = false;
        notifyListeners();
      },
      onError: (Object e) {
        error = e is AppException
            ? e.message
            : 'Could not check your sign-in state. Please try again.';
        isInitializing = false;
        notifyListeners();
      },
    );
  }

  Future<bool> signIn({required String email, required String password}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      user = await _repository.signIn(email: email, password: password);
      return true;
    } on AppException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Sign-in failed. Check your connection and try again.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? studentId,
    String? section,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      user = await _repository.signUp(
        email: email,
        password: password,
        name: name,
        role: role,
        studentId: studentId,
        section: section,
      );
      return true;
    } on AppException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Sign-up failed. Check your connection and try again.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      await _repository.signOut();
      user = null;
      error = null;
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Sign-out failed. Please try again.';
    }
    notifyListeners();
  }

  void clearError() {
    if (error == null) {
      return;
    }
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
