import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';
import 'package:flutter/foundation.dart';

/// Result of a Mode 1 (location punch-in) attempt.
class PunchOutcome {
  const PunchOutcome({
    required this.decision,
    this.distanceMeters,
    this.record,
  });

  final PunchDecision decision;
  final double? distanceMeters;
  final AttendanceRecord? record;
}

/// Result of a Mode 2 (location quiz) submission.
class QuizOutcome {
  const QuizOutcome({
    required this.decision,
    required this.score,
    this.distanceMeters,
    this.record,
  });

  final PunchDecision decision;
  final int score;
  final double? distanceMeters;
  final AttendanceRecord? record;
}

/// ViewModel for everything a student does: joining classes, punch-in and
/// the attendance quiz.
///
/// Location problems are thrown as [LocationException] so the view can show
/// the matching state card (permission needed / GPS off / open settings).
/// Every other outcome is returned as a [PunchOutcome] / [QuizOutcome].
class StudentViewModel extends ChangeNotifier {
  StudentViewModel({
    required ClassRepository classRepository,
    required SessionRepository sessionRepository,
    required LocationRepository locationRepository,
  })  : _classRepository = classRepository,
        _sessionRepository = sessionRepository,
        _locationRepository = locationRepository;

  final ClassRepository _classRepository;
  final SessionRepository _sessionRepository;
  final LocationRepository _locationRepository;

  /// True while a join / punch-in / quiz request is running.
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

  Stream<List<ClassRoom>> classesFor(String studentId) {
    return _classRepository.watchStudentClasses(studentId);
  }

  Future<ClassRoom?> joinByCode({
    required AppUser student,
    required String code,
  }) async {
    _setBusy(true);
    try {
      return await _classRepository.joinClassByCode(
        student: student,
        code: code,
      );
    } on AppException catch (e) {
      error = e.message;
      return null;
    } catch (_) {
      error = 'Could not join the class. Check your connection.';
      return null;
    } finally {
      _setBusy(false);
    }
  }

  Stream<AttendanceSession?> activeSessionFor({
    required String classId,
    required String studentId,
  }) {
    return _sessionRepository.watchActiveSessionForClass(
      classId: classId,
      studentId: studentId,
    );
  }

  /// Mode 1: verify the student's location and record attendance.
  ///
  /// Order of checks (see `decidePunch`): already recorded, then expired,
  /// then inside/outside the allowed radius. An outside attempt still
  /// saves a `rejected` record so the teacher sees it on the dashboard;
  /// an expired attempt saves nothing.
  ///
  /// Throws [LocationException] for permission / GPS problems.
  Future<PunchOutcome> punchIn({
    required AttendanceSession session,
    required AppUser student,
  }) async {
    _setBusy(true);
    try {
      final existing = await _sessionRepository.getRecord(
        sessionId: session.id,
        studentId: student.uid,
      );
      if (existing != null) {
        return PunchOutcome(
          decision: PunchDecision.alreadyRecorded,
          distanceMeters: existing.distanceMeters,
          record: existing,
        );
      }

      final location = await _locationRepository.getCurrentLocation();
      final distance = haversineMeters(
        lat1: location.lat,
        lng1: location.lng,
        lat2: session.teacherLat,
        lng2: session.teacherLng,
      );
      final decision = decidePunch(
        distanceMeters: distance,
        radiusMeters: session.radiusMeters,
        expiryTime: session.expiryTime,
        now: DateTime.now(),
        alreadyRecorded: false,
      );
      if (decision == PunchDecision.expired) {
        return PunchOutcome(decision: decision, distanceMeters: distance);
      }

      final record = await _sessionRepository.submitRecord(
        session: session,
        student: student,
        location: location,
        distanceMeters: distance,
        status: decision == PunchDecision.accepted
            ? AttendanceStatus.present
            : AttendanceStatus.rejected,
      );
      return PunchOutcome(
        decision: decision,
        distanceMeters: distance,
        record: record,
      );
    } on LocationException catch (e) {
      error = e.message;
      rethrow;
    } on AppException catch (e) {
      error = e.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  /// Mode 2: score the quiz, verify location, and record attendance.
  ///
  /// The student is `present` only when inside the radius before expiry.
  /// An outside submission saves a `rejected` record that still carries
  /// the quiz score. Expired / already-recorded submissions save nothing.
  ///
  /// Throws [LocationException] for permission / GPS problems.
  Future<QuizOutcome> submitQuiz({
    required AttendanceSession session,
    required AppUser student,
    required List<int?> answers,
  }) async {
    _setBusy(true);
    try {
      final score = calculateQuizScore(
        questions: session.questions,
        answers: answers,
      );

      final existing = await _sessionRepository.getRecord(
        sessionId: session.id,
        studentId: student.uid,
      );
      if (existing != null) {
        return QuizOutcome(
          decision: PunchDecision.alreadyRecorded,
          score: existing.quizScore ?? score,
          distanceMeters: existing.distanceMeters,
          record: existing,
        );
      }

      final location = await _locationRepository.getCurrentLocation();
      final distance = haversineMeters(
        lat1: location.lat,
        lng1: location.lng,
        lat2: session.teacherLat,
        lng2: session.teacherLng,
      );
      final decision = decidePunch(
        distanceMeters: distance,
        radiusMeters: session.radiusMeters,
        expiryTime: session.expiryTime,
        now: DateTime.now(),
        alreadyRecorded: false,
      );
      if (decision == PunchDecision.expired) {
        return QuizOutcome(
          decision: decision,
          score: score,
          distanceMeters: distance,
        );
      }

      final record = await _sessionRepository.submitRecord(
        session: session,
        student: student,
        location: location,
        distanceMeters: distance,
        status: decision == PunchDecision.accepted
            ? AttendanceStatus.present
            : AttendanceStatus.rejected,
        quizScore: score,
      );
      return QuizOutcome(
        decision: decision,
        score: score,
        distanceMeters: distance,
        record: record,
      );
    } on LocationException catch (e) {
      error = e.message;
      rethrow;
    } on AppException catch (e) {
      error = e.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> openLocationSettings() {
    return _locationRepository.openLocationSettings();
  }

  Future<void> openAppSettings() {
    return _locationRepository.openAppSettings();
  }

  void _setBusy(bool value) {
    isBusy = value;
    if (value) {
      error = null;
    }
    notifyListeners();
  }
}
