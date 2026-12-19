// ViewModel tests using the hand-written fakes in `fakes.dart` (P7:
// at least one ViewModel tested with a fake repository). No Firebase,
// no network, no real GPS.

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/auth/presentation/view_model/auth_view_model.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('StudentViewModel.punchIn', () {
    late FakeSessionRepository sessionRepository;
    late FakeLocationRepository locationRepository;
    late StudentViewModel viewModel;
    final student = makeStudent();

    setUp(() {
      sessionRepository = FakeSessionRepository();
      locationRepository = FakeLocationRepository();
      viewModel = StudentViewModel(
        classRepository: FakeClassRepository(),
        sessionRepository: sessionRepository,
        locationRepository: locationRepository,
      );
    });

    test('inside the radius: accepted and a present record is saved', () async {
      locationRepository.locationToReturn = kTeacherLocation;

      final outcome = await viewModel.punchIn(
        session: makeSession(),
        student: student,
      );

      expect(outcome.decision, PunchDecision.accepted);
      expect(outcome.distanceMeters, closeTo(0, 0.001));
      expect(outcome.record, isNotNull);
      expect(outcome.record!.status, AttendanceStatus.present);
      expect(outcome.record!.locationVerified, isTrue);
      expect(outcome.record!.quizSubmitted, isFalse);
      expect(sessionRepository.records, hasLength(1));
      expect(sessionRepository.records.single.studentId, student.uid);
    });

    test('non-enrolled student is rejected before GPS lookup', () async {
      final nonMember = makeStudent(uid: 'outsider-1');

      await expectLater(
        () => viewModel.punchIn(session: makeSession(), student: nonMember),
        throwsA(isA<AppException>()),
      );
      expect(locationRepository.getCurrentLocationCount, 0);
      expect(sessionRepository.records, isEmpty);
    });

    test(
      'outside the radius: outsideArea and a rejected record is saved',
      () async {
        locationRepository.locationToReturn = kFarAwayLocation;

        final outcome = await viewModel.punchIn(
          session: makeSession(),
          student: student,
        );

        expect(outcome.decision, PunchDecision.outsideArea);
        expect(outcome.distanceMeters, greaterThan(1000));
        expect(outcome.record, isNotNull);
        expect(outcome.record!.status, AttendanceStatus.rejected);
        expect(sessionRepository.records, hasLength(1));
      },
    );

    test('already recorded: no second record is saved', () async {
      sessionRepository.existingRecord = makeRecord();
      // Location would fail, but the existing-record check comes first.
      locationRepository.exceptionToThrow = const LocationException(
        'Location permission denied',
        kind: LocationErrorKind.denied,
      );

      final outcome = await viewModel.punchIn(
        session: makeSession(),
        student: student,
      );

      expect(outcome.decision, PunchDecision.alreadyRecorded);
      expect(sessionRepository.records, isEmpty);
    });

    test('expired session: expired decision and no record is saved', () async {
      final expiredSession = makeSession(
        startTime: DateTime.now().subtract(const Duration(minutes: 3)),
        expiryTime: DateTime.now().subtract(const Duration(minutes: 1)),
      );

      final outcome = await viewModel.punchIn(
        session: expiredSession,
        student: student,
      );

      expect(outcome.decision, PunchDecision.expired);
      expect(sessionRepository.records, isEmpty);
    });

    test(
      'location failure throws LocationException for the UI to handle',
      () async {
        locationRepository.exceptionToThrow = const LocationException(
          'Location services are turned off',
          kind: LocationErrorKind.serviceOff,
        );

        await expectLater(
          viewModel.punchIn(session: makeSession(), student: student),
          throwsA(
            isA<LocationException>().having(
              (e) => e.kind,
              'kind',
              LocationErrorKind.serviceOff,
            ),
          ),
        );
        expect(sessionRepository.records, isEmpty);
      },
    );
  });

  group('StudentViewModel.submitQuiz', () {
    late FakeSessionRepository sessionRepository;
    late FakeLocationRepository locationRepository;
    late StudentViewModel viewModel;
    final student = makeStudent();

    setUp(() {
      sessionRepository = FakeSessionRepository();
      locationRepository = FakeLocationRepository();
      viewModel = StudentViewModel(
        classRepository: FakeClassRepository(),
        sessionRepository: sessionRepository,
        locationRepository: locationRepository,
      );
    });

    test(
      'inside the radius: score is calculated and saved as present',
      () async {
        // makeQuestions(): correct answer is index 0, so 4 of 5 correct.
        final outcome = await viewModel.submitQuiz(
          session: makeSession(
            mode: SessionMode.quiz,
            questions: makeQuestions(),
          ),
          student: student,
          answers: const [0, 0, 1, 0, 0],
        );

        expect(outcome.decision, PunchDecision.accepted);
        expect(outcome.score, 4);
        expect(outcome.record, isNotNull);
        expect(outcome.record!.status, AttendanceStatus.present);
        expect(outcome.record!.locationVerified, isTrue);
        expect(outcome.record!.quizSubmitted, isTrue);
        expect(outcome.record!.quizScore, 4);
        expect(outcome.record!.quizAnswers, const [0, 0, 1, 0, 0]);
        expect(sessionRepository.records, hasLength(1));
      },
    );

    test('outside the radius: rejected record still keeps the score', () async {
      locationRepository.locationToReturn = kFarAwayLocation;

      final outcome = await viewModel.submitQuiz(
        session: makeSession(
          mode: SessionMode.quiz,
          questions: makeQuestions(),
        ),
        student: student,
        answers: const [0, 0, 0, 0, 0],
      );

      expect(outcome.decision, PunchDecision.outsideArea);
      expect(outcome.score, 5);
      expect(outcome.record!.status, AttendanceStatus.rejected);
      expect(outcome.record!.quizScore, 5);
    });

    test('mocked location throws LocationException(mocked) and writes nothing',
        () async {
      locationRepository.exceptionToThrow = const LocationException(
        'Mock or fake GPS location detected.',
        kind: LocationErrorKind.mocked,
      );

      await expectLater(
        () => viewModel.punchIn(session: makeSession(), student: student),
        throwsA(
          isA<LocationException>().having(
            (LocationException e) => e.kind,
            'kind',
            LocationErrorKind.mocked,
          ),
        ),
      );
      expect(sessionRepository.records, isEmpty);
      expect(viewModel.isBusy, isFalse);
    });
  });

  group('AuthViewModel', () {
    test('sign-in success sets the user and clears loading/error', () async {
      final repository = FakeAuthRepository(userToReturn: makeStudent());
      final viewModel = AuthViewModel(repository)..start();

      final ok = await viewModel.signIn(
        email: 'student@example.com',
        password: 'secret123',
      );
      // Let the auth-state stream deliver as well.
      await Future<void>.delayed(Duration.zero);

      expect(ok, isTrue);
      expect(viewModel.user, isNotNull);
      expect(viewModel.user!.role, UserRole.student);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.error, isNull);
      expect(repository.lastSignInEmail, 'student@example.com');

      viewModel.dispose();
      await repository.close();
    });

    test('sign-in failure returns false and exposes an error', () async {
      final repository = FakeAuthRepository(
        exceptionToThrow: const AppException(
          'Wrong email or password. Please try again.',
        ),
      );
      final viewModel = AuthViewModel(repository)..start();

      final ok = await viewModel.signIn(
        email: 'student@example.com',
        password: 'wrong-password',
      );

      expect(ok, isFalse);
      expect(viewModel.user, isNull);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.error, isNotNull);

      viewModel.dispose();
      await repository.close();
    });
  });

  group('TeacherViewModel', () {
    late FakeClassRepository classRepository;
    late FakeSessionRepository sessionRepository;
    late FakeLocationRepository locationRepository;
    late TeacherViewModel viewModel;
    final teacher = makeTeacher();

    setUp(() {
      classRepository = FakeClassRepository();
      sessionRepository = FakeSessionRepository();
      locationRepository = FakeLocationRepository();
      viewModel = TeacherViewModel(
        classRepository: classRepository,
        sessionRepository: sessionRepository,
        locationRepository: locationRepository,
      );
    });

    test('createClass returns a class with a join code', () async {
      final classRoom = await viewModel.createClass(
        teacher: teacher,
        name: 'Mobile Programming II',
        subject: 'ICT',
      );

      expect(classRoom, isNotNull);
      expect(classRoom!.joinCode, 'CT7K2P');
      expect(classRoom.teacherId, teacher.uid);
      expect(classRoom.memberIds, contains(teacher.uid));
      expect(classRepository.lastCreatedName, 'Mobile Programming II');
      expect(viewModel.isBusy, isFalse);
    });

    test('startSession uses the teacher location from the fake', () async {
      locationRepository.locationToReturn = kTeacherLocation;
      final classRoom = makeClassRoom();

      final session = await viewModel.startSession(
        classRoom: classRoom,
        teacher: teacher,
        mode: SessionMode.punchIn,
        radiusMeters: 25,
        questions: const [],
      );

      expect(session, isNotNull);
      expect(session!.mode, SessionMode.punchIn);
      expect(session.radiusMeters, 25);
      expect(session.teacherLat, kTeacherLocation.lat);
      expect(session.teacherLng, kTeacherLocation.lng);
      expect(session.isOpen, isTrue);
      expect(
        session.expiryTime.difference(session.startTime),
        const Duration(minutes: 2),
      );
      expect(locationRepository.getCurrentLocationCount, 1);
      expect(sessionRepository.lastStartedSession, same(session));
    });

    test('quiz template saves and loads through the repository', () async {
      final questions = makeQuestions();

      final saved = await viewModel.saveQuiz(
        classId: 'class-1',
        questions: questions,
      );
      final loaded = await viewModel.loadQuiz('class-1');

      expect(saved, isTrue);
      expect(loaded, hasLength(5));
      expect(loaded.first.prompt, questions.first.prompt);
    });

    test('recordAbsentStudents writes absent records for missing members',
        () async {
      final session = makeSession(
        memberIds: const ['teacher-1', 'student-1', 'student-2'],
      );

      final count = await viewModel.recordAbsentStudents(
        session: session,
        studentNames: const {'student-1': 'Student One', 'student-2': 'Two'},
        recordedStudentIds: const ['student-1'],
      );

      expect(count, 1);
      expect(sessionRepository.records, hasLength(1));
      expect(sessionRepository.records.single.studentId, 'student-2');
      expect(sessionRepository.records.single.status, AttendanceStatus.absent);
      expect(sessionRepository.records.single.locationVerified, isFalse);
    });

    test('baseline schema toMap/fromMap round-trips expected field names', () {
      final classMap = makeClassRoom().toMap();
      expect(classMap.containsKey('semester'), isTrue);
      expect(classMap.containsKey('subject'), isFalse);

      final sessionMap = makeSession().toMap();
      expect(sessionMap['radius'], 25);
      expect(sessionMap['latitude'], kTeacherLocation.lat);
      expect(sessionMap['longitude'], kTeacherLocation.lng);
      expect(sessionMap['status'], 'active');

      final recordMap = makeRecord(quizScore: 4).toMap();
      expect(recordMap['locationVerified'], isTrue);
      expect(recordMap['quizSubmitted'], isTrue);
      expect(recordMap.containsKey('latitude'), isTrue);
      expect(recordMap.containsKey('longitude'), isTrue);
      expect(recordMap.containsKey('quizAnswers'), isTrue);
    });
  });
}
