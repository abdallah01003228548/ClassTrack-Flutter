/// A class created by a teacher, mirrored from `classes/{id}` in Firestore.
///
/// Students join with [joinCode] (typed or scanned from a QR code); their
/// uids are appended to [memberIds], which starts with the teacher's uid.
class ClassRoom {
  const ClassRoom({
    required this.id,
    required this.name,
    String? semester,
    String? subject,
    required this.teacherId,
    required this.teacherName,
    required this.joinCode,
    required this.memberIds,
  }) : semester = semester ?? subject ?? '';

  final String id;
  final String name;
  final String semester;
  final String teacherId;
  final String teacherName;

  /// Convenience alias for [semester] used by UI widgets/tests.
  String get subject => semester;

  /// Six-character code students use to join, e.g. `CT7K2P`.
  final String joinCode;

  /// Uids of the teacher and every joined student.
  final List<String> memberIds;

  /// Number of joined students (everyone except the teacher).
  int get studentCount =>
      memberIds.where((String uid) => uid != teacherId).length;

  ClassRoom copyWith({List<String>? memberIds}) {
    return ClassRoom(
      id: id,
      name: name,
      semester: semester,
      teacherId: teacherId,
      teacherName: teacherName,
      joinCode: joinCode,
      memberIds: memberIds ?? this.memberIds,
    );
  }

  /// Firestore representation matching the baseline schema (`semester`).
  /// The document id and server-side `createdAt` timestamp are added by
  /// the repository.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'semester': semester,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'joinCode': joinCode,
      'memberIds': memberIds,
    };
  }

  factory ClassRoom.fromMap(String id, Map<String, dynamic> map) {
    return ClassRoom(
      id: id,
      name: (map['name'] as String?) ?? '',
      semester: (map['semester'] as String?) ?? (map['subject'] as String?) ?? '',
      teacherId: (map['teacherId'] as String?) ?? '',
      teacherName: (map['teacherName'] as String?) ?? '',
      joinCode: (map['joinCode'] as String?) ?? '',
      memberIds: _stringList(map['memberIds']),
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return const <String>[];
  }
}
