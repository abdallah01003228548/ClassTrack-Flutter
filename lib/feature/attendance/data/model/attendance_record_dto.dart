import 'package:cloud_firestore/cloud_firestore.dart';

/// Outcome of one student's attendance attempt.
enum AttendanceStatus {
  /// Submitted inside the radius before the session expired.
  present,

  /// Submitted outside the radius (kept as evidence of the attempt).
  rejected,

  /// Enrolled student did not submit before the session closed.
  absent;

  /// Parses the value stored in Firestore (`present` / `rejected` / `absent`).
  static AttendanceStatus fromName(String? name) {
    return switch (name?.trim()) {
      'rejected' => AttendanceStatus.rejected,
      'absent' => AttendanceStatus.absent,
      _ => AttendanceStatus.present,
    };
  }
}

/// One student's immutable attendance attempt, mirrored from
/// `attendance_records/{sessionId}_{uid}` in Firestore.
///
/// The deterministic document id plus create-only security rules mean a
/// student can record attendance at most once per session.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.classId,
    required this.teacherId,
    required this.studentId,
    required this.studentName,
    this.studentCode,
    required this.status,
    required this.distanceMeters,
    required this.lat,
    required this.lng,
    required this.recordedAt,
    bool? locationVerified,
    bool? quizSubmitted,
    this.quizScore,
    this.quizAnswers,
  })  : locationVerified =
            locationVerified ?? (status == AttendanceStatus.present),
        quizSubmitted = quizSubmitted ?? (quizScore != null);

  final String id;
  final String sessionId;
  final String classId;
  final String teacherId;

  /// The student's Firebase Auth uid.
  final String studentId;
  final String studentName;

  /// The student's university code, copied from their profile.
  final String? studentCode;

  final AttendanceStatus status;

  /// Distance from the teacher when the record was submitted, in metres.
  final double distanceMeters;

  /// Student location when the record was submitted.
  final double lat;
  final double lng;

  double get latitude => lat;
  double get longitude => lng;

  final DateTime recordedAt;

  /// True when the student was verified inside the allowed radius.
  final bool locationVerified;

  /// True when this record comes from a Mode 2 quiz submission.
  final bool quizSubmitted;

  /// Correct answers out of five in quiz mode; null for punch-in / absent.
  final int? quizScore;

  /// Selected option indexes (0–3) for the 5 questions in Mode 2; null otherwise.
  final List<int>? quizAnswers;

  bool get isPresent => status == AttendanceStatus.present;

  /// Firestore representation matching the baseline schema.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'sessionId': sessionId,
      'classId': classId,
      'teacherId': teacherId,
      'studentId': studentId,
      'studentName': studentName,
      'studentCode': studentCode,
      'status': status.name,
      'distanceMeters': distanceMeters,
      'latitude': lat,
      'longitude': lng,
      'recordedAt': Timestamp.fromDate(recordedAt),
      'locationVerified': locationVerified,
      'quizSubmitted': quizSubmitted,
      'quizScore': quizScore,
      'quizAnswers': quizAnswers,
    };
  }

  factory AttendanceRecord.fromMap(String id, Map<String, dynamic> map) {
    final AttendanceStatus parsedStatus =
        AttendanceStatus.fromName(map['status'] as String?);
    final int? parsedScore = (map['quizScore'] as num?)?.toInt();
    final Object? rawAnswers = map['quizAnswers'];
    return AttendanceRecord(
      id: id,
      sessionId: (map['sessionId'] as String?) ?? '',
      classId: (map['classId'] as String?) ?? '',
      teacherId: (map['teacherId'] as String?) ?? '',
      studentId: (map['studentId'] as String?) ?? '',
      studentName: (map['studentName'] as String?) ?? '',
      studentCode: map['studentCode'] as String?,
      status: parsedStatus,
      distanceMeters: (map['distanceMeters'] as num?)?.toDouble() ?? 0,
      lat: ((map['latitude'] ?? map['lat']) as num?)?.toDouble() ?? 0,
      lng: ((map['longitude'] ?? map['lng']) as num?)?.toDouble() ?? 0,
      recordedAt: _dateTime(map['recordedAt']),
      locationVerified: (map['locationVerified'] as bool?) ??
          (parsedStatus == AttendanceStatus.present),
      quizSubmitted: (map['quizSubmitted'] as bool?) ?? (parsedScore != null),
      quizScore: parsedScore,
      quizAnswers: rawAnswers is List
          ? rawAnswers
              .whereType<num>()
              .map((num value) => value.toInt())
              .toList()
          : null,
    );
  }

  /// Accepts a Firestore [Timestamp] (normal case) and, defensively,
  /// a [DateTime], epoch milliseconds or an ISO-8601 string. A pending
  /// server timestamp reads back as null locally, hence the fallback.
  static DateTime _dateTime(Object? value) {
    return switch (value) {
      Timestamp timestamp => timestamp.toDate(),
      DateTime dateTime => dateTime,
      num millis => DateTime.fromMillisecondsSinceEpoch(millis.toInt()),
      String text => DateTime.tryParse(text) ?? DateTime.now(),
      _ => DateTime.now(),
    };
  }
}
