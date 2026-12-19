// Hand-written fake repositories for ClassTrack tests (P7).
//
// These fakes implement the abstract repository interfaces from
// the feature `domain/repo/` interfaces exactly as defined in the shared contract, so
// ViewModels and screens can be tested with no Firebase and no network.
// Each fake is configurable: set the values it should return (or the
// exception it should throw) before exercising the code under test, then
// assert on the calls it recorded afterwards.

import 'dart:async';

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/attendance/data/model/geo_point_dto.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';
import 'package:classtrack/feature/auth/domain/repo/auth_repo_interface.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';

// ---------------------------------------------------------------------------
// Shared sample data builders
// ---------------------------------------------------------------------------

/// The teacher location used by default in tests (Cairo, roughly).
const GeoPointData kTeacherLocation = GeoPointData(lat: 30.0, lng: 31.0);

/// A point about 1.1 km north of [kTeacherLocation] — far outside any
/// classroom radius used in these tests.
const GeoPointData kFarAwayLocation = GeoPointData(lat: 30.01, lng: 31.0);

AppUser makeTeacher({String uid = 'teacher-1'}) {
  return AppUser(
    uid: uid,
    email: 'teacher@example.com',
    name: 'Dr. Test Teacher',
    role: UserRole.teacher,
  );
}

AppUser makeStudent({String uid = 'student-1'}) {
  return AppUser(
    uid: uid,
    email: 'student@example.com',
    name: 'Test Student',
    role: UserRole.student,
    studentId: '20231508',
    section: '3',
  );
}

ClassRoom makeClassRoom({
  String id = 'class-1',
  String teacherId = 'teacher-1',
  List<String> memberIds = const ['teacher-1', 'student-1'],
}) {
  return ClassRoom(
    id: id,
    name: 'Mobile Programming II',
    subject: 'ICT',
    teacherId: teacherId,
    teacherName: 'Dr. Test Teacher',
    joinCode: 'CT7K2P',
    memberIds: memberIds,
  );
}

/// Five questions; the correct answer is always option A (index 0) and each
/// option label is unique so widget tests can tap a specific one.
List<QuizQuestion> makeQuestions() {
  return List<QuizQuestion>.generate(5, (i) {
    final n = i + 1;
    return QuizQuestion(
      prompt: 'Question $n?',
      options: ['Option $n A', 'Option $n B', 'Option $n C', 'Option $n D'],
      correctIndex: 0,
    );
  });
}

/// An active session by default: starts now, expires in 2 minutes, teacher
/// at [kTeacherLocation], radius 25 m. Pass [expiryTime] in the past to
/// build an expired session.
AttendanceSession makeSession({
  String id = 'session-1',
  SessionMode mode = SessionMode.punchIn,
  double radiusMeters = 25,
  DateTime? startTime,
  DateTime? expiryTime,
  List<QuizQuestion> questions = const [],
  bool isOpen = true,
  List<String> memberIds = const ['teacher-1', 'student-1'],
}) {
  final start = startTime ?? DateTime.now();
  return AttendanceSession(
    id: id,
    classId: 'class-1',
    className: 'Mobile Programming II',
    teacherId: 'teacher-1',
    mode: mode,
    radiusMeters: radiusMeters,
    teacherLat: kTeacherLocation.lat,
    teacherLng: kTeacherLocation.lng,
    startTime: start,
    expiryTime: expiryTime ?? start.add(const Duration(minutes: 2)),
    isOpen: isOpen,
    questions: questions,
    memberIds: memberIds,
  );
}

AttendanceRecord makeRecord({
  String sessionId = 'session-1',
  String studentId = 'student-1',
  AttendanceStatus status = AttendanceStatus.present,
  int? quizScore,
}) {
  return AttendanceRecord(
    id: '${sessionId}_$studentId',
    sessionId: sessionId,
    classId: 'class-1',
    teacherId: 'teacher-1',
    studentId: studentId,
    studentName: 'Test Student',
    studentCode: '20231508',
    status: status,
    distanceMeters: 3,
    lat: kTeacherLocation.lat,
    lng: kTeacherLocation.lng,
    recordedAt: DateTime.now(),
    quizScore: quizScore,
  );
}

