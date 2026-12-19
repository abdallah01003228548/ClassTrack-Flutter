import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';

/// Class creation, membership and join-code lookup.
///
/// Firestore layout:
/// - `classes/{id}` — the class itself, `memberIds` starts as `[teacherUid]`.
/// - `join_codes/{CODE}` — `{classId, teacherId, createdAt}`. Security
///   rules allow getting a single code document but never listing the
///   collection, so codes cannot be enumerated.
/// - `enrollments/{classId}_{uid}` — proof a student joined with a code.
abstract class ClassRepository {
  Stream<List<ClassRoom>> watchTeacherClasses(String teacherId);

  Stream<List<ClassRoom>> watchStudentClasses(String studentId);

  Future<ClassRoom> createClass({
    required AppUser teacher,
    required String name,
    required String subject,
  });

  Future<ClassRoom> joinClassByCode({
    required AppUser student,
    required String code,
  });

  /// Maps enrolled student `uid` -> `studentName` from `enrollments`.
  Future<Map<String, String>> fetchStudentNamesForClass(String classId);
}
