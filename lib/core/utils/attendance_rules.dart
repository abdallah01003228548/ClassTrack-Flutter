import 'dart:math';

import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';

/// Pure attendance business rules.
///
/// This file intentionally has no Flutter or Firebase imports so every
/// rule can be unit-tested with plain Dart. The same decisions are
/// re-checked server-side by the Firestore security rules.

/// Number of questions in a Mode 2 quiz.
const int quizQuestionCount = 5;

/// True when [distanceMeters] is within the allowed [radiusMeters].
/// Standing exactly on the boundary counts as inside.
bool isInsideRadius({
  required double distanceMeters,
  required double radiusMeters,
}) {
  return distanceMeters <= radiusMeters;
}

/// True once [now] has reached [expiryTime] (the expiry instant itself
/// is already too late to submit).
bool isSessionExpired({required DateTime expiryTime, required DateTime now}) {
  return !now.isBefore(expiryTime);
}

/// Time left until [expiryTime], clamped to [Duration.zero] so the
/// countdown never goes negative.
Duration remainingTime({required DateTime expiryTime, required DateTime now}) {
  final Duration remaining = expiryTime.difference(now);
  return remaining.isNegative ? Duration.zero : remaining;
}

/// Formats [d] as `mm:ss` for the session countdown, e.g. `01:37`.
/// Negative durations display as `00:00`.
String formatCountdown(Duration d) {
  final Duration clamped = d.isNegative ? Duration.zero : d;
  final String minutes = clamped.inMinutes.toString().padLeft(2, '0');
  final String seconds =
      clamped.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// Counts how many of [answers] match each question's correct option.
/// Unanswered (`null`) or missing answers score zero.
int calculateQuizScore({
  required List<QuizQuestion> questions,
  required List<int?> answers,
}) {
  int score = 0;
  final int count = min(questions.length, answers.length);
  for (int i = 0; i < count; i++) {
    if (answers[i] != null && answers[i] == questions[i].correctIndex) {
      score++;
    }
  }
  return score;
}

/// True when every question has an answer selected.
bool allAnswered(List<int?> answers) {
  return answers.isNotEmpty && answers.every((int? answer) => answer != null);
}

/// True when the quiz may be submitted: exactly [quizQuestionCount]
/// answers and none of them left blank.
bool canSubmitQuiz(List<int?> answers) {
  return answers.length == quizQuestionCount && allAnswered(answers);
}

/// Result of evaluating one punch-in / quiz submission attempt.
enum PunchDecision {
  /// Inside the radius in time: record as present.
  accepted,

  /// In time but too far from the teacher: record as rejected.
  outsideArea,

  /// The two-minute window has closed: no record is written.
  expired,

  /// This student already has a record for the session.
  alreadyRecorded,
}

/// Decides the outcome of an attendance attempt.
///
/// Check order matters: an existing record wins first, then expiry,
/// then the radius — so a late attempt never creates a record and a
/// duplicate attempt never overwrites the first one.
PunchDecision decidePunch({
  required double distanceMeters,
  required double radiusMeters,
  required DateTime expiryTime,
  required DateTime now,
  required bool alreadyRecorded,
}) {
  if (alreadyRecorded) {
    return PunchDecision.alreadyRecorded;
  }
  if (isSessionExpired(expiryTime: expiryTime, now: now)) {
    return PunchDecision.expired;
  }
  return isInsideRadius(
    distanceMeters: distanceMeters,
    radiusMeters: radiusMeters,
  )
      ? PunchDecision.accepted
      : PunchDecision.outsideArea;
}

/// Generates a six-character join code from `A–Z` and `0–9`,
/// e.g. `CT7K2P`. Pass a seeded [Random] in tests for determinism.
String generateJoinCode([Random? random]) {
  const String alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  final Random rng = random ?? Random.secure();
  return List<String>.generate(
    6,
    (_) => alphabet[rng.nextInt(alphabet.length)],
  ).join();
}

/// Normalises a typed or scanned join code: trims, upper-cases and
/// removes spaces and hyphens, so `ct7-k2p ` becomes `CT7K2P`.
String normalizeJoinCode(String input) {
  return input.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
}

/// Great-circle distance in metres between two coordinates, using the
/// haversine formula with a mean Earth radius of 6,371,000 m.
double haversineMeters({
  required double lat1,
  required double lng1,
  required double lat2,
  required double lng2,
  double alt1 = 0.0,
  double alt2 = 0.0,
}) {
  const double earthRadiusMeters = 6371000;
  final double dLat = _toRadians(lat2 - lat1);
  final double dLng = _toRadians(lng2 - lng1);
  final double a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_toRadians(lat1)) *
          cos(_toRadians(lat2)) *
          sin(dLng / 2) *
          sin(dLng / 2);
  final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
  final double horizontal = earthRadiusMeters * c;
  final double dAlt = alt2 - alt1;
  return dAlt == 0.0
      ? horizontal
      : sqrt(horizontal * horizontal + dAlt * dAlt);
}

/// Counts enrolled students (excluding [teacherId]) who have no attendance
/// record in [recordedStudentIds].
int countAbsentStudents({
  required List<String> memberIds,
  required String teacherId,
  required Iterable<String> recordedStudentIds,
}) {
  final Set<String> recorded = recordedStudentIds.toSet();
  final Set<String> enrolledStudents = memberIds
      .where((String id) => id != teacherId)
      .toSet();
  return enrolledStudents
      .where((String studentId) => !recorded.contains(studentId))
      .length;
}

double _toRadians(double degrees) => degrees * pi / 180;
