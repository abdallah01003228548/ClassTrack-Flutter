import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/metric_stat_card.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:flutter/material.dart';

/// Displays Present / Rejected / Absent metric cards, missing-student names,
/// and the session-ended summary card on the teacher dashboard (FR6 + FR8).
class LiveDashboardSummary extends StatelessWidget {
  const LiveDashboardSummary({
    super.key,
    required this.session,
    required this.records,
    required this.isActive,
    this.studentNames = const <String, String>{},
    this.isBusy = false,
    this.onSaveAbsences,
  });

  final AttendanceSession session;
  final List<AttendanceRecord> records;
  final bool isActive;
  final Map<String, String> studentNames;
  final bool isBusy;
  final VoidCallback? onSaveAbsences;

  @override
  Widget build(BuildContext context) {
    final presentCount = records
        .where((AttendanceRecord r) => r.status == AttendanceStatus.present)
        .length;
    final rejectedCount = records
        .where((AttendanceRecord r) => r.status == AttendanceStatus.rejected)
        .length;
    final savedAbsentCount = records
        .where((AttendanceRecord r) => r.status == AttendanceStatus.absent)
        .length;
    final unrecordedIds = session.memberIds
        .where(
          (String id) =>
              id != session.teacherId &&
              !records.any((AttendanceRecord r) => r.studentId == id),
        )
        .toSet()
        .toList();
    final absentCount = savedAbsentCount + unrecordedIds.length;
    final enrolledCount = session.memberIds
        .where((String id) => id != session.teacherId)
        .toSet()
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: MetricStatCard(
                value: '$presentCount',
                label: 'Present',
                valueColor: AppColors.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricStatCard(
                value: '$rejectedCount',
                label: 'Rejected',
                valueColor: AppColors.error,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricStatCard(
                value: '$absentCount',
                label: isActive ? 'Pending' : 'Absent',
                valueColor: isActive ? AppColors.warning : AppColors.muted,
              ),
            ),
          ],
        ),
        if (unrecordedIds.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isActive ? 'Pending students' : 'Absent students (unsaved)',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final String id in unrecordedIds)
                        Chip(
                          label: Text(studentNames[id] ?? id),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  if (!isActive && onSaveAbsences != null) ...<Widget>[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: isBusy ? null : onSaveAbsences,
                      icon: const Icon(Icons.person_off_outlined),
                      label: const Text('Save absent records'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (!isActive) ...<Widget>[
          const SizedBox(height: 20),
          StateCard(
            icon: Icons.summarize_outlined,
            title: 'Session ended',
            message: '$presentCount present · $rejectedCount rejected · '
                '$absentCount absent out of $enrolledCount enrolled.',
            color: AppColors.teal,
          ),
        ],
      ],
    );
  }
}
