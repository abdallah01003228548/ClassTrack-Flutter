import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/core/widget/metric_stat_card.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:flutter/material.dart';

/// Displays Present / Rejected / Absent metric cards and the session-ended
/// summary card on the teacher dashboard (FR6 + FR8).
class LiveDashboardSummary extends StatelessWidget {
  const LiveDashboardSummary({
    super.key,
    required this.session,
    required this.records,
    required this.isActive,
  });

  final AttendanceSession session;
  final List<AttendanceRecord> records;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final presentCount = records
        .where((AttendanceRecord r) => r.status == AttendanceStatus.present)
        .length;
    final rejectedCount = records.length - presentCount;
    final absentCount = countAbsentStudents(
      memberIds: session.memberIds,
      teacherId: session.teacherId,
      recordedStudentIds: records.map((AttendanceRecord r) => r.studentId),
    );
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
