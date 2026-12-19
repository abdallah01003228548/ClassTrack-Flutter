import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/live_dashboard_screen.dart';
import 'package:flutter/material.dart';

/// Shows a green shortcut banner when the class already has an active session.
class ActiveSessionReturnCard extends StatelessWidget {
  const ActiveSessionReturnCard({super.key, required this.sessionsStream});

  final Stream<List<AttendanceSession>> sessionsStream;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AttendanceSession>>(
      stream: sessionsStream,
      builder: (_, AsyncSnapshot<List<AttendanceSession>> snap) {
        final List<AttendanceSession> sessions =
            snap.data ?? const <AttendanceSession>[];
        final active = sessions.where(
          (AttendanceSession s) => s.isActiveAt(DateTime.now()),
        );
        if (active.isEmpty) {
          return const SizedBox.shrink();
        }
        final AttendanceSession current = active.first;
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: StateCard(
            icon: Icons.sensors,
            title: 'Session active right now',
            message: 'Return to the live attendance dashboard anytime.',
            actionLabel: 'Open Live Dashboard',
            onAction: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => LiveDashboardScreen(session: current),
              ),
            ),
            color: AppColors.success,
          ),
        );
      },
    );
  }
}
