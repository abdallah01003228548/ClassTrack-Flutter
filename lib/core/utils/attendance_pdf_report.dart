import 'dart:typed_data';

import 'package:classtrack/core/utils/attendance_formatters.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds a formatted PDF attendance report for [classRoom].
Future<Uint8List> buildClassAttendancePdf({
  required ClassRoom classRoom,
  required List<AttendanceSession> sessions,
  required List<AttendanceRecord> records,
}) async {
  final pw.Document doc = pw.Document();
  final Map<String, int> sessionNumbers = <String, int>{
    for (int i = 0; i < sessions.length; i++) sessions[i].id: sessions.length - i,
  };

  final int present =
      records.where((r) => r.status == AttendanceStatus.present).length;
  final int rejected =
      records.where((r) => r.status == AttendanceStatus.rejected).length;
  final int absent =
      records.where((r) => r.status == AttendanceStatus.absent).length;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (pw.Context context) => <pw.Widget>[
        pw.Text(
          '${classRoom.name} - Attendance Report',
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blueGrey900,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Subject: ${classRoom.subject}  |  Teacher: ${classRoom.teacherName}',
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
        pw.Text(
          'Generated: ${formatSessionDateTime(DateTime.now())}',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 14),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: <pw.Widget>[
              _summaryStat('Sessions', '${sessions.length}'),
              _summaryStat('Present', '$present', PdfColors.green700),
              _summaryStat('Rejected', '$rejected', PdfColors.red700),
              _summaryStat('Absent', '$absent', PdfColors.orange700),
            ],
          ),
        ),
        pw.SizedBox(height: 16),
        if (records.isEmpty)
          pw.Text('No attendance records recorded yet.')
        else
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey800,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            headers: const <String>[
              'Session',
              'Student',
              'Status',
              'Distance',
              'Quiz',
              'Recorded At',
            ],
            data: records.map((AttendanceRecord r) {
              final int? num = sessionNumbers[r.sessionId];
              final String sessionLabel =
                  num == null ? r.sessionId : '#$num';
              final String quizLabel =
                  r.quizScore == null ? '-' : '${r.quizScore}/5';
              return <String>[
                sessionLabel,
                r.studentName,
                r.status.name.toUpperCase(),
                '${r.distanceMeters.toStringAsFixed(1)} m',
                quizLabel,
                formatSessionDateTime(r.recordedAt),
              ];
            }).toList(),
          ),
      ],
    ),
  );

  return doc.save();
}

pw.Widget _summaryStat(
  String label,
  String value, [
  PdfColor color = PdfColors.blueGrey900,
]) {
  return pw.Column(
    children: <pw.Widget>[
      pw.Text(
        value,
        style: pw.TextStyle(
          fontSize: 16,
          fontWeight: pw.FontWeight.bold,
          color: color,
        ),
      ),
      pw.Text(
        label,
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
      ),
    ],
  );
}
