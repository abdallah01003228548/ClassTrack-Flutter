// Unit tests for the pure attendance logic in
// `lib/core/utils/attendance_rules.dart` (P7: at least 8 unit tests, including
// the distance == radius boundary, session expiry, the
// one-record-per-student rule via [decidePunch], and quiz score).

import 'dart:math';

import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('isInsideRadius', () {
    test('distance smaller than radius is inside', () {
      expect(isInsideRadius(distanceMeters: 10, radiusMeters: 25), isTrue);
      expect(isInsideRadius(distanceMeters: 0, radiusMeters: 25), isTrue);
    });

    test('boundary: distance exactly equal to radius is inside', () {
      expect(isInsideRadius(distanceMeters: 25, radiusMeters: 25), isTrue);
    });

    test('distance just above radius is outside', () {
      expect(isInsideRadius(distanceMeters: 25.01, radiusMeters: 25), isFalse);
      expect(isInsideRadius(distanceMeters: 500, radiusMeters: 25), isFalse);
    });
  });

  group('session expiry', () {
    final start = DateTime(2026, 12, 20, 10, 0, 0);
    final expiry = start.add(const Duration(minutes: 2));

    test('not expired before expiryTime', () {
      expect(
        isSessionExpired(
          expiryTime: expiry,
          now: start.add(const Duration(seconds: 119)),
        ),
        isFalse,
      );
    });

    test('expired after expiryTime', () {
      expect(
        isSessionExpired(
          expiryTime: expiry,
          now: expiry.add(const Duration(seconds: 1)),
        ),
        isTrue,
      );
    });

    test('remainingTime counts down and clamps at zero', () {
      expect(
        remainingTime(
          expiryTime: expiry,
          now: start.add(const Duration(seconds: 30)),
        ),
        const Duration(seconds: 90),
      );
      expect(remainingTime(expiryTime: expiry, now: expiry), Duration.zero);
      expect(
        remainingTime(
          expiryTime: expiry,
          now: expiry.add(const Duration(minutes: 5)),
        ),
        Duration.zero,
      );
    });

    test('formatCountdown renders mm:ss', () {
      expect(formatCountdown(Duration.zero), '00:00');
      expect(formatCountdown(const Duration(seconds: 9)), '00:09');
      expect(formatCountdown(const Duration(seconds: 65)), '01:05');
      expect(formatCountdown(const Duration(minutes: 2)), '02:00');
    });
  });

  group('quiz score', () {
    // makeQuestions(): correct answer is index 0 for every question.
    final questions = makeQuestions();

    test('all correct answers score 5 out of 5', () {
      expect(
        calculateQuizScore(questions: questions, answers: [0, 0, 0, 0, 0]),
        5,
      );
    });

    test('wrong and unanswered questions do not score', () {
      expect(
        calculateQuizScore(questions: questions, answers: [0, 1, null, 0, 3]),
        2,
      );
      expect(
        calculateQuizScore(
          questions: questions,
          answers: [null, null, null, null, null],
        ),
        0,
      );
    });

    test('allAnswered and canSubmitQuiz require all 5 answers', () {
      expect(allAnswered([0, 1, 2, 3, 0]), isTrue);
      expect(allAnswered([0, 1, null, 3, 0]), isFalse);

      expect(canSubmitQuiz([0, 1, 2, 3, 0]), isTrue);
      expect(canSubmitQuiz([0, 1, null, 3, 0]), isFalse);
      // Four answered questions are "all answered" but not submittable:
      // the quiz always has exactly 5 questions.
      expect(canSubmitQuiz([0, 1, 2, 3]), isFalse);
    });
  });

  group('decidePunch', () {
    final now = DateTime(2026, 12, 20, 10, 0, 0);
    final activeExpiry = now.add(const Duration(minutes: 2));
    final pastExpiry = now.subtract(const Duration(seconds: 1));

    test('inside radius during active session is accepted', () {
      expect(
        decidePunch(
          distanceMeters: 10,
          radiusMeters: 25,
          expiryTime: activeExpiry,
          now: now,
          alreadyRecorded: false,
        ),
        PunchDecision.accepted,
      );
      // Boundary distance == radius is accepted too.
      expect(
        decidePunch(
          distanceMeters: 25,
          radiusMeters: 25,
          expiryTime: activeExpiry,
          now: now,
          alreadyRecorded: false,
        ),
        PunchDecision.accepted,
      );
    });

    test('outside radius during active session is outsideArea', () {
      expect(
        decidePunch(
          distanceMeters: 300,
          radiusMeters: 25,
          expiryTime: activeExpiry,
          now: now,
          alreadyRecorded: false,
        ),
        PunchDecision.outsideArea,
      );
    });

    test('after expiry is expired, even when inside the radius', () {
      expect(
        decidePunch(
          distanceMeters: 5,
          radiusMeters: 25,
          expiryTime: pastExpiry,
          now: now,
          alreadyRecorded: false,
        ),
        PunchDecision.expired,
      );
    });

    test('existing record wins over every other branch', () {
      // One record per student: already recorded beats expired + outside.
      expect(
        decidePunch(
          distanceMeters: 300,
          radiusMeters: 25,
          expiryTime: pastExpiry,
          now: now,
          alreadyRecorded: true,
        ),
        PunchDecision.alreadyRecorded,
      );
      expect(
        decidePunch(
          distanceMeters: 5,
          radiusMeters: 25,
          expiryTime: activeExpiry,
          now: now,
          alreadyRecorded: true,
        ),
        PunchDecision.alreadyRecorded,
      );
    });
  });

  group('join code', () {
    test('generateJoinCode returns 6 uppercase alphanumeric characters', () {
      final pattern = RegExp(r'^[A-Z0-9]{6}$');
      for (var seed = 0; seed < 20; seed++) {
        expect(generateJoinCode(Random(seed)), matches(pattern));
      }
      expect(generateJoinCode(), matches(pattern));
    });

    test('normalizeJoinCode trims, uppercases and strips spaces/hyphens', () {
      expect(normalizeJoinCode(' ct-7k 2p '), 'CT7K2P');
      expect(normalizeJoinCode('CT7K2P'), 'CT7K2P');
      expect(normalizeJoinCode('ct 7k-2p'), 'CT7K2P');
    });
  });

  group('haversineMeters', () {
    test('same point is zero metres', () {
      expect(
        haversineMeters(lat1: 30.0, lng1: 31.0, lat2: 30.0, lng2: 31.0),
        closeTo(0, 0.001),
      );
    });

    test('0.001 degree of latitude is about 111 metres', () {
      expect(
        haversineMeters(lat1: 30.0, lng1: 31.0, lat2: 30.001, lng2: 31.0),
        closeTo(111.2, 1),
      );
    });

    test('1 degree of longitude on the equator is about 111.2 km', () {
      expect(
        haversineMeters(lat1: 0, lng1: 0, lat2: 0, lng2: 1),
        closeTo(111195, 200),
      );
    });
  });

  group('countAbsentStudents', () {
    test('counts enrolled students without records and excludes teacher', () {
      expect(
        countAbsentStudents(
          memberIds: const ['teacher-1', 'student-1', 'student-2', 'student-3'],
          teacherId: 'teacher-1',
          recordedStudentIds: const ['student-1'],
        ),
        2,
      );
    });

    test('returns 0 when every enrolled student has a record', () {
      expect(
        countAbsentStudents(
          memberIds: const ['teacher-1', 'student-1', 'student-2'],
          teacherId: 'teacher-1',
          recordedStudentIds: const ['student-1', 'student-2', 'student-2'],
        ),
        0,
      );
    });
  });
}
