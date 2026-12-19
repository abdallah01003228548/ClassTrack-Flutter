import 'package:classtrack/core/theme/app_theme.dart';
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