// ---------------------------------------------------------------------------
// FakeAuthRepository
// ---------------------------------------------------------------------------

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.currentUser,
    this.userToReturn,
    this.exceptionToThrow,
  });

  /// The currently signed-in user; emitted by [authStateChanges].
  AppUser? currentUser;

  /// Returned by [signIn]/[signUp] when set. Otherwise a user is built from
  /// the arguments passed in.
  AppUser? userToReturn;

  /// When set, [signIn] and [signUp] throw this instead of succeeding.
  Object? exceptionToThrow;

  String? lastSignInEmail;
  int signOutCount = 0;

  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    lastSignInEmail = email;
    final error = exceptionToThrow;
    if (error != null) throw error;
    final user = userToReturn ??
        AppUser(
          uid: 'student-1',
          email: email,
          name: 'Test Student',
          role: UserRole.student,
          studentId: '20231508',
          section: '3',
        );
    currentUser = user;
    _controller.add(user);
    return user;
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
    final error = exceptionToThrow;
    if (error != null) throw error;
    final user = userToReturn ??
        AppUser(
          uid: role == UserRole.teacher ? 'teacher-1' : 'student-1',
          email: email,
          name: name,
          role: role,
          studentId: studentId,
          section: section,
        );
    currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    currentUser = null;
    _controller.add(null);
  }

  Future<void> close() => _controller.close();
}

// ---------------------------------------------------------------------------
// FakeClassRepository
// ---------------------------------------------------------------------------

class FakeClassRepository implements ClassRepository {
  FakeClassRepository({
    List<ClassRoom> teacherClasses = const [],
    List<ClassRoom> studentClasses = const [],
    this.classToCreate,
    this.classToJoin,
    this.exceptionToThrow,
  })  : teacherClasses = List<ClassRoom>.of(teacherClasses),
        studentClasses = List<ClassRoom>.of(studentClasses);

  /// Classes emitted by [watchTeacherClasses].
  final List<ClassRoom> teacherClasses;

  /// Classes emitted by [watchStudentClasses].
  final List<ClassRoom> studentClasses;

  /// Returned by [createClass] when set; otherwise a class is built from
  /// the arguments (join code `CT7K2P`).
  ClassRoom? classToCreate;

  /// Returned by [joinClassByCode] when set.
  ClassRoom? classToJoin;

  /// When set, [createClass] and [joinClassByCode] throw this.
  Object? exceptionToThrow;

  String? lastCreatedName;
  String? lastCreatedSubject;
  String? lastJoinCode;

  @override
  Stream<List<ClassRoom>> watchTeacherClasses(String teacherId) {
    return Stream<List<ClassRoom>>.value(teacherClasses);
  }

  @override
  Stream<List<ClassRoom>> watchStudentClasses(String studentId) {
    return Stream<List<ClassRoom>>.value(studentClasses);
  }

  @override
  Future<ClassRoom> createClass({
    required AppUser teacher,
    required String name,
    required String subject,
  }) async {
    lastCreatedName = name;
    lastCreatedSubject = subject;
    final error = exceptionToThrow;
    if (error != null) throw error;
    final created = classToCreate ??
        ClassRoom(
          id: 'class-1',
          name: name,
          subject: subject,
          teacherId: teacher.uid,
          teacherName: teacher.name,
          joinCode: 'CT7K2P',
          memberIds: [teacher.uid],
        );
    teacherClasses.add(created);
    return created;
  }

  @override
  Future<ClassRoom> joinClassByCode({
    required AppUser student,
    required String code,
  }) async {
    lastJoinCode = code;
    final error = exceptionToThrow;
    if (error != null) throw error;
    final joined =
        classToJoin ?? makeClassRoom(memberIds: ['teacher-1', student.uid]);
    studentClasses.add(joined);
    return joined;
  }

