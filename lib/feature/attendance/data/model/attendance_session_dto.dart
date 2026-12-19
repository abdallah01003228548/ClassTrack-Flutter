import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';

/// How students prove attendance in a session.
enum SessionMode {
  /// Mode 1: tap "Punch in" while inside the teacher's radius.
  punchIn,

  /// Mode 2: answer five questions while inside the teacher's radius.
  quiz;

  /// Parses the value stored in Firestore (`punchIn` / `quiz`).
  static SessionMode fromName(String? name) {
    return switch (name?.trim()) {
      'quiz' => SessionMode.quiz,
      _ => SessionMode.punchIn,
    };
  }
}

/// A two-minute attendance window opened by a teacher, mirrored from
/// `attendance_sessions/{id}` in Firestore.
class AttendanceSession {
  const AttendanceSession({
    required this.id,
    required this.classId,
    required this.className,
    required this.teacherId,
    required this.mode,
    required this.radiusMeters,
    required this.teacherLat,
    required this.teacherLng,
    this.teacherAlt = 0.0,
    required this.startTime,
    required this.expiryTime,
    required this.isOpen,
    required this.questions,
    required this.memberIds,
  });

  final String id;
  final String classId;
  final String className;
  final String teacherId;
  final SessionMode mode;

  /// Allowed distance from the teacher, in metres.
  final double radiusMeters;

  /// Teacher location captured when the session started.
  final double teacherLat;
  final double teacherLng;
  final double teacherAlt;

  final DateTime startTime;

  /// [startTime] plus two minutes; submissions close at this instant.
  final DateTime expiryTime;

  /// False once the teacher ends the session early.
  final bool isOpen;

  /// The five quiz questions in [SessionMode.quiz]; empty for punch-in.
  final List<QuizQuestion> questions;

  /// Snapshot of the class members when the session started. Only these
  /// students may read the session and submit a record (enforced by the
  /// Firestore security rules).
  final List<String> memberIds;

  /// Baseline schema aliases.
  double get radius => radiusMeters;
  double get latitude => teacherLat;
  double get longitude => teacherLng;
  String get status => isOpen ? 'active' : 'closed';

  /// True while the session is open and has not reached [expiryTime].
  bool isActiveAt(DateTime now) => isOpen && now.isBefore(expiryTime);

  /// Firestore representation matching the baseline schema (`radius`,
  /// `latitude`, `longitude`, `status: 'active'|'closed'`).
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'classId': classId,
      'className': className,
      'teacherId': teacherId,
      'mode': mode.name,
      'radius': radiusMeters,
      'latitude': teacherLat,
      'longitude': teacherLng,
      'altitude': teacherAlt,
      'startTime': Timestamp.fromDate(startTime),
      'expiryTime': Timestamp.fromDate(expiryTime),
      'status': status,
      'questions':
          questions.map((QuizQuestion question) => question.toMap()).toList(),
      'memberIds': memberIds,
    };
  }

  factory AttendanceSession.fromMap(String id, Map<String, dynamic> map) {
    final Object? rawQuestions = map['questions'];
    final Object? rawMembers = map['memberIds'];
    final Object? rawStatus = map['status'];
    final bool active = rawStatus is String
        ? rawStatus.trim() == 'active'
        : (map['isOpen'] as bool?) ?? false;
    return AttendanceSession(
      id: id,
      classId: (map['classId'] as String?) ?? '',
      className: (map['className'] as String?) ?? '',
      teacherId: (map['teacherId'] as String?) ?? '',
      mode: SessionMode.fromName(map['mode'] as String?),
      radiusMeters:
          ((map['radius'] ?? map['radiusMeters']) as num?)?.toDouble() ?? 0,
      teacherLat:
          ((map['latitude'] ?? map['teacherLat']) as num?)?.toDouble() ?? 0,
      teacherLng:
          ((map['longitude'] ?? map['teacherLng']) as num?)?.toDouble() ?? 0,
      teacherAlt: (map['altitude'] as num?)?.toDouble() ?? 0,
      startTime: _dateTime(map['startTime']),
      expiryTime: _dateTime(map['expiryTime']),
      isOpen: active,
      questions: rawQuestions is List
          ? rawQuestions
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (Map<dynamic, dynamic> question) =>
                    QuizQuestion.fromMap(question.cast<String, dynamic>()),
              )
              .toList()
          : const <QuizQuestion>[],
      memberIds: rawMembers is List
          ? rawMembers.whereType<String>().toList()
          : const <String>[],
    );
  }

  /// Accepts a Firestore [Timestamp] (normal case) and, defensively,
  /// a [DateTime], epoch milliseconds or an ISO-8601 string.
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
