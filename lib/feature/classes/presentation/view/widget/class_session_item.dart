import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/punch_in_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_active_banner.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/class_card.dart';
import 'package:classtrack/feature/quiz/presentation/view/screens/quiz_screen.dart';
import 'package:flutter/material.dart';

/// Opens the matching attendance screen (Mode 1 Punch-In or Mode 2 Quiz).
Future<void> openStudentAttendanceSession(
  BuildContext context, {
  required AttendanceSession session,
  required AppUser student,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => session.mode == SessionMode.quiz
          ? QuizScreen(session: session, student: student)
          : PunchInScreen(session: session, student: student),
    ),
  );
}

/// Shared list of enrolled student classes with live session banners.
class StudentClassListSection extends StatelessWidget {
  const StudentClassListSection({
    super.key,
    required this.classes,
    required this.sessionStreamFor,
    required this.inactiveSubtitleBuilder,
    required this.emptyState,
    required this.onOpenSession,
    this.activeSubtitle,
    this.onNoSession,
  });

  final List<ClassRoom> classes;
  final Stream<AttendanceSession?> Function(String classId) sessionStreamFor;
  final String Function(ClassRoom classRoom) inactiveSubtitleBuilder;
  final Widget emptyState;
  final ValueChanged<AttendanceSession> onOpenSession;
  final String? activeSubtitle;
  final ValueChanged<ClassRoom>? onNoSession;

  @override
  Widget build(BuildContext context) {
    if (classes.isEmpty) {
      return emptyState;
    }
    return Column(
      children: <Widget>[
        for (final classRoom in classes) ...<Widget>[
          ClassSessionItem(
            classRoom: classRoom,
            sessionStream: sessionStreamFor(classRoom.id),
            activeSubtitle: activeSubtitle,
            inactiveSubtitle: inactiveSubtitleBuilder(classRoom),
            onOpenSession: onOpenSession,
            onNoSession:
                onNoSession == null ? null : () => onNoSession!(classRoom),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// Shared student class row that watches the active session stream and shows
/// the live [SessionActiveBanner] whenever a session is running.
class ClassSessionItem extends StatelessWidget {
  const ClassSessionItem({
    super.key,
    required this.classRoom,
    required this.sessionStream,
    required this.inactiveSubtitle,
    required this.onOpenSession,
    this.activeSubtitle,
    this.onNoSession,
  });

  final ClassRoom classRoom;
  final Stream<AttendanceSession?> sessionStream;
  final String inactiveSubtitle;
  final String? activeSubtitle;
  final ValueChanged<AttendanceSession> onOpenSession;
  final VoidCallback? onNoSession;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AttendanceSession?>(
      stream: sessionStream,
      builder:
          (BuildContext context, AsyncSnapshot<AttendanceSession?> snapshot) {
        final session = snapshot.data;
        final active = session != null && session.isActiveAt(DateTime.now());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (session != null) ...<Widget>[
              SessionActiveBanner(session: session),
              const SizedBox(height: 12),
            ],
            ClassCard(
              classRoom: classRoom,
              subtitle: active
                  ? (activeSubtitle ??
                      '${classRoom.teacherName} · ${classRoom.subject}')
                  : inactiveSubtitle,
              trailing: active
                  ? const Chip(
                      label: Text('Active'),
                      backgroundColor: AppColors.softGreen,
                      labelStyle: TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                      visualDensity: VisualDensity.compact,
                    )
                  : Icon(
                      onNoSession == null
                          ? Icons.timer_off_outlined
                          : Icons.chevron_right,
                      color: AppColors.muted,
                    ),
              onTap: active ? () => onOpenSession(session) : onNoSession,
            ),
          ],
        );
      },
    );
  }
}
