import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/auth/domain/repo/auth_repo_interface.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';
import 'package:classtrack/feature/auth/presentation/view_model/auth_view_model.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/auth/presentation/view/screens/auth_screen.dart';
import 'package:classtrack/feature/app_section/view/app_section_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Root widget. Repositories are injected here (dependency injection) so
/// tests can pass fakes and no view ever creates its own data source.
class ClassTrackApp extends StatelessWidget {
  const ClassTrackApp({
    super.key,
    required this.authRepository,
    required this.classRepository,
    required this.sessionRepository,
    required this.locationRepository,
  });

  final AuthRepository authRepository;
  final ClassRepository classRepository;
  final SessionRepository sessionRepository;
  final LocationRepository locationRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ClassRepository>.value(value: classRepository),
        Provider<SessionRepository>.value(value: sessionRepository),
        Provider<LocationRepository>.value(value: locationRepository),
        ChangeNotifierProvider<AuthViewModel>(
          create: (_) => AuthViewModel(authRepository)..start(),
        ),
        ChangeNotifierProvider<TeacherViewModel>(
          create: (_) => TeacherViewModel(
            classRepository: classRepository,
            sessionRepository: sessionRepository,
            locationRepository: locationRepository,
          ),
        ),
        ChangeNotifierProvider<StudentViewModel>(
          create: (_) => StudentViewModel(
            classRepository: classRepository,
            sessionRepository: sessionRepository,
            locationRepository: locationRepository,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'ClassTrack',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Shows a loading spinner until the first auth-state event, then either
/// the auth screen or the signed-in user's home shell.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AuthViewModel>();
    if (viewModel.isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = viewModel.user;
    if (user == null) {
      return const AuthScreen();
    }
    return MainNavigationScreen(user: user);
  }
}