  @override
  Future<Map<String, String>> fetchStudentNamesForClass(String classId) async {
    return const <String, String>{
      'student-1': 'Test Student',
      'student-2': 'Student Two',
      'student-3': 'Student Three',
    };
  }
}

// ---------------------------------------------------------------------------
// FakeSessionRepository
// ---------------------------------------------------------------------------

class FakeSessionRepository implements SessionRepository {
  FakeSessionRepository({
    this.activeSession,
    this.existingRecord,
    List<AttendanceRecord> records = const [],
    List<QuizQuestion> quizTemplate = const [],
    this.exceptionToThrow,
    DateTime Function()? clock,
  })  : records = List<AttendanceRecord>.of(records),
        quizTemplate = List<QuizQuestion>.of(quizTemplate),
        _clock = clock ?? DateTime.now;

  /// Session emitted by [watchActiveSessionForClass] / [watchSession], and
  /// replaced by the session built in [startSession].
  AttendanceSession? activeSession;

  /// Returned by [getRecord] (the one-record-per-student check). Also set
  /// by [submitRecord], so a second attempt sees the first record.
  AttendanceRecord? existingRecord;

  /// All records saved through [submitRecord], plus any seeded records.
  /// Emitted by [watchRecords].
  final List<AttendanceRecord> records;

  /// Template returned by [loadQuizTemplate]; updated by [saveQuizTemplate].
  List<QuizQuestion> quizTemplate;

  /// When set, [startSession] throws this.
  Object? exceptionToThrow;

  final DateTime Function() _clock;

  AttendanceSession? lastStartedSession;
  String? lastSavedQuizClassId;
  final List<String> endedSessionIds = [];

  @override
  Future<AttendanceSession> startSession({
    required ClassRoom classRoom,
    required AppUser teacher,
    required SessionMode mode,
    required double radiusMeters,
    required GeoPointData teacherLocation,
    List<QuizQuestion> questions = const [],
  }) async {
    final error = exceptionToThrow;
    if (error != null) throw error;
    final now = _clock();
    final session = AttendanceSession(
      id: 'session-1',
      classId: classRoom.id,
      className: classRoom.name,
      teacherId: teacher.uid,
      mode: mode,
      radiusMeters: radiusMeters,
      teacherLat: teacherLocation.lat,
      teacherLng: teacherLocation.lng,
      startTime: now,
      expiryTime: now.add(const Duration(minutes: 2)),
      isOpen: true,
      questions: questions,
      memberIds: classRoom.memberIds,
    );
    lastStartedSession = session;
    activeSession = session;
    return session;
  }

  @override
  Stream<AttendanceSession?> watchActiveSessionForClass({
    required String classId,
    required String studentId,
  }) {
    return Stream<AttendanceSession?>.value(activeSession);
  }

  @override
  Stream<AttendanceSession> watchSession(String sessionId) {
    final session = activeSession;
    if (session == null) {
      return Stream<AttendanceSession>.error(
        StateError('FakeSessionRepository: no activeSession configured'),
      );
    }
    return Stream<AttendanceSession>.value(session);
  }

  @override
  Future<void> endSession(String sessionId) async {
    endedSessionIds.add(sessionId);
  }

  @override
  Future<void> saveQuizTemplate({
    required String classId,
    required List<QuizQuestion> questions,
  }) async {
    lastSavedQuizClassId = classId;
    quizTemplate = List<QuizQuestion>.of(questions);
  }

  @override
  Future<List<QuizQuestion>> loadQuizTemplate(String classId) async {
    return quizTemplate;
  }

  @override
  Future<AttendanceRecord?> getRecord({
    required String sessionId,
    required String studentId,
  }) async {
    final record = existingRecord;
    if (record == null) return null;
    if (record.sessionId != sessionId || record.studentId != studentId) {
      return null;
    }
    return record;
  }

