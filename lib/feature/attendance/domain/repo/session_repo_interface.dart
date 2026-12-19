import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/attendance/data/model/geo_point_dto.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';

/// Attendance sessions, quiz templates and attendance records.
///
/// Firestore layout:
/// - `attendance_sessions/{id}` — two-minute session with a snapshot of
///   the class `memberIds`, so only those students can see/submit.
/// - `classes/{classId}/quiz_templates/default` — saved Mode 2 quiz.
/// - `attendance_records/{sessionId}_{uid}` — one immutable record per
///   student per session; `recordedAt` is a server timestamp so the
///   security rules can enforce the expiry with the server clock.
abstract class SessionRepository {
  Future<AttendanceSession> startSession({
    required ClassRoom classRoom,
    required AppUser teacher,
    required SessionMode mode,
    required double radiusMeters,
    required GeoPointData teacherLocation,
    List<QuizQuestion> questions = const <QuizQuestion>[],
  });

  /// Latest open session for [classId] that includes [studentId], or
  /// `null` when there is none. A just-expired session is still
  /// emitted so the UI can show the expired state; check
  /// [AttendanceSession.isActiveAt] before allowing a submission.
  Stream<AttendanceSession?> watchActiveSessionForClass({
    required String classId,
    required String studentId,
  });

  Stream<AttendanceSession> watchSession(String sessionId);

  Future<void> endSession(String sessionId);

  Future<void> saveQuizTemplate({
    required String classId,
    required List<QuizQuestion> questions,
  });

  /// Saved quiz for the class, or an empty list when none exists yet.
  Future<List<QuizQuestion>> loadQuizTemplate(String classId);

  Future<AttendanceRecord?> getRecord({
    required String sessionId,
    required String studentId,
  });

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
  });

  Stream<List<AttendanceRecord>> watchRecords({
    required String sessionId,
    required String teacherId,
  });

  /// All sessions (active and ended) created for [classId], newest first.
  Stream<List<AttendanceSession>> watchClassSessions({
    required String classId,
    required String teacherId,
  });

  /// All attendance records across sessions of [classId] for reports.
  Future<List<AttendanceRecord>> loadRecordsForClass({
    required String classId,
    required String teacherId,
  });

  /// All attendance records belonging to [studentId], newest first.
  Stream<List<AttendanceRecord>> watchStudentRecords(String studentId);

  /// Writes `absent` records for enrolled students in [session] who have not
  /// submitted before the session closed. Returns how many records were created.
  Future<int> recordAbsentStudents({
    required AttendanceSession session,
    required Map<String, String> studentNames,
    required Iterable<String> recordedStudentIds,
  });
}
