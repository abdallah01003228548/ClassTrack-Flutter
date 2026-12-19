import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/utils/attendance_formatters.dart';
import 'package:classtrack/core/widget/app_page_header.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/history_report_widgets.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Displays a student's past attendance records across all classes (Week 4).
class StudentHistoryScreen extends StatefulWidget {
  const StudentHistoryScreen({super.key, required this.student});

  final AppUser student;

  @override
  State<StudentHistoryScreen> createState() => _StudentHistoryScreenState();
}

class _StudentHistoryScreenState extends State<StudentHistoryScreen> {
  late Stream<List<AttendanceRecord>> _recordsStream;
  late Stream<List<ClassRoom>> _classesStream;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final StudentViewModel vm = context.read<StudentViewModel>();
    _recordsStream = vm.attendanceHistoryFor(widget.student.uid);
    _classesStream = vm.classesFor(widget.student.uid);
  }

  /// Assigns 1-based session numbers per class ordered oldest -> newest.
  Map<String, int> _buildSessionNumbers(List<AttendanceRecord> records) {
    final Map<String, List<AttendanceRecord>> byClass =
        <String, List<AttendanceRecord>>{};
    for (final AttendanceRecord r in records) {
      byClass.putIfAbsent(r.classId, () => <AttendanceRecord>[]).add(r);
    }
    final Map<String, int> numbers = <String, int>{};
    for (final List<AttendanceRecord> classRecords in byClass.values) {
      classRecords.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
      int index = 1;
      for (final AttendanceRecord r in classRecords) {
        if (!numbers.containsKey(r.sessionId)) {
          numbers[r.sessionId] = index++;
        }
      }
    }
    return numbers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance history')),
      body: StreamBuilder<List<ClassRoom>>(
        stream: _classesStream,
        builder: (_, AsyncSnapshot<List<ClassRoom>> classSnap) {
          final Map<String, String> classNames = <String, String>{
            for (final ClassRoom c in classSnap.data ?? const <ClassRoom>[])
              c.id: c.name,
          };
          return StreamBuilder<List<AttendanceRecord>>(
            stream: _recordsStream,
            builder: (_, AsyncSnapshot<List<AttendanceRecord>> snapshot) {
              if (snapshot.hasError) {
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: <Widget>[
                    NetworkErrorCard(
                      title: 'Could not load attendance history',
                      onRetry: () => setState(_load),
                    ),
                  ],
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final List<AttendanceRecord> records = snapshot.data!;
              final Map<String, int> sessionNumbers =
                  _buildSessionNumbers(records);
              return ListView(
                padding: const EdgeInsets.all(20),
                children: <Widget>[
                  const AppPageHeader(
                    title: 'My attendance',
                    subtitle: 'Past punch-in and quiz attendance records.',
                  ),
                  const SizedBox(height: 16),
                  if (records.isEmpty)
                    const StateCard(
                      icon: Icons.history,
                      title: 'No attendance records yet',
                      message: 'Your attendance attempts will appear here.',
                    )
                  else
                    for (final AttendanceRecord r in records) ...<Widget>[
                      _HistoryRecordCard(
                        record: r,
                        className: classNames[r.classId] ?? 'Class',
                        sessionNumber: sessionNumbers[r.sessionId] ?? 1,
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _HistoryRecordCard extends StatelessWidget {
  const _HistoryRecordCard({
    required this.record,
    required this.className,
    required this.sessionNumber,
  });

  final AttendanceRecord record;
  final String className;
  final int sessionNumber;

  @override
  Widget build(BuildContext context) {
    final String details = record.status == AttendanceStatus.absent
        ? 'Marked absent'
        : '${record.distanceMeters.round()} m away'
            '${record.quizScore == null ? '' : ' · Quiz ${record.quizScore}/5'}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '$className · Session #$sessionNumber',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatSessionDateTime(record.recordedAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(details, style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
            AttendanceStatusChip(status: record.status),
          ],
        ),
      ),
    );
  }
}
