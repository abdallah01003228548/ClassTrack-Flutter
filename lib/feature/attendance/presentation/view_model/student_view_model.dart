import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/domain/repo/location_repo_interface.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';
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

/// ViewModel for everything a student does: joining classes, punch-in, quiz,
/// and attendance history.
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

  bool isBusy = false;
  String? error;

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  Stream<List<ClassRoom>> classesFor(String studentId) =>
      _classRepository.watchStudentClasses(studentId);

  Stream<AttendanceSession?> activeSessionFor({
    required String classId,
    required String studentId,
  }) =>
      _sessionRepository.watchActiveSessionForClass(
        classId: classId,
        studentId: studentId,
      );

  Stream<List<AttendanceRecord>> attendanceHistoryFor(String studentId) =>
      _sessionRepository.watchStudentRecords(studentId);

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

  /// Mode 1: verify session, membership, duplicate, GPS, and radius.
  Future<PunchOutcome> punchIn({
    required AttendanceSession session,
    required AppUser student,
  }) =>
      _submitAttempt(
        session: session,
        student: student,
        quizSubmitted: false,
      );

  /// Mode 2: same validation order as Mode 1, plus quiz scoring and answers.
  Future<QuizOutcome> submitQuiz({
    required AttendanceSession session,
    required AppUser student,
    required List<int?> answers,
  }) async {
    final int score = calculateQuizScore(
      questions: session.questions,
      answers: answers,
    );
    final PunchOutcome outcome = await _submitAttempt(
      session: session,
      student: student,
      quizSubmitted: true,
      quizScore: score,
      quizAnswers: answers.map((int? a) => a ?? -1).toList(),
    );
    return QuizOutcome(
      decision: outcome.decision,
      score: outcome.record?.quizScore ?? score,
      distanceMeters: outcome.distanceMeters,
      record: outcome.record,
    );
  }

  /// Shared Section 7 validation pipeline:
  /// 1) session active → 2) enrolled → 3) duplicate → 4) GPS → 5) radius.
  Future<PunchOutcome> _submitAttempt({
    required AttendanceSession session,
    required AppUser student,
    required bool quizSubmitted,
    int? quizScore,
    List<int>? quizAnswers,
  }) async {
    _setBusy(true);
    try {
      if (!session.isOpen ||
          isSessionExpired(
            expiryTime: session.expiryTime,
            now: DateTime.now(),
          )) {
        return const PunchOutcome(decision: PunchDecision.expired);
      }
      if (!session.memberIds.contains(student.uid)) {
        throw const AppException('You are not enrolled in this class session.');
      }

      final AttendanceRecord? existing = await _sessionRepository.getRecord(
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
      final double distance = haversineMeters(
        lat1: location.lat,
        lng1: location.lng,
        lat2: session.teacherLat,
        lng2: session.teacherLng,
        alt1: location.altitude,
        alt2: session.teacherAlt,
      );
      final PunchDecision decision = decidePunch(
        distanceMeters: distance,
        radiusMeters: session.radiusMeters,
        expiryTime: session.expiryTime,
        now: DateTime.now(),
        alreadyRecorded: false,
      );
      if (decision == PunchDecision.expired || !session.isOpen) {
        return PunchOutcome(
          decision: PunchDecision.expired,
          distanceMeters: distance,
        );
      }

      final bool verified = decision == PunchDecision.accepted;
      final AttendanceRecord record = await _sessionRepository.submitRecord(
        session: session,
        student: student,
        location: location,
        distanceMeters: distance,
        status: verified ? AttendanceStatus.present : AttendanceStatus.rejected,
        locationVerified: verified,
        quizSubmitted: quizSubmitted,
        quizScore: quizScore,
        quizAnswers: quizAnswers,
      );
      return PunchOutcome(
        decision: decision,
        distanceMeters: distance,
        record: record,
      );
    } on AppException catch (e) {
      error = e.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> openLocationSettings() =>
      _locationRepository.openLocationSettings();

  Future<void> openAppSettings() => _locationRepository.openAppSettings();

  void _setBusy(bool value) {
    isBusy = value;
    if (value) error = null;
    notifyListeners();
  }
}
