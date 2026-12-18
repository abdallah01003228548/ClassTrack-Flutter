/// Role of a ClassTrack account.
enum UserRole {
  teacher,
  student;

  /// Parses the value stored in Firestore (`teacher` / `student`).
  ///
  /// Unknown or missing values fall back to [UserRole.student], the
  /// least-privileged role.
  static UserRole fromName(String? name) {
    return switch (name?.trim().toLowerCase()) {
      'teacher' => UserRole.teacher,
      _ => UserRole.student,
    };
  }
}

/// A signed-in ClassTrack user, mirrored from `users/{uid}` in Firestore.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.studentId,
    this.section,
  });

  final String uid;
  final String email;
  final String name;
  final UserRole role;

  /// University student code; only set for students.
  final String? studentId;

  /// Section / group label; only set for students.
  final String? section;

  bool get isTeacher => role == UserRole.teacher;
  bool get isStudent => role == UserRole.student;

  /// Firestore representation. The document id (`uid`) and the
  /// server-side `createdAt` timestamp are added by the repository.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'email': email,
      'name': name,
      'role': role.name,
      'studentId': studentId,
      'section': section,
    };
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      email: (map['email'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      role: UserRole.fromName(map['role'] as String?),
      studentId: map['studentId'] as String?,
      section: map['section'] as String?,
    );
  }
}
