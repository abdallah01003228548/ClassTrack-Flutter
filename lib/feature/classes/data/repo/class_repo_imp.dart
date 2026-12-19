import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/error/firebase_error_mapper.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/domain/repo/class_repo_interface.dart';

/// Class creation, membership and join-code lookup.
///
/// Firestore layout:
/// - `classes/{id}` — the class itself, `memberIds` starts as `[teacherUid]`.
/// - `join_codes/{CODE}` — `{classId, teacherId, createdAt}`. Security
///   rules allow getting a single code document but never listing the
///   collection, so codes cannot be enumerated.
/// - `enrollments/{classId}_{uid}` — proof a student joined with a code.
/// Firebase implementation of [ClassRepository].
class FirebaseClassRepository implements ClassRepository {
  FirebaseClassRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  // Resolved lazily so constructing the repository never requires
  // Firebase to be initialised first.
  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _classes =>
      _firestore.collection('classes');
  CollectionReference<Map<String, dynamic>> get _joinCodes =>
      _firestore.collection('join_codes');
  CollectionReference<Map<String, dynamic>> get _enrollments =>
      _firestore.collection('enrollments');

  @override
  Stream<List<ClassRoom>> watchTeacherClasses(String teacherId) {
    return _watchClasses(_classes.where('teacherId', isEqualTo: teacherId));
  }

  @override
  Stream<List<ClassRoom>> watchStudentClasses(String studentId) {
    return _watchClasses(_classes.where('memberIds', arrayContains: studentId));
  }

