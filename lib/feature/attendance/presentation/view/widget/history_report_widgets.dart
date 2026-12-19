import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:flutter/material.dart';

/// Shared colored chip for `Present` / `Rejected` / `Absent` status.
class AttendanceStatusChip extends StatelessWidget {
  const AttendanceStatusChip({super.key, required this.status});

  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    final (String label, Color bg, Color fg) = switch (status) {
      AttendanceStatus.present => (
          'Present',
          AppColors.softGreen,
          AppColors.success,
        ),
      AttendanceStatus.rejected => (
          'Rejected',
          AppColors.softRed,
          AppColors.error,
        ),
      AttendanceStatus.absent => (
          'Absent',
          AppColors.softAmber,
          AppColors.warning,
        ),
    };
    return Chip(
      label: Text(label),
      backgroundColor: bg,
      labelStyle: TextStyle(color: fg, fontWeight: FontWeight.w700),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// One past or active session row inside [ClassHistoryReportScreen].
class SessionHistoryTile extends StatelessWidget {
  const SessionHistoryTile({
    super.key,
    required this.session,
    required this.dateLabel,
    required this.onTap,
    this.sessionNumber,
  });

  final AttendanceSession session;
  final String dateLabel;
  final VoidCallback onTap;
  final int? sessionNumber;

  @override
  Widget build(BuildContext context) {
    final bool active = session.isActiveAt(DateTime.now());
    final String modeLabel = session.mode == SessionMode.quiz
        ? 'Mode 2 · Location quiz'
        : 'Mode 1 · Location punch-in';
    final String title =
        sessionNumber == null ? modeLabel : 'Session #$sessionNumber · $modeLabel';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Icon(
                session.mode == SessionMode.quiz
                    ? Icons.quiz_outlined
                    : Icons.location_on_outlined,
                color: active ? AppColors.success : AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$dateLabel · ${session.radiusMeters.round()} m',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Chip(
                label: Text(active ? 'Active' : 'Ended'),
                backgroundColor:
                    active ? AppColors.softGreen : AppColors.softAmber,
                visualDensity: VisualDensity.compact,
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Summary card listing each enrolled student's P / R / A totals.
class StudentReportCard extends StatelessWidget {
  const StudentReportCard({
    super.key,
    required this.studentNames,
    required this.records,
  });

  final Map<String, String> studentNames;
  final List<AttendanceRecord> records;

  @override
  Widget build(BuildContext context) {
    final entries = studentNames.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: <Widget>[
            for (var i = 0; i < entries.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 1),
              _buildRow(entries[i].key, entries[i].value),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String studentId, String name) {
    final List<AttendanceRecord> studentRecords =
        records.where((r) => r.studentId == studentId).toList();
    final int present =
        studentRecords.where((r) => r.status == AttendanceStatus.present).length;
    final int rejected = studentRecords
        .where((r) => r.status == AttendanceStatus.rejected)
        .length;
    final int absent =
        studentRecords.where((r) => r.status == AttendanceStatus.absent).length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ),
          Text(
            '$present P · $rejected R · $absent A',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
