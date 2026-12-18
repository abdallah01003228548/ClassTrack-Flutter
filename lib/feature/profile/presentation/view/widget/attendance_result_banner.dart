import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/metric_stat_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:flutter/material.dart';

/// Displays the confirmation / rejection header and quiz score summary after
/// submitting attendance.
class AttendanceResultBanner extends StatelessWidget {
  const AttendanceResultBanner({
    super.key,
    required this.record,
    this.quizScore,
  });

  final AttendanceRecord record;
  final int? quizScore;

  @override
  Widget build(BuildContext context) {
    final present = record.status == AttendanceStatus.present;
    final score = quizScore ?? record.quizScore;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: present ? AppColors.softGreen : AppColors.softRed,
              shape: BoxShape.circle,
            ),
            child: Icon(
              present ? Icons.check : Icons.close,
              size: 40,
              color: present ? AppColors.success : AppColors.error,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          present ? 'Attendance confirmed' : 'Attendance rejected',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          present
              ? 'You were recorded inside the allowed area '
                  '(${record.distanceMeters.round()} m away).'
              : 'You were outside the allowed area '
                  '(${record.distanceMeters.round()} m away). '
                  'Your teacher can see this rejected record.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, height: 1.5),
        ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            if (score != null) ...<Widget>[
              Expanded(
                child: MetricStatCard(
                  value: '$score/5',
                  label: 'Quiz score',
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: MetricStatCard(
                value: present ? 'Present' : 'Rejected',
                label: 'Status',
                valueFontSize: 26,
                valueColor: present ? AppColors.success : AppColors.error,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
