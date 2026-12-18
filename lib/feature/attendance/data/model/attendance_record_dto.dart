import 'package:cloud_firestore/cloud_firestore.dart';

/// Outcome of one student's attendance attempt.
enum AttendanceStatus {
  /// Submitted inside the radius before the session expired.
  present,

  /// Submitted outside the radius (kept as evidence of the attempt).
  rejected;

  /// Parses the value stored in Firestore (`present` / `rejected`).
  static AttendanceStatus fromName(String? name) {
    return switch (name?.trim()) {
      'rejected' => AttendanceStatus.rejected,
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
    this.quizScore,
  });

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

  final DateTime recordedAt;

  /// Correct answers out of five in quiz mode; null for punch-in.
  final int? quizScore;

  bool get isPresent => status == AttendanceStatus.present;

  /// Firestore representation. The repository replaces [recordedAt]
  /// with `FieldValue.serverTimestamp()` so the server clock decides
  /// whether the submission beat the session expiry.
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
      'lat': lat,
      'lng': lng,
      'recordedAt': Timestamp.fromDate(recordedAt),
      'quizScore': quizScore,
    };
  }

  factory AttendanceRecord.fromMap(String id, Map<String, dynamic> map) {
    return AttendanceRecord(
      id: id,
      sessionId: (map['sessionId'] as String?) ?? '',
      classId: (map['classId'] as String?) ?? '',
      teacherId: (map['teacherId'] as String?) ?? '',
      studentId: (map['studentId'] as String?) ?? '',
      studentName: (map['studentName'] as String?) ?? '',
      studentCode: map['studentCode'] as String?,
      status: AttendanceStatus.fromName(map['status'] as String?),
      distanceMeters: (map['distanceMeters'] as num?)?.toDouble() ?? 0,
      lat: (map['lat'] as num?)?.toDouble() ?? 0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0,
      recordedAt: _dateTime(map['recordedAt']),
      quizScore: (map['quizScore'] as num?)?.toInt(),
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
