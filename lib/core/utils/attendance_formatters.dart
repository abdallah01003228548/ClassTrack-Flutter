import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';

/// Formats [dt] as `YYYY-MM-DD · HH:mm` for session and history lists.
String formatSessionDateTime(DateTime dt) {
  final String date = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
  return '$date · ${formatTimeHm(dt)}';
}

/// Formats [dt] as `HH:mm`.
String formatTimeHm(DateTime dt) {
  final String hour = dt.hour.toString().padLeft(2, '0');
  final String minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Builds a CSV export string for a class's attendance [records].
String buildAttendanceCsv(List<AttendanceRecord> records) {
  final StringBuffer buffer = StringBuffer(
    'SessionId,StudentId,StudentName,Status,DistanceMeters,QuizScore,RecordedAt\n',
  );
  for (final AttendanceRecord r in records) {
    final String safeName = r.studentName.replaceAll(',', ' ');
    buffer.writeln(
      '${r.sessionId},${r.studentId},$safeName,${r.status.name},'
      '${r.distanceMeters.toStringAsFixed(1)},${r.quizScore ?? ''},'
      '${r.recordedAt.toIso8601String()}',
    );
  }
  return buffer.toString();
}
