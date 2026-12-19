import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/utils/attendance_formatters.dart';
import 'package:classtrack/core/widget/initial_avatar.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/history_report_widgets.dart';
import 'package:flutter/material.dart';

export 'live_dashboard_header.dart';

/// One student's attendance attempt row inside the teacher live dashboard.
class AttendanceRecordTile extends StatelessWidget {
  const AttendanceRecordTile({super.key, required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final bool absent = record.status == AttendanceStatus.absent;
    final String subtitleText = absent
        ? 'No submission · ${formatTimeHm(record.recordedAt)}'
        : '${record.distanceMeters.round()} m away · '
            '${formatTimeHm(record.recordedAt)}'
            '${record.studentCode == null ? '' : ' · ID ${record.studentCode}'}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          InitialAvatar(name: record.studentName, radius: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  record.studentName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleText,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              AttendanceStatusChip(status: record.status),
              if (record.quizScore != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  'Quiz ${record.quizScore}/5',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Renders the streaming list of student attendance records (FR8).
class AttendanceRecordsSection extends StatelessWidget {
  const AttendanceRecordsSection({
    super.key,
    required this.hasData,
    required this.records,
  });

  final bool hasData;
  final List<AttendanceRecord> records;

  @override
  Widget build(BuildContext context) {
    if (!hasData) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (records.isEmpty) {
      return const StateCard(
        icon: Icons.hourglass_empty_outlined,
        title: 'No records yet',
        message: 'Students will appear here as soon as they record attendance.',
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Column(
          children: <Widget>[
            for (var i = 0; i < records.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 1),
              AttendanceRecordTile(record: records[i]),
            ],
          ],
        ),
      ),
    );
  }
}
