import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';
import 'package:flutter/foundation.dart';

/// ViewModel for everything a teacher does: classes, sessions, quiz
/// templates and the live attendance dashboard.
///
/// Views never touch Firestore or GPS directly; they call this class, which
/// delegates to the injected repositories.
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

  /// True while a create / start / save request is running.
  bool isBusy = false;

  /// Last user-friendly error message, if any.
  String? error;

  void clearError() {
    if (error == null) {
      return;
    }
    error = null;
    notifyListeners();
  }

  Stream<List<ClassRoom>> classesFor(String teacherId) {
    return _classRepository.watchTeacherClasses(teacherId);
  }

  Future<ClassRoom?> createClass({
    required AppUser teacher,
    required String name,
    required String subject,
  }) async {
    _setBusy(true);
    try {
      return await _classRepository.createClass(
        teacher: teacher,
        name: name,
        subject: subject,
      );
    } on AppException catch (e) {
      error = e.message;
      return null;
    } catch (_) {
      error = 'Could not create the class. Check your connection.';
      return null;
    } finally {
      _setBusy(false);
    }
  }

  /// Captures the teacher's current GPS location, then starts a 2-minute
  /// attendance session centred on that location.
  Future<AttendanceSession?> startSession({
    required ClassRoom classRoom,
    required AppUser teacher,
    required SessionMode mode,
    required double radiusMeters,
    List<QuizQuestion> questions = const <QuizQuestion>[],
  }) async {
    _setBusy(true);
    try {
      final teacherLocation = await _locationRepository.getCurrentLocation();
      return await _sessionRepository.startSession(
        classRoom: classRoom,
        teacher: teacher,
        mode: mode,
        radiusMeters: radiusMeters,
        teacherLocation: teacherLocation,
        questions: questions,
      );
    } on AppException catch (e) {
      // Includes LocationException (permission / GPS off) with a clear
      // message the view can show.
      error = e.message;
      return null;
    } catch (_) {
      error = 'Could not start the session. Check your connection.';
      return null;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> saveQuiz({
    required String classId,
    required List<QuizQuestion> questions,
  }) async {
    _setBusy(true);
    try {
      await _sessionRepository.saveQuizTemplate(
        classId: classId,
        questions: questions,
      );
      return true;
    } on AppException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Could not save the quiz. Check your connection.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<List<QuizQuestion>> loadQuiz(String classId) async {
    try {
      return await _sessionRepository.loadQuizTemplate(classId);
    } on AppException catch (e) {
      error = e.message;
      notifyListeners();
      return const <QuizQuestion>[];
    } catch (_) {
      error = 'Could not load the saved quiz.';
      notifyListeners();
      return const <QuizQuestion>[];
    }
  }

  Future<void> endSession(String sessionId) async {
    _setBusy(true);
    try {
      await _sessionRepository.endSession(sessionId);
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not end the session. Check your connection.';
    } finally {
      _setBusy(false);
    }
  }

  Stream<List<AttendanceRecord>> recordsFor({
    required String sessionId,
    required String teacherId,
  }) {
    return _sessionRepository.watchRecords(
      sessionId: sessionId,
      teacherId: teacherId,
    );
  }

  Stream<AttendanceSession> watchSession(String sessionId) {
    return _sessionRepository.watchSession(sessionId);
  }

  Stream<List<AttendanceSession>> classSessionsFor({
    required String classId,
    required String teacherId,
  }) {
    return _sessionRepository.watchClassSessions(
      classId: classId,
      teacherId: teacherId,
    );
  }

  Future<Map<String, String>> fetchStudentNames(String classId) async {
    try {
      return await _classRepository.fetchStudentNamesForClass(classId);
    } on AppException catch (e) {
      error = e.message;
      notifyListeners();
      return const <String, String>{};
    } catch (_) {
      return const <String, String>{};
    }
  }

  Future<List<AttendanceRecord>> loadClassRecords({
    required String classId,
    required String teacherId,
  }) async {
    try {
      return await _sessionRepository.loadRecordsForClass(
        classId: classId,
        teacherId: teacherId,
      );
    } on AppException catch (e) {
      error = e.message;
      notifyListeners();
      return const <AttendanceRecord>[];
    } catch (_) {
      error = 'Could not load class attendance records.';
      notifyListeners();
      return const <AttendanceRecord>[];
    }
  }

  Future<int> recordAbsentStudents({
    required AttendanceSession session,
    required Map<String, String> studentNames,
    required Iterable<String> recordedStudentIds,
  }) async {
    _setBusy(true);
    try {
      return await _sessionRepository.recordAbsentStudents(
        session: session,
        studentNames: studentNames,
        recordedStudentIds: recordedStudentIds,
      );
    } on AppException catch (e) {
      error = e.message;
      return 0;
    } catch (_) {
      error = 'Could not save absent records. Check your connection.';
      return 0;
    } finally {
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    isBusy = value;
    if (value) {
      error = null;
    }
    notifyListeners();
  }
}
