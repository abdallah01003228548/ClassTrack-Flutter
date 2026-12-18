import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/core/widget/metric_stat_card.dart';
import 'package:flutter/material.dart';

/// Displays the colored feedback message below the PUNCH IN button.
class PunchStatusText extends StatelessWidget {
  const PunchStatusText({
    super.key,
    required this.message,
    required this.accepted,
  });

  final String message;
  final bool? accepted;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      key: const Key('punchMessage'),
      textAlign: TextAlign.center,
      style: TextStyle(
        color: accepted == false
            ? AppColors.error
            : accepted == true
                ? AppColors.success
                : AppColors.muted,
        fontWeight: FontWeight.w600,
        height: 1.45,
      ),
    );
  }
}

/// Displays measured student distance alongside the session's allowed radius.
class PunchDistanceMetrics extends StatelessWidget {
  const PunchDistanceMetrics({
    super.key,
    required this.distanceMeters,
    required this.radiusMeters,
  });

  final double? distanceMeters;
  final double radiusMeters;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: MetricStatCard(
            value:
                distanceMeters == null ? '—' : '${distanceMeters!.round()} m',
            label: 'Your distance',
            valueFontSize: 30,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MetricStatCard(
            value: '${radiusMeters.round()} m',
            label: 'Allowed radius',
            valueFontSize: 30,
          ),
        ),
      ],
    );
  }
}

/// Maps a [PunchDecision] to a clear student-facing status message.
String punchDecisionMessage({
  required PunchDecision decision,
  required double? distanceMeters,
  required double radiusMeters,
}) {
  switch (decision) {
    case PunchDecision.accepted:
      return 'Attendance confirmed. You are ${distanceMeters?.round()} m '
          'from your teacher.';
    case PunchDecision.outsideArea:
      return 'Outside allowed area. You are ${distanceMeters?.round()} m '
          'away; the allowed radius is ${radiusMeters.round()} m.';
    case PunchDecision.expired:
      return 'Session expired. The 2-minute session has closed, so attendance '
          'was not recorded.';
    case PunchDecision.alreadyRecorded:
      return 'Attendance already recorded for this session.';
  }
}
