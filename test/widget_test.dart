// Widget tests for ClassTrack screens (P7: at least 4 widget tests).
//
// Screens are wrapped in a [MultiProvider] that mirrors the wiring in
// `lib/app.dart`, but with the hand-written fakes from `fakes.dart`
// instead of the Firebase implementations — so no Firebase, no network
// and no real GPS are involved.
//
// Note: session screens run a 1-second timer / countdown animation, so
// these tests use fixed `pump` durations instead of `pumpAndSettle`
// (which would never settle), and unmount the tree at the end so no
// timer is left pending.

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/class_history_report_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/live_dashboard_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/start_session_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/student_history_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_setup_cards.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/create_class_screen.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/student_classes_screen.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/teacher_classes_screen.dart';
import 'package:classtrack/feature/quiz/presentation/view/screens/quiz_builder_screen.dart';
import 'package:classtrack/feature/auth/domain/repo/auth_repo_interface.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';
import 'package:classtrack/feature/auth/presentation/view_model/auth_view_model.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/auth/presentation/view/screens/auth_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/punch_in_screen.dart';
import 'package:classtrack/feature/quiz/presentation/view/screens/quiz_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_active_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

/// Wraps [child] the same way `lib/app.dart` wires the real app:
/// repositories provided as values, ViewModels as ChangeNotifiers built
/// from those repositories. Here every repository is a fake.
Widget wrapWithFakes(
  Widget child, {
  FakeAuthRepository? authRepository,
  FakeClassRepository? classRepository,
  FakeSessionRepository? sessionRepository,
  FakeLocationRepository? locationRepository,
}) {
  final auth = authRepository ?? FakeAuthRepository();
  final classes = classRepository ?? FakeClassRepository();
  final sessions = sessionRepository ?? FakeSessionRepository();
  final location = locationRepository ?? FakeLocationRepository();
  return MultiProvider(
    providers: [
      Provider<AuthRepository>.value(value: auth),
      Provider<ClassRepository>.value(value: classes),
      Provider<SessionRepository>.value(value: sessions),
      Provider<LocationRepository>.value(value: location),
      ChangeNotifierProvider<AuthViewModel>(create: (_) => AuthViewModel(auth)),
      ChangeNotifierProvider<TeacherViewModel>(
        create: (_) => TeacherViewModel(
          classRepository: classes,
          sessionRepository: sessions,
          locationRepository: location,
        ),
      ),
      ChangeNotifierProvider<StudentViewModel>(
        create: (_) => StudentViewModel(
          classRepository: classes,
          sessionRepository: sessions,
          locationRepository: location,
        ),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

/// Uses a tall phone-like surface so screens do not overflow in tests.
void useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// All text shown by the widget with [key] and its descendants.
String textUnderKey(WidgetTester tester, Key key) {
  final finder = find.byKey(key);
  final texts = <String>[];
  final widget = tester.widget(finder);
  if (widget is Text && widget.data != null) texts.add(widget.data!);
  for (final element
      in find.descendant(of: finder, matching: find.byType(Text)).evaluate()) {
    final text = element.widget as Text;
    if (text.data != null) texts.add(text.data!);
  }
  return texts.join(' ');
}

/// Whether the button with [key] is enabled (non-null onPressed).
bool isButtonEnabled(WidgetTester tester, Key key) {
  final dynamic button = tester.widget(find.byKey(key));
  return button.onPressed != null;
}

/// Taps the first visible text matching one of [candidates].
Future<bool> tapFirstText(WidgetTester tester, List<String> candidates) async {
  for (final candidate in candidates) {
    final finder = find.text(candidate);
    if (finder.evaluate().isNotEmpty) {
      await tester.ensureVisible(finder.first);
      await tester.pump();
      await tester.tap(finder.first);
      await tester.pump();
      return true;
    }
  }
  return false;
}

/// Unmounts the tree so periodic timers / animation controllers dispose.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  testWidgets('auth screen: role selector is visible and switchable', (
    tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(wrapWithFakes(const AuthScreen()));
    await tester.pump();

    // The role selector belongs to sign-up; switch mode if it is hidden
    // on the login form.
    if (find.byKey(const Key('roleSelector')).evaluate().isEmpty) {
      final switched = await tapFirstText(tester, const [
        'Sign up',
        'Sign Up',
        'Create account',
        'Register',
      ]);
      expect(
        switched,
        isTrue,
        reason: 'Expected a sign-up mode switch on the auth screen',
      );
    }

    expect(find.byKey(const Key('roleSelector')), findsOneWidget);
    expect(find.byKey(const Key('emailField')), findsOneWidget);
    expect(find.byKey(const Key('passwordField')), findsOneWidget);
    expect(find.byKey(const Key('continueButton')), findsOneWidget);

    // Switch the role to Student; the selector stays on screen.
    final studentOption = find.descendant(
      of: find.byKey(const Key('roleSelector')),
      matching: find.text('Student'),
    );
    expect(studentOption, findsOneWidget);
    await tester.tap(studentOption);
    await tester.pump();
    expect(find.byKey(const Key('roleSelector')), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('punch-in: outside the area shows the outside message', (
    tester,
  ) async {
    useTallSurface(tester);
    final sessionRepository = FakeSessionRepository();
    final locationRepository = FakeLocationRepository(
      locationToReturn: kFarAwayLocation, // ~1.1 km from the teacher
    );

    await tester.pumpWidget(
      wrapWithFakes(
        PunchInScreen(session: makeSession(), student: makeStudent()),
        sessionRepository: sessionRepository,
        locationRepository: locationRepository,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('punchButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('punchButton')));
    // Let the fake location/record futures complete and the result
    // animation start; fixed pumps because the banner timer keeps running.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('punchMessage')), findsOneWidget);
    expect(
      textUnderKey(tester, const Key('punchMessage')),
      matches(RegExp(r'outside|rejected|not inside', caseSensitive: false)),
    );
    expect(sessionRepository.records, hasLength(1));
    expect(sessionRepository.records.single.status, AttendanceStatus.rejected);

    await unmount(tester);
  });

  testWidgets('quiz: submit is disabled until all 5 questions are answered', (
    tester,
  ) async {
    useTallSurface(tester);
    final session = makeSession(
      mode: SessionMode.quiz,
      questions: makeQuestions(),
    );

    await tester.pumpWidget(
      wrapWithFakes(QuizScreen(session: session, student: makeStudent())),
    );
    await tester.pump();

    expect(find.byKey(const Key('submitQuizButton')), findsOneWidget);
    expect(
      isButtonEnabled(tester, const Key('submitQuizButton')),
      isFalse,
      reason: 'Submit must stay disabled before all 5 answers are chosen',
    );

    // Answer every question. Works for both layouts: one question per
    // page (tap option, then Next) or all questions in one list.
    for (var n = 1; n <= 5; n++) {
      final option = find.text('Option $n A');
      if (option.evaluate().isNotEmpty) {
        await tester.ensureVisible(option.first);
        await tester.pump();
        await tester.tap(option.first);
        await tester.pump();
      }
      if (n < 5) {
        await tapFirstText(tester, const ['Next question', 'Next']);
      }
    }
    await tester.pump();

    expect(find.byKey(const Key('submitQuizButton')), findsOneWidget);
    expect(
      isButtonEnabled(tester, const Key('submitQuizButton')),
      isTrue,
      reason: 'Submit must enable once all 5 questions are answered',
    );

    await unmount(tester);
  });

  testWidgets('session banner: active session shows banner and countdown', (
    tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      wrapWithFakes(
        Scaffold(body: SessionActiveBanner(session: makeSession())),
      ),
    );
    await tester.pump();

    expect(
      find.textContaining(RegExp(r'active', caseSensitive: false)),
      findsWidgets,
    );
    expect(find.textContaining(RegExp(r'\d{2}:\d{2}')), findsWidgets);

    await unmount(tester);
  });

  testWidgets('session banner: expired session shows the expired state', (
    tester,
  ) async {
    useTallSurface(tester);
    final expiredSession = makeSession(
      startTime: DateTime.now().subtract(const Duration(minutes: 3)),
      expiryTime: DateTime.now().subtract(const Duration(minutes: 1)),
    );
    await tester.pumpWidget(
      wrapWithFakes(
        Scaffold(body: SessionActiveBanner(session: expiredSession)),
      ),
    );
    await tester.pump();

    expect(
      find.textContaining(
        RegExp(r'expired|ended|closed', caseSensitive: false),
      ),
      findsWidgets,
    );

    await unmount(tester);
  });

  testWidgets('punch-in: mocked GPS shows Mock GPS detected recovery card', (
    tester,
  ) async {
    useTallSurface(tester);
    final locations = FakeLocationRepository()
      ..exceptionToThrow = const LocationException(
        'Mock or fake GPS location detected.',
        kind: LocationErrorKind.mocked,
      );

    await tester.pumpWidget(
      wrapWithFakes(
        PunchInScreen(session: makeSession(), student: makeStudent()),
        locationRepository: locations,
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('punchButton')));
    await tester.pump();

    expect(find.text('Mock GPS detected'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('live dashboard: ended session displays present, rejected and absent',
      (tester) async {
    useTallSurface(tester);
    final expiredSession = makeSession(
      startTime: DateTime.now().subtract(const Duration(minutes: 4)),
      expiryTime: DateTime.now().subtract(const Duration(minutes: 2)),
      memberIds: const ['teacher-1', 'student-1', 'student-2', 'student-3'],
    );
    final sessions = FakeSessionRepository(
      activeSession: expiredSession,
      records: [
        makeRecord(
          sessionId: expiredSession.id,
          studentId: 'student-1',
          status: AttendanceStatus.present,
        ),
      ],
    );

    await tester.pumpWidget(
      wrapWithFakes(
        LiveDashboardScreen(session: expiredSession),
        sessionRepository: sessions,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Present'), findsWidgets);
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('Absent'), findsOneWidget);
    expect(
      find.text('1 present · 0 rejected · 2 absent out of 3 enrolled.'),
      findsOneWidget,
    );

    await unmount(tester);
  });

  testWidgets('join code QR dialog renders without intrinsic layout error', (
    tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      wrapWithFakes(
        Scaffold(body: SessionClassHeaderCard(classRoom: makeClassRoom())),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.qr_code_2));
    await tester.pumpAndSettle();

    expect(find.text('CT7K2P'), findsOneWidget);
    expect(find.text('Copy code'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await unmount(tester);
  });

  testWidgets('create class: creates class and renders join code QR panel', (
    tester,
  ) async {
    useTallSurface(tester);
    final classes = FakeClassRepository();

    await tester.pumpWidget(
      wrapWithFakes(
        CreateClassScreen(teacher: makeTeacher()),
        classRepository: classes,
      ),
    );
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Class name'),
      'Algorithms 101',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Semester / section'),
      'Spring 2026',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create class'));
    await tester.pumpAndSettle();

    expect(find.text('Algorithms 101 is ready'), findsOneWidget);
    expect(find.text('Copy code'), findsOneWidget);
    expect(classes.teacherClasses, hasLength(1));

    await unmount(tester);
  });

  testWidgets('start session mode 2: quiz builder, QR dialog and live dashboard', (
    tester,
  ) async {
    useTallSurface(tester);
    final sessions = FakeSessionRepository();
    final classRoom = makeClassRoom();

    await tester.pumpWidget(
      wrapWithFakes(
        StartSessionScreen(teacher: makeTeacher(), classRoom: classRoom),
        sessionRepository: sessions,
      ),
    );
    await tester.pump();

    // Verify radius slider allows down to 2 m.
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.min, 2);
    expect(find.text('2 m'), findsOneWidget);

    // Switch to Mode 2 (quiz).
    await tester.tap(find.text('Mode 2'));
    await tester.pump();
    expect(find.text('0 of 5 saved'), findsOneWidget);

    // Starting Mode 2 without 5 saved questions shows an inline validation error.
    final startButton = find.widgetWithText(FilledButton, 'Start session');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pump();
    expect(find.text('Could not start the session'), findsOneWidget);

    // Open Quiz Builder, fill all 5 questions and 20 options, and save.
    await tester.ensureVisible(find.text('Open Quiz Builder'));
    await tester.tap(find.text('Open Quiz Builder'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizBuilderScreen), findsOneWidget);

    final textFields = find.byType(TextField);
    expect(textFields, findsNWidgets(25));
    for (var i = 0; i < 25; i++) {
      await tester.enterText(textFields.at(i), 'Item $i');
    }
    await tester.scrollUntilVisible(
      find.text('Save quiz'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(QuizBuilderScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Save quiz'));
    await tester.pump();
    await tester.tap(find.text('Save quiz'));
    await tester.pumpAndSettle();

    expect(find.text('5 of 5 saved'), findsOneWidget);

    // Open QR dialog from Start Session header and close it cleanly.
    await tester.ensureVisible(find.byIcon(Icons.qr_code_2));
    await tester.tap(find.byIcon(Icons.qr_code_2));
    await tester.pumpAndSettle();
    expect(find.text('CT7K2P'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Start Mode 2 session -> navigates to LiveDashboardScreen.
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(LiveDashboardScreen), findsOneWidget);
    expect(find.text('Mode 2 · Location quiz'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('student quiz submit navigates to result profile screen', (
    tester,
  ) async {
    useTallSurface(tester);
    final sessions = FakeSessionRepository();
    final session = makeSession(
      mode: SessionMode.quiz,
      questions: makeQuestions(),
    );

    await tester.pumpWidget(
      wrapWithFakes(
        QuizScreen(session: session, student: makeStudent()),
        sessionRepository: sessions,
      ),
    );
    await tester.pump();

    for (var n = 1; n <= 5; n++) {
      final option = find.text('Option $n A');
      await tester.ensureVisible(option.first);
      await tester.tap(option.first);
      await tester.pump();
      if (n < 5) {
        await tapFirstText(tester, const ['Next question', 'Next']);
      }
    }

    await tester.ensureVisible(find.byKey(const Key('submitQuizButton')));
    await tester.tap(find.byKey(const Key('submitQuizButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Result'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
    expect(sessions.records, hasLength(1));
    expect(sessions.records.single.quizScore, 5);

    await unmount(tester);
  });

  testWidgets('teacher and student classes screens render and join by code', (
    tester,
  ) async {
    useTallSurface(tester);
    final classRoom = makeClassRoom(memberIds: const ['teacher-1']);
    final classes = FakeClassRepository(teacherClasses: [classRoom]);
    final sessions = FakeSessionRepository();

    await tester.pumpWidget(
      wrapWithFakes(
        TeacherClassesScreen(teacher: makeTeacher()),
        classRepository: classes,
        sessionRepository: sessions,
      ),
    );
    await tester.pump();
    expect(find.text('Mobile Programming II'), findsOneWidget);

    await tester.pumpWidget(
      wrapWithFakes(
        StudentClassesScreen(student: makeStudent()),
        classRepository: classes,
        sessionRepository: sessions,
      ),
    );
    await tester.pump();
    expect(find.text('No classes yet'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'CT7K2P');
    await tester.ensureVisible(find.text('Join class'));
    await tester.tap(find.text('Join class'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(classes.lastJoinCode, 'CT7K2P');
    expect(classes.studentClasses, hasLength(1));

    await unmount(tester);
  });

  testWidgets('history and reports screens render teacher and student records',
      (tester) async {
    useTallSurface(tester);
    final classRoom = makeClassRoom();
    final session = makeSession();
    final sessions = FakeSessionRepository(
      activeSession: session,
      records: [
        makeRecord(
          sessionId: session.id,
          studentId: 'student-1',
          status: AttendanceStatus.present,
          quizScore: 4,
        ),
      ],
    );

    await tester.pumpWidget(
      wrapWithFakes(
        ClassHistoryReportScreen(classRoom: classRoom),
        sessionRepository: sessions,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Session history'), findsOneWidget);
    expect(find.text('Session #1 · Mode 1 · Location punch-in'), findsOneWidget);
    expect(find.text('Student summary'), findsOneWidget);

    await tester.pumpWidget(
      wrapWithFakes(
        StudentHistoryScreen(student: makeStudent()),
        sessionRepository: sessions,
      ),
    );
    await tester.pump();

    expect(find.text('My attendance'), findsOneWidget);
    expect(find.text('Present'), findsOneWidget);

    await unmount(tester);
  });
}
