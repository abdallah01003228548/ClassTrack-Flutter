import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/initial_avatar.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:flutter/material.dart';

/// Header showing class name, session mode, and Active/Ended status chip.
class LiveDashboardHeader extends StatelessWidget {
  const LiveDashboardHeader({
    super.key,
    required this.session,
    required this.isActive,
  });

  final AttendanceSession session;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                session.className,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                session.mode == SessionMode.quiz
                    ? 'Mode 2 · Location quiz'
                    : 'Mode 1 · Location punch-in',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
        Chip(
          avatar: Icon(
            Icons.circle,
            size: 12,
            color: isActive ? AppColors.success : AppColors.warning,
          ),
          label: Text(isActive ? 'Active' : 'Ended'),
          backgroundColor:
              isActive ? AppColors.softGreen : AppColors.softAmber,
        ),
      ],
    );
  }
}

/// One student's attendance attempt row inside the teacher live dashboard.
class AttendanceRecordTile extends StatelessWidget {
  const AttendanceRecordTile({super.key, required this.record});

  final AttendanceRecord record;

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final bool present = record.status == AttendanceStatus.present;
    final bool absent = record.status == AttendanceStatus.absent;
    final String statusLabel = switch (record.status) {
      AttendanceStatus.present => 'Present',
      AttendanceStatus.rejected => 'Rejected',
      AttendanceStatus.absent => 'Absent',
    };
    final Color chipBg = present
        ? AppColors.softGreen
        : (absent ? AppColors.softAmber : AppColors.softRed);
    final Color chipFg = present
        ? AppColors.success
        : (absent ? AppColors.warning : AppColors.error);
    final String subtitleText = absent
        ? 'No submission · ${_formatTime(record.recordedAt)}'
        : '${record.distanceMeters.round()} m away · '
            '${_formatTime(record.recordedAt)}'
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
              Chip(
                label: Text(statusLabel),
                backgroundColor: chipBg,
                labelStyle: TextStyle(
                  color: chipFg,
                  fontWeight: FontWeight.w700,
                ),
                visualDensity: VisualDensity.compact,
              ),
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

/// Confirmation dialog before closing an active session early.
Future<bool> showEndSessionConfirmDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: const Text('End session?'),
      content: const Text(
        'Students will no longer be able to record attendance for this session.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('End session'),
        ),
      ],
    ),
  );
  return confirmed == true;
}