  @override
  Future<AttendanceRecord> submitRecord({
    required AttendanceSession session,
    required AppUser student,
    required GeoPointData location,
    required double distanceMeters,
    required AttendanceStatus status,
    bool? locationVerified,
    bool? quizSubmitted,
    int? quizScore,
    List<int>? quizAnswers,
  }) async {
    final record = AttendanceRecord(
      id: '${session.id}_${student.uid}',
      sessionId: session.id,
      classId: session.classId,
      teacherId: session.teacherId,
      studentId: student.uid,
      studentName: student.name,
      studentCode: student.studentId,
      status: status,
      distanceMeters: distanceMeters,
      lat: location.lat,
      lng: location.lng,
      recordedAt: _clock(),
      locationVerified:
          locationVerified ?? (status == AttendanceStatus.present),
      quizSubmitted: quizSubmitted ?? (session.mode == SessionMode.quiz),
      quizScore: quizScore,
      quizAnswers: quizAnswers,
    );
    records.add(record);
    existingRecord = record;
    return record;
  }

  @override
  Stream<List<AttendanceRecord>> watchRecords({
    required String sessionId,
    required String teacherId,
  }) {
    return Stream<List<AttendanceRecord>>.value(records);
  }

  @override
  Stream<List<AttendanceSession>> watchClassSessions({
    required String classId,
    required String teacherId,
  }) {
    final session = activeSession;
    return Stream<List<AttendanceSession>>.value(
      session == null ? const <AttendanceSession>[] : <AttendanceSession>[session],
    );
  }

  @override
  Future<List<AttendanceRecord>> loadRecordsForClass({
    required String classId,
    required String teacherId,
  }) async {
    return List<AttendanceRecord>.of(records);
  }

  @override
  Stream<List<AttendanceRecord>> watchStudentRecords(String studentId) {
    return Stream<List<AttendanceRecord>>.value(
      records.where((r) => r.studentId == studentId).toList(),
    );
  }

  @override
  Future<int> recordAbsentStudents({
    required AttendanceSession session,
    required Map<String, String> studentNames,
    required Iterable<String> recordedStudentIds,
  }) async {
    final recorded = recordedStudentIds.toSet();
    int created = 0;
    for (final studentId in session.memberIds) {
      if (studentId == session.teacherId || recorded.contains(studentId)) {
        continue;
      }
      final record = AttendanceRecord(
        id: '${session.id}_$studentId',
        sessionId: session.id,
        classId: session.classId,
        teacherId: session.teacherId,
        studentId: studentId,
        studentName: studentNames[studentId] ?? studentId,
        status: AttendanceStatus.absent,
        distanceMeters: 0,
        lat: session.teacherLat,
        lng: session.teacherLng,
        recordedAt: _clock(),
        locationVerified: false,
        quizSubmitted: false,
      );
      records.add(record);
      created++;
    }
    return created;
  }
}

// ---------------------------------------------------------------------------
// FakeLocationRepository
// ---------------------------------------------------------------------------

class FakeLocationRepository implements LocationRepository {
  FakeLocationRepository({
    this.locationToReturn = kTeacherLocation,
    this.exceptionToThrow,
  });

  /// Returned by [getCurrentLocation] when [exceptionToThrow] is null.
  /// Defaults to the teacher location (distance 0 — inside the radius).
  GeoPointData locationToReturn;

  /// When set, [getCurrentLocation] throws this [LocationException]
  /// (permission denied, location service off, ...).
  LocationException? exceptionToThrow;

  int getCurrentLocationCount = 0;
  int openLocationSettingsCount = 0;
  int openAppSettingsCount = 0;

  @override
  Future<GeoPointData> getCurrentLocation() async {
    getCurrentLocationCount++;
    final error = exceptionToThrow;
    if (error != null) throw error;
    return locationToReturn;
  }

  @override
  Future<void> openLocationSettings() async {
    openLocationSettingsCount++;
  }

  @override
  Future<void> openAppSettings() async {
    openAppSettingsCount++;
  }
}
