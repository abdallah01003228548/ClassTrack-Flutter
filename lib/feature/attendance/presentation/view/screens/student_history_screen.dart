import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/app_page_header.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _recordsStream = context
        .read<StudentViewModel>()
        .attendanceHistoryFor(widget.student.uid);
  }

  String _formatDate(DateTime dt) {
    final d = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
    final t = '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
    return '$d · $t';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance history')),
      body: StreamBuilder<List<AttendanceRecord>>(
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
          final records = snapshot.data!;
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
                for (final r in records) ...<Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  _formatDate(r.recordedAt),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  r.status == AttendanceStatus.absent
                                      ? 'Marked absent'
                                      : '${r.distanceMeters.round()} m away'
                                          '${r.quizScore == null ? '' : ' · Quiz ${r.quizScore}/5'}',
                                  style: const TextStyle(color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text(switch (r.status) {
                              AttendanceStatus.present => 'Present',
                              AttendanceStatus.rejected => 'Rejected',
                              AttendanceStatus.absent => 'Absent',
                            }),
                            backgroundColor: switch (r.status) {
                              AttendanceStatus.present => AppColors.softGreen,
                              AttendanceStatus.rejected => AppColors.softRed,
                              AttendanceStatus.absent => AppColors.softAmber,
                            },
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}
