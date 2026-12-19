import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';
import 'package:flutter/foundation.dart';

/// ViewModel for teacher flows: classes, sessions, quiz templates, reports,
/// and the live attendance dashboard.
class TeacherViewModel extends ChangeNotifier {
  TeacherViewModel({
    required ClassRepository classRepository,
    required SessionRepository sessionRepository,
    required LocationRepository locationRepository,
  })  : _classRepository = classRepository,
        _sessionRepository = sessionRepository,
        _locationRepository = locationRepository;

  final ClassRepository _classRepository;
  final SessionRepository _sessionRepository;
  final LocationRepository _locationRepository;

  bool isBusy = false;
  String? error;

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  Stream<List<ClassRoom>> classesFor(String teacherId) =>
      _classRepository.watchTeacherClasses(teacherId);

  Stream<List<AttendanceRecord>> recordsFor({
    required String sessionId,
    required String teacherId,
  }) =>
      _sessionRepository.watchRecords(
        sessionId: sessionId,
        teacherId: teacherId,
      );

  Stream<AttendanceSession> watchSession(String sessionId) =>
      _sessionRepository.watchSession(sessionId);

  Stream<List<AttendanceSession>> classSessionsFor({
    required String classId,
    required String teacherId,
  }) =>
      _sessionRepository.watchClassSessions(
        classId: classId,
        teacherId: teacherId,
      );

  Future<ClassRoom?> createClass({
    required AppUser teacher,
    required String name,
    required String subject,
  }) =>
      _runBusy<ClassRoom?>(
        fallbackError: 'Could not create the class. Check your connection.',
        onError: () => null,
        action: () => _classRepository.createClass(
          teacher: teacher,
          name: name,
          subject: subject,
        ),
      );

  Future<AttendanceSession?> startSession({
    required ClassRoom classRoom,
    required AppUser teacher,
    required SessionMode mode,
    required double radiusMeters,
    List<QuizQuestion> questions = const <QuizQuestion>[],
  }) =>
      _runBusy<AttendanceSession?>(
        fallbackError: 'Could not start the session. Check your connection.',
        onError: () => null,
        action: () async {
          final teacherLocation = await _locationRepository.getCurrentLocation();
          return _sessionRepository.startSession(
            classRoom: classRoom,
            teacher: teacher,
            mode: mode,
            radiusMeters: radiusMeters,
            teacherLocation: teacherLocation,
            questions: questions,
          );
        },
      );

  Future<bool> saveQuiz({
    required String classId,
    required List<QuizQuestion> questions,
  }) =>
      _runBusy<bool>(
        fallbackError: 'Could not save the quiz. Check your connection.',
        onError: () => false,
        action: () async {
          await _sessionRepository.saveQuizTemplate(
            classId: classId,
            questions: questions,
          );
          return true;
        },
      );

  Future<void> endSession(String sessionId) => _runBusy<void>(
        fallbackError: 'Could not end the session. Check your connection.',
        onError: () {},
        action: () => _sessionRepository.endSession(sessionId),
      );

  Future<int> recordAbsentStudents({
    required AttendanceSession session,
    required Map<String, String> studentNames,
    required Iterable<String> recordedStudentIds,
  }) =>
      _runBusy<int>(
        fallbackError: 'Could not save absent records. Check your connection.',
        onError: () => 0,
        action: () => _sessionRepository.recordAbsentStudents(
          session: session,
          studentNames: studentNames,
          recordedStudentIds: recordedStudentIds,
        ),
      );

  Future<List<QuizQuestion>> loadQuiz(String classId) => _guard(
        fallbackError: 'Could not load the saved quiz.',
        fallbackValue: const <QuizQuestion>[],
        action: () => _sessionRepository.loadQuizTemplate(classId),
      );

  Future<Map<String, String>> fetchStudentNames(String classId) => _guard(
        fallbackError: 'Could not load student names.',
        fallbackValue: const <String, String>{},
        action: () => _classRepository.fetchStudentNamesForClass(classId),
      );

  Future<List<AttendanceRecord>> loadClassRecords({
    required String classId,
    required String teacherId,
  }) =>
      _guard(
        fallbackError: 'Could not load class attendance records.',
        fallbackValue: const <AttendanceRecord>[],
        action: () => _sessionRepository.loadRecordsForClass(
          classId: classId,
          teacherId: teacherId,
        ),
      );

  Future<T> _runBusy<T>({
    required String fallbackError,
    required T Function() onError,
    required Future<T> Function() action,
  }) async {
    isBusy = true;
    error = null;
    notifyListeners();
    try {
      return await action();
    } on AppException catch (e) {
      error = e.message;
      return onError();
    } catch (_) {
      error = fallbackError;
      return onError();
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<T> _guard<T>({
    required String fallbackError,
    required T fallbackValue,
    required Future<T> Function() action,
  }) async {
    try {
      return await action();
    } on AppException catch (e) {
      error = e.message;
      notifyListeners();
      return fallbackValue;
    } catch (_) {
      error = fallbackError;
      notifyListeners();
      return fallbackValue;
    }
  }
}