  Stream<List<ClassRoom>> _watchClasses(Query<Map<String, dynamic>> query) {
    // Sorted client-side by name so no composite Firestore index is
    // needed for these simple queries.
    return query
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<ClassRoom> classes = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                ClassRoom.fromMap(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (ClassRoom a, ClassRoom b) =>
              a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      return classes;
    }).handleError((Object error, StackTrace stackTrace) {
      throw AppException(_message(error));
    });
  }

  @override
  Future<ClassRoom> createClass({
    required AppUser teacher,
    required String name,
    required String subject,
  }) async {
    final String trimmedName = name.trim();
    final String trimmedSubject = subject.trim();
    if (trimmedName.isEmpty || trimmedSubject.isEmpty) {
      throw const AppException('Please enter a class name and subject.');
    }

    DocumentReference<Map<String, dynamic>>? classRef;
    try {
      // Retry with a fresh code if the generated one is already taken.
      // The class document is written before its join-code document
      // because the security rules require the class to exist (and be
      // owned by the teacher) before a code may point at it.
      for (int attempt = 0; attempt < 10; attempt++) {
        final String code = generateJoinCode();
        final DocumentSnapshot<Map<String, dynamic>> existingCode =
            await _joinCodes.doc(code).get();
        if (existingCode.exists) {
          continue;
        }

        final bool isNewClass = classRef == null;
        final DocumentReference<Map<String, dynamic>> ref =
            classRef ??= _classes.doc();
        final ClassRoom classRoom = ClassRoom(
          id: ref.id,
          name: trimmedName,
          subject: trimmedSubject,
          teacherId: teacher.uid,
          teacherName: teacher.name,
          joinCode: code,
          memberIds: <String>[teacher.uid],
        );

        if (isNewClass) {
          await ref.set(<String, dynamic>{
            ...classRoom.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
          });
        } else {
          // A previous code collided; point the class at the new one.
          await ref.update(<String, dynamic>{'joinCode': code});
        }

        try {
          await _joinCodes.doc(code).set(<String, dynamic>{
            'classId': ref.id,
            'teacherId': teacher.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } on FirebaseException catch (error) {
          // Another teacher may have claimed this code between the
          // check above and this write; the rules then reject the
          // write as an update. Retry with a new code in that case.
          final bool claimed = (await _joinCodes.doc(code).get()).exists;
          if (error.code == 'permission-denied' && claimed) {
            continue;
          }
          rethrow;
        }

        return ClassRoom(
          id: ref.id,
          name: classRoom.name,
          subject: classRoom.subject,
          teacherId: classRoom.teacherId,
          teacherName: classRoom.teacherName,
          joinCode: code,
          memberIds: classRoom.memberIds,
        );
      }

      // Every generated code collided; remove the half-created class.
      await _deleteQuietly(classRef);
      throw const AppException(
        'Could not generate a unique join code. Please try again.',
      );
    } on AppException {
      rethrow;
    } on FirebaseException catch (error) {
      await _deleteQuietly(classRef);
      throw AppException(_message(error));
    }
  }

  @override
  Future<ClassRoom> joinClassByCode({
    required AppUser student,
    required String code,
  }) async {
    final String normalized = normalizeJoinCode(code);
    if (normalized.length != 6) {
      throw const AppException('Enter the 6-character join code.');
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> codeSnapshot =
          await _joinCodes.doc(normalized).get();
      final String? classId = codeSnapshot.data()?['classId'] as String?;
      if (!codeSnapshot.exists || classId == null || classId.isEmpty) {
        throw const AppException(
          'We could not find a class with that code. '
          'Check the code and try again.',
        );
      }

      // Already a member? Joining again is a no-op that simply
      // returns the class (and back-fills the enrollment if needed).
      final ClassRoom? readable = await _tryGetClass(classId);
      if (readable != null && readable.memberIds.contains(student.uid)) {
        if (readable.teacherId != student.uid) {
          await _ensureEnrollment(student, classId, normalized);
        }
        return readable;
      }

      // 1) Record the enrollment. The security rules verify that this
      //    join code really belongs to this class.
      await _ensureEnrollment(student, classId, normalized);

      // 2) Add the student to the class members. The rules only allow
      //    this update to append the student's own uid.
      try {
        await _classes.doc(classId).update(<String, dynamic>{
          'memberIds': FieldValue.arrayUnion(<String>[student.uid]),
        });
      } on FirebaseException {
        // arrayUnion is a no-op when already a member, and the rules
        // reject no-op joins; accept the join if membership is there.
        final ClassRoom? after = await _tryGetClass(classId);
        if (after != null && after.memberIds.contains(student.uid)) {
          return after;
        }
        rethrow;
      }

      // 3) Now a member, the student may read the class document.
      final ClassRoom? joined = await _tryGetClass(classId);
      if (joined == null) {
        throw const AppException(
          'You joined the class, but it could not be loaded. '
          'Pull to refresh or reopen the app.',
        );
      }
      return joined;
    } on AppException {
      rethrow;
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
  }

  @override
  Future<Map<String, String>> fetchStudentNamesForClass(String classId) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await _enrollments.where('classId', isEqualTo: classId).get();
      final Map<String, String> names = <String, String>{};
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snapshot.docs) {
        final Map<String, dynamic> data = doc.data();
        final String? studentId = data['studentId'] as String?;
        final String? studentName = data['studentName'] as String?;
        if (studentId != null &&
            studentId.isNotEmpty &&
            studentName != null &&
            studentName.isNotEmpty) {
          names[studentId] = studentName;
        }
      }
      return names;
    } on FirebaseException catch (error) {
      throw AppException(_message(error));
    }
  }

  /// Creates `enrollments/{classId}_{uid}` unless it already exists.
  Future<void> _ensureEnrollment(
    AppUser student,
    String classId,
    String joinCode,
  ) async {
    final DocumentReference<Map<String, dynamic>> ref = _enrollments.doc(
      '${classId}_${student.uid}',
    );
    final DocumentSnapshot<Map<String, dynamic>> existing = await ref.get();
    if (existing.exists) {
      return;
    }
    try {
      await ref.set(<String, dynamic>{
        'classId': classId,
        'studentId': student.uid,
        'studentName': student.name,
        'joinCode': joinCode,
        'joinedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // A concurrent join may have created it first; that is fine.
      if ((await ref.get()).exists) {
        return;
      }
      rethrow;
    }
  }

  /// Reads a class, returning `null` when it does not exist or the
  /// current user may not read it yet (not a member).
  Future<ClassRoom?> _tryGetClass(String classId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _classes.doc(classId).get();
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        return null;
      }
      return ClassRoom.fromMap(snapshot.id, data);
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        return null;
      }
      rethrow;
    }
  }

  Future<void> _deleteQuietly(
    DocumentReference<Map<String, dynamic>>? ref,
  ) async {
    if (ref == null) {
      return;
    }
    try {
      await ref.delete();
    } on FirebaseException {
      // Best-effort cleanup only; the original error is more useful.
    }
  }

  static String _message(Object error) => firestoreErrorMessage(
        error,
        notFoundMessage: 'That class no longer exists.',
      );
}
