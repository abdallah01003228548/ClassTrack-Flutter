import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/error/firebase_error_mapper.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/attendance/data/model/geo_point_dto.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';
import 'package:classtrack/feature/attendance/domain/repo/session_repo_interface.dart';

/// Attendance sessions, quiz templates and attendance records.
///
/// Firestore layout:
/// - `attendance_sessions/{id}` — two-minute session with a snapshot of
///   the class `memberIds`, so only those students can see/submit.
/// - `classes/{classId}/quiz_templates/default` — saved Mode 2 quiz.
/// - `attendance_records/{sessionId}_{uid}` — one immutable record per
///   student per session; `recordedAt` is a server timestamp so the
///   security rules can enforce the expiry with the server clock.
/// Firebase implementation of [SessionRepository].
class FirebaseSessionRepository implements SessionRepository {
  FirebaseSessionRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  // Resolved lazily so constructing the repository never requires
  // Firebase to be initialised first.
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
      // Re-read the class document so students who joined after
      // StartSessionScreen opened are included in the member snapshot.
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
        startTime: startTime,
        // The attendance window is exactly two minutes; the security
        // rules reject sessions longer than three minutes.
        expiryTime: startTime.add(const Duration(minutes: 2)),
        isOpen: true,
        questions: mode == SessionMode.quiz ? questions : const <QuizQuestion>[],
        // Snapshot the members: students who join the class later are
        // not part of this session.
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
    // No orderBy/limit in the query: picking the latest open session
    // client-side avoids needing a composite Firestore index, and
    // guarantees the newest session wins if a teacher starts two.
    return _sessions
        .where('classId', isEqualTo: classId)
        .where('status', isEqualTo: 'active')
        .where('memberIds', arrayContains: studentId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      if (snapshot.docs.isEmpty) {
        return null;
      }
      final List<AttendanceSession> sessions = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AttendanceSession.fromMap(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (AttendanceSession a, AttendanceSession b) =>
              b.startTime.compareTo(a.startTime),
        );
      // Returned even if just expired so the UI can show the
      // expired state instead of the session silently vanishing.
      return sessions.first;
    }).handleError((Object error, StackTrace stackTrace) {
      throw AppException(_message(error));
    });
  }

  @override
  Stream<AttendanceSession> watchSession(String sessionId) {
    return _sessions
        .doc(sessionId)
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw const AppException('This session no longer exists.');
      }
      return AttendanceSession.fromMap(snapshot.id, data);
    }).handleError((Object error, StackTrace stackTrace) {
      if (error is AppException) {
        throw error;
      }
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
  }) async {
    if (questions.length != quizQuestionCount) {
      throw const AppException('A quiz must have exactly 5 questions.');
    }
    for (final QuizQuestion question in questions) {
      final bool complete = question.prompt.trim().isNotEmpty &&
          question.options.length == 4 &&
          question.options.every((String option) => option.trim().isNotEmpty) &&
          question.correctIndex >= 0 &&
          question.correctIndex < question.options.length;
      if (!complete) {
        throw const AppException(
          'Complete every question, all four options, '
          'and mark the correct answer.',
        );
      }
    }
    try {
      await _quizTemplate(classId).set(<String, dynamic>{
        'questions':
            questions.map((QuizQuestion question) => question.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
  }

  @override
  Future<List<QuizQuestion>> loadQuizTemplate(String classId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _quizTemplate(classId).get();
      final Object? rawQuestions = snapshot.data()?['questions'];
      if (!snapshot.exists || rawQuestions is! List) {
        return const <QuizQuestion>[];
      }
      return rawQuestions
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> question) =>
                QuizQuestion.fromMap(question.cast<String, dynamic>()),
          )
          .toList();
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
  }

  @override
  Future<AttendanceRecord?> getRecord({
    required String sessionId,
    required String studentId,
  }) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _records.doc('${sessionId}_$studentId').get();
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        return null;
      }
      return AttendanceRecord.fromMap(snapshot.id, data);
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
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
    // Deterministic id: one record per student per session, enforced
    // by create-only security rules.
    final String recordId = '${session.id}_${student.uid}';
    final AttendanceRecord record = AttendanceRecord(
      id: recordId,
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
      // Local estimate for immediate display; the stored value is the
      // server timestamp written below.
      recordedAt: DateTime.now(),
      locationVerified:
          locationVerified ?? (status == AttendanceStatus.present),
      quizSubmitted: quizSubmitted ?? (session.mode == SessionMode.quiz),
      quizScore: quizScore,
      quizAnswers: quizAnswers,
    );

    try {
      await _records.doc(recordId).set(<String, dynamic>{
        ...record.toMap(),
        'recordedAt': FieldValue.serverTimestamp(),
      });
      return record;
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        // The rules reject duplicates, closed/expired sessions and
        // non-members the same way; the view model checks the common
        // cases first, so this is the race-condition message.
        throw const AppException(
          'Your attendance could not be recorded. The session may '
          'have ended, or you may already have a record for it.',
        );
      }
      throw AppException(_message(error));
    }
  }

  @override
  Stream<List<AttendanceRecord>> watchRecords({
    required String sessionId,
    required String teacherId,
  }) {
    // Sorted client-side by recordedAt so no composite Firestore
    // index is needed for this query.
    return _records
        .where('sessionId', isEqualTo: sessionId)
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<AttendanceRecord> records = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AttendanceRecord.fromMap(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (AttendanceRecord a, AttendanceRecord b) =>
              a.recordedAt.compareTo(b.recordedAt),
        );
      return records;
    }).handleError((Object error, StackTrace stackTrace) {
      throw AppException(_message(error));
    });
  }

  @override
  Stream<List<AttendanceSession>> watchClassSessions({
    required String classId,
    required String teacherId,
  }) {
    return _sessions
        .where('classId', isEqualTo: classId)
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<AttendanceSession> sessions = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AttendanceSession.fromMap(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (AttendanceSession a, AttendanceSession b) =>
              b.startTime.compareTo(a.startTime),
        );
      return sessions;
    }).handleError((Object error, StackTrace stackTrace) {
      throw AppException(_message(error));
    });
  }

  @override
  Future<List<AttendanceRecord>> loadRecordsForClass({
    required String classId,
    required String teacherId,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot = await _records
          .where('classId', isEqualTo: classId)
          .where('teacherId', isEqualTo: teacherId)
          .get();
      final List<AttendanceRecord> records = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AttendanceRecord.fromMap(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (AttendanceRecord a, AttendanceRecord b) =>
              b.recordedAt.compareTo(a.recordedAt),
        );
      return records;
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
  }

  @override
  Stream<List<AttendanceRecord>> watchStudentRecords(String studentId) {
    return _records
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<AttendanceRecord> records = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AttendanceRecord.fromMap(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (AttendanceRecord a, AttendanceRecord b) =>
              b.recordedAt.compareTo(a.recordedAt),
        );
      return records;
    }).handleError((Object error, StackTrace stackTrace) {
      throw AppException(_message(error));
    });
  }

  @override
  Future<int> recordAbsentStudents({
    required AttendanceSession session,
    required Map<String, String> studentNames,
    required Iterable<String> recordedStudentIds,
  }) async {
    final Set<String> recorded = recordedStudentIds.toSet();
    final List<String> missingStudentIds = session.memberIds
        .where(
          (String id) => id != session.teacherId && !recorded.contains(id),
        )
        .toSet()
        .toList();
    if (missingStudentIds.isEmpty) {
      return 0;
    }
    int created = 0;
    try {
      for (final String studentId in missingStudentIds) {
        final String recordId = '${session.id}_$studentId';
        final DocumentReference<Map<String, dynamic>> ref =
            _records.doc(recordId);
        final DocumentSnapshot<Map<String, dynamic>> existing = await ref.get();
        if (existing.exists) {
          continue;
        }
        final AttendanceRecord absentRecord = AttendanceRecord(
          id: recordId,
          sessionId: session.id,
          classId: session.classId,
          teacherId: session.teacherId,
          studentId: studentId,
          studentName: studentNames[studentId] ?? 'Student ($studentId)',
          status: AttendanceStatus.absent,
          distanceMeters: 0,
          lat: session.teacherLat,
          lng: session.teacherLng,
          recordedAt: DateTime.now(),
          locationVerified: false,
          quizSubmitted: false,
        );
        await ref.set(<String, dynamic>{
          ...absentRecord.toMap(),
          'recordedAt': FieldValue.serverTimestamp(),
        });
        created++;
      }
      return created;
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
  }

  static String _message(Object error) => firestoreErrorMessage(
        error,
        notFoundMessage: 'That session no longer exists.',
      );
}
