part of 'session_repo_imp.dart';

Future<AttendanceRecord?> _getRecordImpl(
  FirebaseSessionRepository repo,
  String sessionId,
  String studentId,
) async {
  try {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await repo._records.doc('${sessionId}_$studentId').get();
    final Map<String, dynamic>? data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return AttendanceRecord.fromMap(snapshot.id, data);
  } on FirebaseException catch (error) {
    throw AppException(FirebaseSessionRepository._message(error));
  }
}

Future<AttendanceRecord> _submitRecordImpl(
  FirebaseSessionRepository repo, {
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
    recordedAt: DateTime.now(),
    locationVerified:
        locationVerified ?? (status == AttendanceStatus.present),
    quizSubmitted: quizSubmitted ?? (session.mode == SessionMode.quiz),
    quizScore: quizScore,
    quizAnswers: quizAnswers,
  );
  try {
    await repo._records.doc(recordId).set(<String, dynamic>{
      ...record.toMap(),
      'recordedAt': FieldValue.serverTimestamp(),
    });
    return record;
  } on FirebaseException catch (error) {
    if (error.code == 'permission-denied') {
      throw const AppException(
        'Your attendance could not be recorded. The session may '
        'have ended, or you may already have a record for it.',
      );
    }
    throw AppException(FirebaseSessionRepository._message(error));
  }
}

Stream<List<AttendanceRecord>> _watchRecordsImpl(
  FirebaseSessionRepository repo,
  String sessionId,
  String teacherId,
) {
  return repo._records
      .where('sessionId', isEqualTo: sessionId)
      .where('teacherId', isEqualTo: teacherId)
      .snapshots()
      .map((snapshot) => _sortedRecords(snapshot.docs, ascending: true))
      .handleError((Object error, StackTrace stackTrace) {
    throw AppException(FirebaseSessionRepository._message(error));
  });
}

Stream<List<AttendanceSession>> _watchClassSessionsImpl(
  FirebaseSessionRepository repo,
  String classId,
  String teacherId,
) {
  return repo._sessions
      .where('classId', isEqualTo: classId)
      .where('teacherId', isEqualTo: teacherId)
      .snapshots()
      .map((snapshot) {
    final List<AttendanceSession> sessions = snapshot.docs
        .map((doc) => AttendanceSession.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    return sessions;
  }).handleError((Object error, StackTrace stackTrace) {
    throw AppException(FirebaseSessionRepository._message(error));
  });
}

Future<List<AttendanceRecord>> _loadRecordsForClassImpl(
  FirebaseSessionRepository repo,
  String classId,
  String teacherId,
) async {
  try {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await repo._records
        .where('classId', isEqualTo: classId)
        .where('teacherId', isEqualTo: teacherId)
        .get();
    return _sortedRecords(snapshot.docs, ascending: false);
  } on FirebaseException catch (error) {
    throw AppException(FirebaseSessionRepository._message(error));
  }
}

Stream<List<AttendanceRecord>> _watchStudentRecordsImpl(
  FirebaseSessionRepository repo,
  String studentId,
) {
  return repo._records
      .where('studentId', isEqualTo: studentId)
      .snapshots()
      .map((snapshot) => _sortedRecords(snapshot.docs, ascending: false))
      .handleError((Object error, StackTrace stackTrace) {
    throw AppException(FirebaseSessionRepository._message(error));
  });
}

Future<int> _recordAbsentStudentsImpl(
  FirebaseSessionRepository repo, {
  required AttendanceSession session,
  required Map<String, String> studentNames,
  required Iterable<String> recordedStudentIds,
}) async {
  final Set<String> recorded = recordedStudentIds.toSet();
  final List<String> missingIds = session.memberIds
      .where((id) => id != session.teacherId && !recorded.contains(id))
      .toSet()
      .toList();
  if (missingIds.isEmpty) return 0;
  int created = 0;
  try {
    for (final String studentId in missingIds) {
      final String recordId = '${session.id}_$studentId';
      final DocumentReference<Map<String, dynamic>> ref =
          repo._records.doc(recordId);
      if ((await ref.get()).exists) continue;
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
    throw AppException(FirebaseSessionRepository._message(error));
  }
}

List<AttendanceRecord> _sortedRecords(
  List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
  required bool ascending,
}) {
  return docs
      .map((doc) => AttendanceRecord.fromMap(doc.id, doc.data()))
      .toList()
    ..sort(
      (a, b) => ascending
          ? a.recordedAt.compareTo(b.recordedAt)
          : b.recordedAt.compareTo(a.recordedAt),
    );
}
