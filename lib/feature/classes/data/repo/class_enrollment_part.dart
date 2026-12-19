part of 'class_repo_imp.dart';

/// Enrollment, join-code redemption and student name lookup helpers
/// split out of [FirebaseClassRepository] to keep each file focused.
extension _ClassEnrollmentOps on FirebaseClassRepository {
  Future<ClassRoom> _joinClassByCode({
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
      throw AppException(FirebaseClassRepository._message(error));
    }
  }

  Future<Map<String, String>> _fetchStudentNamesForClass(String classId) async {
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
      throw AppException(FirebaseClassRepository._message(error));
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
}
