import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/error/firebase_error_mapper.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/data/model/geo_point_dto.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';

part 'session_quiz_part.dart';
part 'session_records_part.dart';

/// Firebase implementation of [SessionRepository].
///
/// Split into session lifecycle here, quiz templates in `session_quiz_part.dart`,
/// and attendance record / history / absent operations in
/// `session_records_part.dart`.
class FirebaseSessionRepository implements SessionRepository {
  FirebaseSessionRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _firestore.collection('attendance_sessions');
  CollectionReference<Map<String, dynamic>> get _records =>
      _firestore.collection('attendance_records');

  DocumentReference<Map<String, dynamic>> _quizTemplate(String classId) {
    return _firestore
        .collection('classes')
        .doc(classId)
        .collection('quiz_templates')
        .doc('default');
  }

  @override
  Future<AttendanceSession> startSession({
    required ClassRoom classRoom,
    required AppUser teacher,
    required SessionMode mode,
    required double radiusMeters,
    required GeoPointData teacherLocation,
    List<QuizQuestion> questions = const <QuizQuestion>[],
  }) async {
    if (radiusMeters < 2 || radiusMeters > 200) {
      throw const AppException(
        'Choose an attendance radius between 2 and 200 metres.',
      );
    }
    if (mode == SessionMode.quiz && questions.length != quizQuestionCount) {
      throw const AppException(
        'Add exactly 5 quiz questions before starting a quiz session.',
      );
    }

    final DateTime startTime = DateTime.now();
    try {
      final DocumentSnapshot<Map<String, dynamic>> classSnap =
          await _firestore.collection('classes').doc(classRoom.id).get();
      final Map<String, dynamic>? classData = classSnap.data();
      if (!classSnap.exists || classData == null) {
        throw const AppException('This class no longer exists.');
      }
      final String freshClassName =
          (classData['name'] as String?) ?? classRoom.name;
      final Object? rawMembers = classData['memberIds'];
      final List<String> freshMemberIds = rawMembers is List
          ? rawMembers.whereType<String>().toList()
          : List<String>.of(classRoom.memberIds);

      final DocumentReference<Map<String, dynamic>> ref = _sessions.doc();
      final AttendanceSession session = AttendanceSession(
        id: ref.id,
        classId: classRoom.id,
        className: freshClassName,
        teacherId: teacher.uid,
        mode: mode,
        radiusMeters: radiusMeters,
        teacherLat: teacherLocation.lat,
        teacherLng: teacherLocation.lng,
        teacherAlt: teacherLocation.altitude,
        startTime: startTime,
        expiryTime: startTime.add(const Duration(minutes: 2)),
        isOpen: true,
        questions: mode == SessionMode.quiz ? questions : const <QuizQuestion>[],
        memberIds: freshMemberIds,
      );

      await ref.set(<String, dynamic>{
        ...session.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return session;
    } on AppException {
      rethrow;
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
  }

  @override
  Stream<AttendanceSession?> watchActiveSessionForClass({
    required String classId,
    required String studentId,
  }) {
    return _sessions
        .where('classId', isEqualTo: classId)
        .where('status', isEqualTo: 'active')
        .where('memberIds', arrayContains: studentId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      if (snapshot.docs.isEmpty) return null;
      final List<AttendanceSession> sessions = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AttendanceSession.fromMap(doc.id, doc.data()),
          )
          .toList()
        ..sort((a, b) => b.startTime.compareTo(a.startTime));
      return sessions.first;
    }).handleError((Object error, StackTrace stackTrace) {
      throw AppException(_message(error));
    });
  }

  @override
  Stream<AttendanceSession> watchSession(String sessionId) {
    return _sessions.doc(sessionId).snapshots().map((snapshot) {
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw const AppException('This session no longer exists.');
      }
      return AttendanceSession.fromMap(snapshot.id, data);
    }).handleError((Object error, StackTrace stackTrace) {
      if (error is AppException) throw error;
      throw AppException(_message(error));
    });
  }

  @override
  Future<void> endSession(String sessionId) async {
    try {
      await _sessions.doc(sessionId).update(<String, dynamic>{
        'status': 'closed',
      });
    } on FirebaseException catch (error) {
      throw AppException(
        error.code == 'not-found'
            ? 'This session no longer exists.'
            : _message(error),
      );
    }
  }

  @override
  Future<void> saveQuizTemplate({
    required String classId,
    required List<QuizQuestion> questions,
  }) async =>
      _saveQuizTemplateImpl(this, classId, questions);

  @override
  Future<List<QuizQuestion>> loadQuizTemplate(String classId) async =>
      _loadQuizTemplateImpl(this, classId);

  @override
  Future<AttendanceRecord?> getRecord({
    required String sessionId,
    required String studentId,
  }) =>
      _getRecordImpl(this, sessionId, studentId);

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
  }) =>
      _submitRecordImpl(
        this,
        session: session,
        student: student,
        location: location,
        distanceMeters: distanceMeters,
        status: status,
        locationVerified: locationVerified,
        quizSubmitted: quizSubmitted,
        quizScore: quizScore,
        quizAnswers: quizAnswers,
      );

  @override
  Stream<List<AttendanceRecord>> watchRecords({
    required String sessionId,
    required String teacherId,
  }) =>
      _watchRecordsImpl(this, sessionId, teacherId);

  @override
  Stream<List<AttendanceSession>> watchClassSessions({
    required String classId,
    required String teacherId,
  }) =>
      _watchClassSessionsImpl(this, classId, teacherId);

  @override
  Future<List<AttendanceRecord>> loadRecordsForClass({
    required String classId,
    required String teacherId,
  }) =>
      _loadRecordsForClassImpl(this, classId, teacherId);

  @override
  Stream<List<AttendanceRecord>> watchStudentRecords(String studentId) =>
      _watchStudentRecordsImpl(this, studentId);

  @override
  Future<int> recordAbsentStudents({
    required AttendanceSession session,
    required Map<String, String> studentNames,
    required Iterable<String> recordedStudentIds,
  }) =>
      _recordAbsentStudentsImpl(
        this,
        session: session,
        studentNames: studentNames,
        recordedStudentIds: recordedStudentIds,
      );

  static String _message(Object error) => firestoreErrorMessage(
        error,
        notFoundMessage: 'That session no longer exists.',
      );
}
